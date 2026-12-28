-- Thro mixed (PL18 manual 9.15): cyclic adds throttle (|x|)
return function(L, U, M, A)
  return A.load("feature")({ master = "Ail", slave = "THRO", title = "Thro mixed", hint = "Adds throttle when cyclic is moved",
    lines = {
      { name = "TMa", tags = { "THRO" }, src = "Ail", w = "a", ctype = 2, cval = 3 },
      { name = "TMe", tags = { "THRO" }, src = "Ele", w = "e", ctype = 2, cval = 3 },
      { name = "TMr", tags = { "THRO" }, src = "Rud", w = "r", ctype = 2, cval = 3 },
    },
    params = { { key = "a", label = "Aileron", min = 0, def = 10 }, { key = "e", label = "Elevator", min = 0, def = 10 },
      { key = "r", label = "Rudder", min = 0, def = 5 } } })
end
