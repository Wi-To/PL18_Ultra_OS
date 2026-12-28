-- Track mixing (PL18 manual 11.10 / 13.9): tank / robot steering
return function(L, U, M, A)
  return A.load("feature")({ master = "Ail", slave = "TRKL", title = "Track mixing", hint = "Steering speeds one track up and slows the other",
    lines = { { name = "TRK", tags = { "TRKL", "TRKR" }, signs = { 1, -1 }, src = "Ail", w = "s" } },
    params = { { key = "s", label = "Steering", def = 100 } }, switch = false })
end
