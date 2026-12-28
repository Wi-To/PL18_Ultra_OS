-- Pitch curve (PL18 manual 9.9): curve on the collective (Pit) input
return function(L, U, M, A)
  local inp = M.inputFor("Pit")
  if not inp then
    return U.form({ title = "Pitch curve", fields = { { t = "info", label = "Not a helicopter model", value = function() return "Model type" end } } })
  end
  local e = model.getInput(inp, 0)
  local idx
  if e.curveType == 3 and e.curveValue > 0 then idx = e.curveValue - 1
  else
    idx = M.curveFree()
    if not idx then return U.form({ title = "Pitch curve", fields = { { t = "info", label = "No free curve", value = function() return "" end } } }) end
    M.curveSetY(idx, { -100, -50, 0, 50, 100 }, "PIT")
    M.inUpdate(inp, 0, { curveType = 3, curveValue = idx + 1 })
  end
  return A.load("curveedit")(idx, "Pitch curve", "thr")
end
