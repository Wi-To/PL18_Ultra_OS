-- Attitude (PL18 manual 8.21 / 10.10): flight-mode channel for gyro
-- receivers / flight controllers - one output value per switch position
-- (3-point curve on the ATTI channel)
return function(L, U, M, A)
  local ch = (#M.chList("ATTI") > 0) and M.chList("ATTI")[1] or nil
  if not ch then
    return U.form({ title = "Attitude", fields = { { t = "info", label = "No ATTI channel", value = function() return "Model type > Optional" end } } })
  end
  if M.mixCount(ch) == 0 then M.mixAdd(ch, { source = M.src("sc") }) end
  local function curveIdx()
    local m = model.getMix(ch, 0)
    if m.curveType == 3 and m.curveValue > 0 then return m.curveValue - 1 end
    local idx = M.curveFree()
    if not idx then return nil end
    model.setCurve(idx, { type = 0, smooth = false, y = { -100, 0, 100 }, name = "ATT" })
    M.mixUpdate(ch, 0, { curveType = 3, curveValue = idx + 1 })
    return idx
  end
  local idx = curveIdx()
  local function y(k) local c = model.getCurve(idx); return c and c.y[k] or 0 end
  local function sety(k, v) local c = model.getCurve(idx); c.y[k] = v; model.setCurve(idx, { type = 0, smooth = false, y = c.y, name = c.name }) end
  local NAMES = { "Position 1 (up)", "Position 2 (mid)", "Position 3 (down)" }
  local fields = {
    { t = "info", label = "Channel", value = function() return U.chName(ch + 1) end },
    { t = "src", label = "Mode switch", get = function() return model.getMix(ch, 0).source end, set = function(v) M.mixUpdate(ch, 0, { source = v }) end },
  }
  if idx then
    for k = 1, 3 do
      fields[#fields + 1] = { t = "num", label = NAMES[k], min = -100, max = 100, fmt = U.pctFmt, get = function() return y(k) end, set = function(v) sety(k, v) end }
    end
  end
  return U.form({ title = "Attitude", fields = fields, hint = "Output per switch position" })
end
