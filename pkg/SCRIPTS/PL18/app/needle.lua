-- Throttle needle (PL18 manual 8.11): mixture servo follows throttle
-- through its own curve
return function(L, U, M, A)
  local ch = M.chOf("NEED")
  if not ch or #M.chList("NEED") == 0 then
    return U.form({ title = "Throttle needle", fields = { { t = "info", label = "No NEED channel", value = function() return "Model type > Optional" end } } })
  end
  local m = model.getMix(ch, 0)
  if not m then M.mixAdd(ch, { source = M.fnSrc("Thr") }); m = model.getMix(ch, 0) end
  local idx
  if m.curveType == 3 and m.curveValue > 0 then idx = m.curveValue - 1
  else
    idx = M.curveFree()
    if not idx then return U.form({ title = "Throttle needle", fields = { { t = "info", label = "No free curve", value = function() return "" end } } }) end
    M.curveSetY(idx, M.linearY(5), "NDL")
    M.mixUpdate(ch, 0, { curveType = 3, curveValue = idx + 1 })
  end
  return A.load("curveedit")(idx, "Throttle needle", "thr")
end
