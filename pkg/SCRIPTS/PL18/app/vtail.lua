-- V Tail (PL18 manual 8.19): ruddervator mixing on ELEV / RUDD
return function(L, U, M, A)
  return A.load("feature")({ master = "Rud", slave = "ELEV", title = "V Tail", hint = "If yaw moves both surfaces the same way, reverse one servo",
    lines = {
      { name = "VTr", tags = { "ELEV" }, src = "Rud", w = "r" },
      { name = "VTe", tags = { "RUDD" }, src = "Ele", w = "e" },
    },
    params = { { key = "r", label = "Rudder in elev servo", def = 100 }, { key = "e", label = "Elevator in rud servo", def = -100 } },
    switch = false })
end
