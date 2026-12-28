-- Hover adjust (PL18 manual 9.17): knob trims hover throttle / pitch
return function(L, U, M, A)
  return A.load("feature")({ slave = "THRO", title = "Hover adjust", hint = "Knob trims throttle / pitch around hover",
    lines = {
      { name = "HVt", tags = { "THRO" }, param = "src", w = "t" },
      { name = "HVp", tags = { "PITC" }, param = "src", w = "p" },
    },
    params = { { key = "src", label = "Adjust knob", field = "src", def = "s2" }, { key = "t", label = "Hover throttle", def = 10 },
      { key = "p", label = "Hover pitch (H-1)", def = 10 } } })
end
