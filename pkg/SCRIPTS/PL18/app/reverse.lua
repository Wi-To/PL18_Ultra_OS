-- Reverse (PL18 7.4): "CH1 (AILE)   : Normal  [ ]"
return function(L, U, M, A)
  local fields = {}
  for i = 1, 18 do
    fields[i] = { t = "bool", label = U.chName(i), valueText = function(b) return b and "Reverse" or "Normal" end,
      get = function() local o = model.getOutput(i - 1); return o and o.revert == 1 end,
      set = function(b) M.outSet(i - 1, { revert = b and 1 or 0 }) end }
  end
  return U.form({ title = "Reverse", fields = fields, boxX = 230, boxW = 210 })
end
