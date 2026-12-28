-- Gyroscope (PL18 manual 9.18): gyro gain per condition on GYRO channel
return function(L, U, M, A)
  local c = M.chOf("GYRO")
  if c then local i = M.mixFind(c, "GY"); if i then M.mixDel(c, i) end end   -- replace wizard default
  return A.load("fmvalues")("Gyroscope", "GYRO", "GY", "gain", 50, "Gyro gain per condition (+ = heading hold)")
end
