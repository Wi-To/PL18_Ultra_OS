-- Swash ring (PL18 manual 9.16): limits combined cyclic travel
return function(L, U, M, A)
  if not model.getSwashRing then
    return U.form({ title = "Swash ring", fields = { { t = "info", label = "Not supported by firmware", value = function() return "" end } } })
  end
  return U.form({ title = "Swash ring", fields = {
    { t = "num", label = "Ring limit", min = 0, max = 100, fmt = function(v) return v == 0 and "OFF" or (v .. "%") end,
      get = function() return model.getSwashRing().value or 0 end,
      set = function(v) local s = model.getSwashRing(); s.value = v; model.setSwashRing(s) end },
  }, hint = "0 = off. Keeps cyclic inside a circle" })
end
