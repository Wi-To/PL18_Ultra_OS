-- Fuel alarm (PL18 manual 7.15): used capacity / fuel level warning
return function(L, U, M, A)
  return A.load("alarmcore")({ key = "fuel", title = "Fuel alarm", sensors = { "Capa", "Fuel", "mAh" }, op = 1, thr = 1800, voice = "cap_low",
    sound = 19, rep = 15, hint = "e.g. Capa > 1800 mAh used" })
end
