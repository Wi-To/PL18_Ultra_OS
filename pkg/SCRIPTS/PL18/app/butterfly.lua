-- Butterfly / crow (PL18 manual 8.18)
return function(L, U, M, A)
  return A.load("feature")({ slave = "AILE", title = "Butterfly", hint = "Brake control: ailerons up, flaps down, elevator comp.",
    lines = {
      { name = "BFa", tags = { "AILE", "AIL2" }, signs = { 1, -1 }, param = "src", w = "ail" },
      { name = "BFf", tags = { "FLAP", "FLP2" }, signs = { 1, -1 }, param = "src", w = "flap" },
      { name = "BFe", tags = { "ELEV", "ELE2" }, param = "src", w = "elev" },
    },
    params = { { key = "src", label = "Brake control", field = "src", def = "thr" }, { key = "ail", label = "Aileron", def = 40 },
      { key = "flap", label = "Flap", def = -70 }, { key = "elev", label = "Elevator", def = -10 },
      { key = "dly", label = "Elevator delay", field = "delay", min = 0, max = 250, def = 0 } } })
end
