-- Governor (PL18 manual 9.19): head speed setting per condition (GOVR)
return function(L, U, M, A)
  local c = M.chOf("GOVR")
  if c then local i = M.mixFind(c, "GV"); if i then M.mixDel(c, i) end end
  return A.load("fmvalues")("Governor", "GOVR", "GV", "rpm", 0, "Governor value per condition")
end
