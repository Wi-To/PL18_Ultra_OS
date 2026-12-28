-- Rudd linkage (PL18 manual 12.11): second rudder follows the first
return function(L, U, M, A)
  return A.load("feature")({ master = "Ail", slave = "RUD2", title = "Rudd linkage",
    lines = { { name = "R2", tags = { "RUD2" }, src = "Ail", w = "r" } },
    params = { { key = "r", label = "Rate", def = 100 } }, switch = false })
end
