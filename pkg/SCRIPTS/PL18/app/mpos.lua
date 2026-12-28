-- MultiPos: one output channel with 2..9 programmable positions, selected
-- by the 6-position switch or by the combination of two 3-position switches.
return function(L, U, M, A)
  local CF = A.CF
  local CHL = { "--" }
  for c = 1, 16 do CHL[#CHL + 1] = "CH" .. c .. "  " .. U.chFn(c) end
  local SW = { "SA", "SB", "SC", "SD", "SE", "SG" }
  local function pos(k) return CF.get("mp_p" .. k, -100 + (k - 1) * 25) end
  local function clear()
    M.mixPurge({ MPOS = true })
    for k = 1, 9 do local l = CF.get("mp_ls" .. k, -1); if l >= 0 then M.lsClear(l); CF.set("mp_ls" .. k, -1) end end
    local c = CF.get("mp_cv", -1)
    if c >= 0 then model.setCurve(c, { type = 0, smooth = false, y = { 0, 0, 0 }, name = "" }); CF.set("mp_cv", -1) end
  end
  local function apply()
    clear()
    if CF.get("mp_on", 0) ~= 1 then return end
    local ch, n, mode = CF.get("mp_ch", 0), CF.get("mp_n", 6), CF.get("mp_mode", 1)
    if ch <= 0 then return end
    if mode == 1 then
      -- 6POS: one mix line through a 6-point curve (positions 1..6)
      local idx = M.curveFree(); if not idx then L.toast("No free curve"); return end
      local y = {}
      for k = 1, 6 do y[k] = pos(math.min(k, n)) end
      model.setCurve(idx, { type = 0, smooth = false, y = y, name = "MPOS" })
      CF.set("mp_cv", idx)
      M.mixAdd(ch - 1, { name = "MPOS", source = M.src("6pos"), weight = 100, multiplex = 2, curveType = 3, curveValue = idx + 1, carryTrim = false,
        speedUp = CF.get("mp_slow", 0), speedDown = CF.get("mp_slow", 0) })
    else
      -- two 3-position switches: one AND logical switch + one line per position
      local s1, s2 = SW[CF.get("mp_s1", 1)], SW[CF.get("mp_s2", 2)]
      local P = { -1, 0, 1 }
      local k = 0
      for a = 1, 3 do
        for b = 1, 3 do
          k = k + 1
          if k <= n then
            local l = M.lsFree(); if not l then L.toast("No free logical switch"); return end
            model.setLogicalSwitch(l, { func = 7, v1 = M.sw(s1, P[a]), v2 = M.sw(s2, P[b]), v3 = 0, ["and"] = 0, delay = 0, duration = 0 })
            CF.set("mp_ls" .. k, l)
            M.mixAdd(ch - 1, { name = "MPOS", source = M.src("max"), weight = pos(k), multiplex = 2, switch = M.lsSw(l), carryTrim = false,
              speedUp = CF.get("mp_slow", 0), speedDown = CF.get("mp_slow", 0) })
          end
        end
      end
    end
  end
  return U.form({ title = "MultiPos", toggle = {
      get = function() return CF.get("mp_on", 0) == 1 end, set = function(b) CF.set("mp_on", b and 1 or 0); apply(); A.sfx(b and "on" or "off") end },
    fields = function()
      local f = {
        { t = "choice", label = "Output channel", list = CHL, get = function() return CF.get("mp_ch", 0) + 1 end, set = function(v) CF.set("mp_ch", v - 1); apply() end },
        { t = "choice", label = "Selector", list = { "6-position switch", "Two 3-pos switches" }, get = function() return CF.get("mp_mode", 1) end, set = function(v) CF.set("mp_mode", v); apply() end },
        { t = "num", label = "Positions", min = 2, max = 9, default = 6, get = function() return CF.get("mp_n", 6) end, set = function(v) CF.set("mp_n", v); apply() end },
        { t = "choice", label = "Switch 1", list = SW, get = function() return CF.get("mp_s1", 1) end, set = function(v) CF.set("mp_s1", v); apply() end },
        { t = "choice", label = "Switch 2", list = SW, get = function() return CF.get("mp_s2", 2) end, set = function(v) CF.set("mp_s2", v); apply() end },
        { t = "num", label = "Slow", min = 0, max = 60, default = 0, fmt = function(v) return string.format("%.1f s", v / 10) end,
          get = function() return CF.get("mp_slow", 0) end, set = function(v) CF.set("mp_slow", v); apply() end },
      }
      for k = 1, CF.get("mp_n", 6) do
        f[#f + 1] = { t = "num", label = "Position " .. k, min = -100, max = 100, default = -100 + (k - 1) * 25, fmt = function(v) return v .. "%" end,
          get = function() return pos(k) end, set = function(v) CF.set("mp_p" .. k, v); apply() end }
      end
      return f
    end, hint = "6POS needs no logical switches; two switches use one per position" })
end
