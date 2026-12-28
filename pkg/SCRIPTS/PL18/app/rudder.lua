-- Rudder (PL18 8.17): rudd linkage, rudd to aileron, rudd to elev
return function(L, U, M, A)
  local F = A.load("feature")
  local function st(n) return function() return (M.mixFindAny(n .. "+") or M.mixFindAny(n)) and "ON" or "OFF" end end
  return U.form({ title = "Rudder", fields = {
    { t = "link", label = "Rudd linkage", value = st("R2"), open = function() return F({ title = "Rudd linkage", master = "Rud", slave = "RUD2",
        lines = { { name = "R2", tags = { "RUD2", "GEAR" }, src = "Rud", w = "rate" } }, params = { { key = "rate", label = "Rate", def = 100 } } }) end },
    { t = "link", label = "Rudd to aileron", value = st("R>A"), open = function() return F({ title = "Rudd to aileron", master = "Rud", slave = "AILE",
        lines = { { name = "R>A", tags = { "AILE", "AIL2" }, src = "Rud", w = "rate", ud = true } }, params = { { key = "rate", def = 10, ud = true } } }) end },
    { t = "link", label = "Rudd to elev", value = st("R>E"), open = function() return F({ title = "Rudd to elev", master = "Rud", slave = "ELEV",
        lines = { { name = "R>E", tags = { "ELEV", "ELE2" }, src = "Rud", w = "rate", ud = true } }, params = { { key = "rate", def = 5, ud = true } } }) end },
  }, boxX = 340, boxW = 100 })
end
