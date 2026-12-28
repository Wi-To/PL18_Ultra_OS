-- Airbrake (PL18 manual 8.14): switch-activated brake - ailerons up, flaps
-- down, elevator compensation, with brake speed
return function(L, U, M, A)
  return A.load("feature")({ slave = "AILE", title = "Airbrake", hint = "Ailerons up + flaps down + elevator trim on switch",
    lines = {
      { name = "ABa", tags = { "AILE", "AIL2" }, signs = { 1, -1 }, field = "max", w = "ail" },
      { name = "ABf", tags = { "FLAP", "FLP2" }, signs = { 1, -1 }, field = "max", w = "flap" },
      { name = "ABe", tags = { "ELEV", "ELE2" }, field = "max", w = "elev" },
    },
    params = { { key = "ail", label = "Aileron", def = 30 }, { key = "flap", label = "Flap", def = -60 },
      { key = "elev", label = "Elevator", def = -10 }, { key = "spd", label = "Brake speed", field = "speed", min = 0, max = 250, def = 10 } } })
end
