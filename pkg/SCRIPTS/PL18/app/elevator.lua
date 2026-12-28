-- Elevator (PL18 8.16): elev linkage, elev aileron, elev to airfoil flap,
-- elev to brake flap
return function(L, U, M, A)
  local F = A.load("feature")
  local function st(n) return function() return (M.mixFindAny(n .. "+") or M.mixFindAny(n)) and "ON" or "OFF" end end
  local function ud(title, name, tags, signs, slave, def)
    return function() return F({ title = title, master = "Ele", slave = slave,
      lines = { { name = name, tags = tags, signs = signs, src = "Ele", w = "rate", ud = true } },
      params = { { key = "rate", def = def, ud = true } } }) end
  end
  return U.form({ title = "Elevator", fields = {
    { t = "link", label = "Elev linkage", value = st("E2"), open = function() return F({ title = "Elev linkage", master = "Ele", slave = "ELE2",
        lines = { { name = "E2", tags = { "ELE2" }, src = "Ele", w = "rate" } }, params = { { key = "rate", label = "Rate", def = 100 } }, switch = false }) end },
    { t = "link", label = "Elev aileron", value = st("E>A"), open = ud("Elev aileron", "E>A", { "AILE", "AIL2" }, { 1, -1 }, "AILE", 15) },
    { t = "link", label = "Elev to airfoil flap", value = st("E>F"), open = ud("Elev to airfoil flap", "E>F", { "FLAP", "FLP2" }, { 1, -1 }, "FLAP", 15) },
    { t = "link", label = "Elev to brake flap", value = st("E>B"), open = ud("Elev to brake flap", "E>B", { "SPLR", "SPL2" }, nil, "SPLR", 10) },
  }, boxX = 340, boxW = 100 })
end
