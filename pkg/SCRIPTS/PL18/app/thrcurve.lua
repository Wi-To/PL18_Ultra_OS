-- Throttle curve (PL18 manual 8.8): curve on the throttle channel's mix
return function(L, U, M, A)
  local ch = M.thrChannel()
  local m = model.getMix(ch, 0)
  if not m then
    return U.form({ title = "Throttle curve", fields = {
      { t = "info", label = "No mix on throttle channel CH" .. (ch + 1), value = function() return "Basic > Model wizard" end } } })
  end
  local idx
  if m.curveType == 3 and m.curveValue and m.curveValue > 0 then
    idx = m.curveValue - 1
  else
    idx = M.curveFree()
    if not idx then
      return U.form({ title = "Throttle curve", fields = {
        { t = "info", label = "No free curve slot", value = function() return "32 used" end } } })
    end
    M.curveSetY(idx, M.linearY(5), "THR")
    M.mixUpdate(ch, 0, { curveType = 3, curveValue = idx + 1 })
    L.toast("Throttle curve CV" .. (idx + 1) .. " created")
  end
  return A.load("curveedit")(idx, "Throttle curve", "thr")
end
