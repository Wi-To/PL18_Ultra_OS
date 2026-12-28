-- Model alarm (PL18 manual 7.16): low voltage, signal low, telemetry loss,
-- custom alarms
return function(L, U, M, A)
  local AC = A.load("alarmcore")
  local function st(k) return function() local v = A.CF.get(k .. "_ls", -1); return v >= 0 and "ON" or "OFF" end end
  local function item(label, spec) return { t = "link", label = label, value = st(spec.key), open = function() return AC(spec) end } end
  return U.form({ title = "Model alarm", fields = {
    item("Low voltage (RX)", { key = "rxlow", title = "Low voltage", sensors = { "RxBt", "A1", "VFAS" }, op = 2, thr = 6.8, sound = 19, voice = "rx_low", rep = 10 }),
    item("Signal low", { key = "siglow", title = "Signal low", sensors = { "RQly", "RSSI", "1RSS" }, op = 2, thr = 50, sound = 19, voice = "sig_low", rep = 5 }),
    item("Telemetry loss", { key = "tlost", title = "Telemetry loss", sensors = { "RQly", "RSSI" }, op = 2, thr = 1, sound = 19, voice = "tel_lost", rep = 5, delay = 20 }),
    item("Custom alarm 1", { key = "cust1", title = "Custom alarm 1", sensors = {}, op = 1, thr = 0, sound = 1, voice = "alarm", rep = 0 }),
    item("Custom alarm 2", { key = "cust2", title = "Custom alarm 2", sensors = {}, op = 1, thr = 0, sound = 1, voice = "alarm", rep = 0 }),
    item("Custom alarm 3", { key = "cust3", title = "Custom alarm 3", sensors = {}, op = 1, thr = 0, sound = 1, voice = "alarm", rep = 0 }),
    { t = "info", label = "Power-on checks", value = function() return "MDL > Setup > Pre-start" end },
  } })
end
