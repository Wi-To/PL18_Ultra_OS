-- Range test / Stick calibration / Position switch (PL18 14.4-14.6)
return function(L, U, M, A)
  local function i(label, v) return { t = "info", label = label, value = function() return v end } end
  return U.form({ title = "Tools", boxX = 230, boxW = 230, fields = {
    i("Range test", "MDL > Setup > RF > Range"),
    i("Stick calibration", "SYS > Hardware > Calibration"),
    i("Position switch (6POS)", "SYS > Hardware"),
    i("Receiver bind / failsafe", "MDL > Setup > RF"),
    i("Firmware update", "EdgeTX Buddy / bootloader"),
  } })
end
