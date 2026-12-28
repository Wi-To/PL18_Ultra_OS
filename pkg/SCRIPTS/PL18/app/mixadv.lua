-- Pro. Mixes (PL18 manual 8.6): full mixer editor per output channel
return function(L, U, M, A)
  local CT = { "Diff", "Expo", "Func", "Curve" }
  local FUNCS = { "---", "x>0", "x<0", "|x|", "f>0", "f<0", "|f|" }
  local MLT = { "Add", "Multiply", "Replace" }

  local function fmPage(ch, i)
    local fields = {}
    for f = 0, 8 do
      local fm = model.getFlightMode(f) or {}
      fields[#fields + 1] = { t = "bool", label = "C" .. (f + 1) .. " " .. (fm.name or ""),
        get = function() local m = model.getMix(ch, i); return (math.floor(m.flightModes / (2 ^ f)) % 2) == 0 end,
        set = function(b)
          local m = model.getMix(ch, i)
          local bit = math.floor(2 ^ f)
          local fmv = m.flightModes
          local on = (math.floor(fmv / bit) % 2) == 0
          if b and not on then fmv = fmv - bit elseif (not b) and on then fmv = fmv + bit end
          M.mixUpdate(ch, i, { flightModes = math.floor(fmv) })
        end }
    end
    return U.form({ title = "Mix conditions", fields = fields, hint = "Mix is active in the ticked conditions" })
  end

  local function linePage(ch, i)
    local function g() return model.getMix(ch, i) or {} end
    local function set(p) M.mixUpdate(ch, i, p) end
    local function speedFmt(v) return (g().speedPrec == 1) and string.format("%.2fs", v / 100) or U.secFmt(v) end
    local function delayFmt(v) return (g().delayPrec == 1) and string.format("%.2fs", v / 100) or U.secFmt(v) end
    local cvField = { t = "num", label = "Curve value", min = -100, max = 100,
      get = function() return g().curveValue or 0 end,
      set = function(v)
        local ct = g().curveType or 0
        if ct == 2 then v = math.max(0, math.min(6, v)) elseif ct == 3 then v = math.max(-32, math.min(32, v)) end
        set({ curveValue = v })
      end,
      fmt = function(v)
        local ct = g().curveType or 0
        if ct == 2 then return FUNCS[v + 1] or "---" end
        if ct == 3 then if v == 0 then return "---" end; return (v < 0 and "!" or "") .. "CV" .. math.abs(v) end
        return v .. "%"
      end }
    return U.form({ title = string.sub(U.chName(ch + 1), 1, 12) .. " mix " .. (i + 1), fields = function()
      return {
        { t = "src", label = "Source", get = function() return g().source end, set = function(v) set({ source = v }) end },
        { t = "num", label = "Weight", min = -500, max = 500, fmt = U.pctFmt, get = function() return g().weight end, set = function(v) set({ weight = v }) end },
        { t = "num", label = "Offset", min = -500, max = 500, fmt = U.pctFmt, get = function() return g().offset end, set = function(v) set({ offset = v }) end },
        { t = "sw", label = "Switch", get = function() return g().switch end, set = function(v) set({ switch = v }) end },
        { t = "choice", label = "Curve type", list = CT, get = function() return (g().curveType or 0) + 1 end,
          set = function(v) set({ curveType = v - 1, curveValue = 0 }) end },
        cvField,
        { t = "choice", label = "Multiplex", list = MLT, get = function() return (g().multiplex or 0) + 1 end, set = function(v) set({ multiplex = v - 1 }) end },
        { t = "bool", label = "Include trim", get = function() return g().carryTrim end, set = function(v) set({ carryTrim = v }) end },
        { t = "link", label = "Conditions", value = function()
            local fmv, n = g().flightModes or 0, 0
            for f = 0, 8 do if (math.floor(fmv / (2 ^ f)) % 2) == 0 then n = n + 1 end end
            return (n == 9) and "All" or (n .. " of 9") end,
          open = function() return fmPage(ch, i) end },
        { t = "num", label = "Delay up", min = 0, max = 250, fmt = delayFmt, get = function() return g().delayUp end, set = function(v) set({ delayUp = v }) end },
        { t = "num", label = "Delay down", min = 0, max = 250, fmt = delayFmt, get = function() return g().delayDown end, set = function(v) set({ delayDown = v }) end },
        { t = "num", label = "Slow up", min = 0, max = 250, fmt = speedFmt, get = function() return g().speedUp end, set = function(v) set({ speedUp = v }) end },
        { t = "num", label = "Slow down", min = 0, max = 250, fmt = speedFmt, get = function() return g().speedDown end, set = function(v) set({ speedDown = v }) end },
        { t = "text", label = "Name", max = 6, get = function() return g().name end, set = function(v) set({ name = v }) end },
        { t = "act", label = "Move", btn = "Up", run = function() i = M.mixMove(ch, i, -1); return true end },
        { t = "act", label = "Move", btn = "Down", run = function() i = M.mixMove(ch, i, 1); return true end },
        { t = "act", label = "Delete mix line", btn = "Delete", style = "danger", confirm = true,
          run = function() M.mixDel(ch, i); L.toast("Mix deleted"); return "back" end },
      }
    end })
  end

  local MLTS = { "+=", "*=", ":=" }
  local function channelPage(ch)
    local function fields()
      local list = {}
      for i = 0, M.mixCount(ch) - 1 do
        local m = model.getMix(ch, i)
        local lbl = (i + 1) .. " " .. MLTS[(m.multiplex or 0) + 1] .. " " .. U.srcName(m.source)
        if m.name ~= "" then lbl = lbl .. "  [" .. m.name .. "]" end
        list[#list + 1] = { t = "link", label = lbl,
          value = function() local x = model.getMix(ch, i) or {}; return x.weight .. "%" .. ((x.switch or 0) ~= 0 and ("  " .. U.swName(x.switch)) or "") end,
          open = function() return linePage(ch, i) end }
      end
      return list
    end
    return U.form({ title = U.chName(ch + 1), fields = fields, boxX = 300, boxW = 160,
      empty = "No mixes on this channel",
      buttons = { { "+ Add mix", function()
        local i = M.mixAdd(ch, { source = 0, weight = 100 })
        return linePage(ch, i) end } } })
  end

  local function fields()
    local list = {}
    for ch = 0, 15 do
      list[#list + 1] = { t = "link", label = U.chName(ch + 1),
        value = function()
          local n = M.mixCount(ch)
          if n == 0 then return "---" end
          local m = model.getMix(ch, 0)
          return U.srcName(m.source) .. ((n > 1) and ("  +" .. (n - 1)) or "")
        end,
        open = function() return channelPage(ch) end }
    end
    return list
  end
  return U.form({ title = "Mixer (all)", fields = fields, boxX = 260, boxW = 200 })
end
