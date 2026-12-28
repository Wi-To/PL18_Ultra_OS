-- Dual engine mix (PL18 manual 12.10): differential thrust steering
return function(L, U, M, A)
  return A.load("feature")({ master = "Ail", slave = "THRO", title = "Dual engine mix", hint = "Rudder stick adds / removes power per motor",
    lines = { { name = "DE", tags = { "THRO", "THR2" }, signs = { 1, -1 }, src = "Ail", w = "s" } },
    params = { { key = "s", label = "Differential", def = 50 } } })
end
