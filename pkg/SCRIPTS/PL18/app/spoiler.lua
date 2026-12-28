-- Spoiler (PL18 manual 8.15): spoiler channel control, travel and speed
return function(L, U, M, A)
  local function base(tag) local ch = M.chOf(tag); return ch, ch and model.getMix(ch, 0) end
  return U.form({ title = "Spoiler", fields = function()
    local list = {}
    for _, tag in ipairs({ "SPLR", "SPL2" }) do
      local ch = #M.chList(tag) > 0 and M.chList(tag)[1] or nil
      if ch and M.mixCount(ch) > 0 then
        list[#list + 1] = { t = "head", label = tag .. "  (CH" .. (ch + 1) .. ")" }
        list[#list + 1] = { t = "src", label = "Control", get = function() return model.getMix(ch, 0).source end, set = function(v) M.mixUpdate(ch, 0, { source = v }) end }
        list[#list + 1] = { t = "num", label = "Travel", min = -100, max = 100, fmt = U.pctFmt, get = function() return model.getMix(ch, 0).weight end, set = function(v) M.mixUpdate(ch, 0, { weight = v }) end }
        list[#list + 1] = { t = "num", label = "Speed", min = 0, max = 250, fmt = U.secFmt, get = function() return model.getMix(ch, 0).speedUp end, set = function(v) M.mixUpdate(ch, 0, { speedUp = v, speedDown = v }) end }
      end
    end
    if #list == 0 then list[1] = { t = "info", label = "No spoiler channel", value = function() return "Model type > Optional" end } end
    return list
  end })
end
