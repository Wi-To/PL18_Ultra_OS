-- Special functions SF1..SF64 editor (switch, function, parameter, value,
-- repeat, enable) - the common EdgeTX functions.
return function(L, U, M, A)
  local FN = {
    { 0, "Override channel" }, { 1, "Trainer" }, { 4, "Set timer" }, { 5, "Adjust GV" }, { 6, "Volume" },
    { 8, "Range check" }, { 10, "Play sound" }, { 11, "Play track" }, { 12, "Play value" }, { 16, "Vario" },
    { 17, "Haptic" }, { 18, "SD logs" }, { 19, "Backlight" },
  }
  local function fnName(id) for _, e in ipairs(FN) do if e[1] == id then return e[2] end end; return "F" .. tostring(id) end
  local function fnIdx(id) for i, e in ipairs(FN) do if e[1] == id then return i end end; return 1 end
  local function patch(i, p) local f = model.getCustomFunction(i) or {}; for k, v in pairs(p) do f[k] = v end; model.setCustomFunction(i, f) end
  local function editor(i)
    return U.form({ title = "SF" .. (i + 1), fields = function()
      local cf = model.getCustomFunction(i) or {}
      local list = {}
      for k, e in ipairs(FN) do list[k] = e[2] end
      local f = {
        { t = "sw", label = "Switch", get = function() return (model.getCustomFunction(i) or {}).switch end, set = function(v) patch(i, { switch = v }) end },
        { t = "choice", label = "Function", list = list, get = function() return fnIdx((model.getCustomFunction(i) or {}).func or 0) end,
          set = function(v) patch(i, { func = FN[v][1], param = 0, value = 0 }) end },
      }
      local fn = cf.func or 0
      if fn == 0 then
        f[#f + 1] = { t = "num", label = "Channel", min = 0, max = 31, default = 0, fmt = function(v) return "CH" .. (v + 1) end,
          get = function() return (model.getCustomFunction(i) or {}).param or 0 end, set = function(v) patch(i, { param = v }) end }
        f[#f + 1] = { t = "num", label = "Value", min = -100, max = 100, default = 0, fmt = function(v) return v .. "%" end,
          get = function() return (model.getCustomFunction(i) or {}).value or 0 end, set = function(v) patch(i, { value = v }) end }
      elseif fn == 5 then
        f[#f + 1] = { t = "num", label = "GV", min = 0, max = 8, default = 0, fmt = function(v) return "GV" .. (v + 1) end,
          get = function() return (model.getCustomFunction(i) or {}).param or 0 end, set = function(v) patch(i, { param = v }) end }
        f[#f + 1] = { t = "src", label = "Source", get = function() return (model.getCustomFunction(i) or {}).value end, set = function(v) patch(i, { mode = 1, value = v }) end }
      elseif fn == 11 then
        f[#f + 1] = { t = "text", label = "Track (file name)", max = 6, get = function() return (model.getCustomFunction(i) or {}).name or "" end, set = function(v) patch(i, { name = v }) end }
      elseif fn == 12 or fn == 16 then
        f[#f + 1] = { t = "src", label = "Source", get = function() return (model.getCustomFunction(i) or {}).param end, set = function(v) patch(i, { param = v }) end }
      elseif fn == 10 or fn == 17 or fn == 18 or fn == 4 then
        f[#f + 1] = { t = "num", label = "Parameter", min = 0, max = 255, default = 0,
          get = function() return (model.getCustomFunction(i) or {}).param or 0 end, set = function(v) patch(i, { param = v }) end }
      end
      if fn >= 10 and fn <= 17 then
        f[#f + 1] = { t = "num", label = "Repeat", min = 0, max = 60, default = 0, fmt = function(v) return v == 0 and "once" or (v .. " s") end,
          get = function() return (model.getCustomFunction(i) or {}).repetition or 0 end, set = function(v) patch(i, { repetition = v }) end }
      end
      f[#f + 1] = { t = "bool", label = "Enabled", get = function() return ((model.getCustomFunction(i) or {}).active or 1) ~= 0 end, set = function(b) patch(i, { active = b and 1 or 0 }) end }
      f[#f + 1] = { t = "act", label = "Delete", btn = "Delete", confirm = true, confirmText = "Delete SF" .. (i + 1) .. "?", run = function() M.cfClear(i); return "back" end }
      return f
    end })
  end
  return U.form({ title = "Special functions", fields = function()
    local f = {}
    for i = 0, 63 do
      local cf = model.getCustomFunction(i)
      if cf and (cf.switch or 0) ~= 0 then
        f[#f + 1] = { t = "link", label = string.format("SF%d  %s", i + 1, U.swName(cf.switch)), value = function() return fnName(cf.func or 0) end, open = function() return editor(i) end }
      end
    end
    if #f == 0 then f[1] = { t = "info", label = "No special functions yet", value = function() return "" end } end
    return f
  end, buttons = { { "+ Add function", function()
      local i = M.cfFree()
      if not i then L.toast("All 64 are used"); return true end
      model.setCustomFunction(i, { switch = M.sw("SA", 1), func = 17, param = 0, value = 0, mode = 0, active = 1, repetition = 0 })
      return editor(i)
    end } } })
end
