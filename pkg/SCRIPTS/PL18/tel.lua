---------------------------------------------------------------------------
-- PL18 Ultra OS  -  telemetry recorder (shared, global PL18TEL)
-- * finds the sensors of the model by role (altitude, vario, RX battery, ...)
-- * keeps 2 minutes of history per role (2 samples / s) for live graphs
-- * GPS: home point, distance / bearing, trail of the last positions
-- * flight detection (telemetry link up -> lost for 15 s) with statistics,
--   automatic flight report and a history of the last 10 flights
-- Driven from the main widget (refresh + background) and from the menu.
---------------------------------------------------------------------------
local T = { N = 240, PERIOD = 50 }
local floor, abs, max, min, sqrt = math.floor, math.abs, math.max, math.min, math.sqrt
local sin, cos, atan2, rad, deg = math.sin, math.cos, math.atan, math.rad, math.deg

-- role -> candidate sensor names (first one present wins), label, unit text
T.ROLES = {
  { id = "alt",  names = { "Alt", "GAlt", "Altd" },        label = "Altitude",  unit = "m" },
  { id = "vspd", names = { "VSpd", "Vspd", "Vario" },      label = "Vario",     unit = "m/s" },
  { id = "spd",  names = { "GSpd", "ASpd", "Spd" },        label = "Speed",     unit = "km/h" },
  { id = "rxbt", names = { "RxBt", "A1", "VFAS", "BtRx" }, label = "RX batt",   unit = "V" },
  { id = "vbat", names = { "VFAS", "Bat", "Batt", "A2" },  label = "Battery",   unit = "V" },
  { id = "curr", names = { "Curr", "Cur", "Amps" },        label = "Current",   unit = "A" },
  { id = "capa", names = { "Capa", "Fuel", "mAh" },        label = "Used",      unit = "mAh" },
  { id = "rq",   names = { "RQly", "1RSS", "RSSI", "Sig" }, label = "Link",     unit = "%" },
  { id = "tmp",  names = { "Tmp1", "Temp", "EscT", "Tmp" }, label = "Temp",     unit = "C" },
  { id = "rpm",  names = { "RPM", "Rpm", "ERPM" },         label = "RPM",       unit = "" },
}

T.buf, T.head, T.count = {}, 0, 0
T.src = {}            -- role id -> sensor name present in the model
T.last = {}           -- role id -> last value
T.trail, T.home, T.pos = {}, nil, nil
T.flight = nil        -- current flight statistics
T.report = nil        -- last finished flight (table), T.newReport = true once
T.t = 0

local function sensorNames()
  local set = {}
  for i = 0, 59 do
    local s = model.getSensor and model.getSensor(i)
    if s and s.name and s.name ~= "" then set[s.name] = s end
  end
  return set
end

-- (re)discover sensors; called on start and every 10 s
function T.discover()
  local set = sensorNames()
  T.src, T.sens = {}, set
  for _, r in ipairs(T.ROLES) do
    for _, n in ipairs(r.names) do
      if set[n] then T.src[r.id] = n; break end
    end
  end
  -- don't use the same sensor for RX battery and main battery
  if T.src.vbat and T.src.vbat == T.src.rxbt then T.src.vbat = nil end
  T.gps = nil
  for _, n in ipairs({ "GPS", "Gps" }) do if set[n] then T.gps = n end end
  T.hdg = set["Hdg"] and "Hdg" or nil
  T.sats = set["Sats"] and "Sats" or nil
  T.disc = getTime()
end

function T.role(id)
  for _, r in ipairs(T.ROLES) do if r.id == id then return r end end
end

-- unit text of a role, from the sensor itself when known
local UNITS = { [1] = "V", [2] = "A", [3] = "mA", [4] = "kt", [5] = "m/s", [6] = "ft/s", [7] = "km/h", [8] = "mph",
  [9] = "m", [10] = "ft", [11] = "C", [12] = "F", [13] = "%", [14] = "mAh", [15] = "W", [16] = "mW", [17] = "dB",
  [18] = "rpm", [19] = "g", [20] = "deg", [21] = "rad", [22] = "ml", [23] = "fOz" }
function T.unit(id)
  local n = T.src[id]
  local s = n and T.sens and T.sens[n]
  if s and s.unit and UNITS[s.unit] then return UNITS[s.unit] end
  local r = T.role(id)
  return r and r.unit or ""
end
function T.unitCode(id)
  local n = T.src[id]
  local s = n and T.sens and T.sens[n]
  return s and s.unit or 0
end
function T.prec(id)
  local n = T.src[id]
  local s = n and T.sens and T.sens[n]
  return s and s.prec or 0
end

local function val(name)
  if not name then return nil end
  local v = getValue(name)
  if type(v) ~= "number" then return nil end
  return v
end

-- great-circle distance (m) and initial bearing (deg) between two GPS points
function T.distBrg(a, b)
  local R = 6371000
  local la1, la2 = rad(a.lat), rad(b.lat)
  local dla, dlo = la2 - la1, rad(b.lon - a.lon)
  local h = sin(dla / 2) ^ 2 + cos(la1) * cos(la2) * sin(dlo / 2) ^ 2
  local d = 2 * R * atan2(sqrt(h), sqrt(max(0, 1 - h)))
  local y = sin(dlo) * cos(la2)
  local x = cos(la1) * sin(la2) - sin(la1) * cos(la2) * cos(dlo)
  local b2 = (deg(atan2(y, x)) + 360) % 360
  return d, b2
end
-- local metric offset (east, north) of b from a
function T.en(a, b)
  local d, brg = T.distBrg(a, b)
  return d * sin(rad(brg)), d * cos(rad(brg))
end

function T.linked()
  local rq = val(T.src.rq)
  if rq and rq > 0 then return true end
  local ok, r = pcall(getRSSI)
  return ok and r and r > 0 or false
end

local function readGPS()
  if not T.gps then return nil end
  local g = getValue(T.gps)
  if type(g) == "table" and g.lat and g.lon and (g.lat ~= 0 or g.lon ~= 0) then return g end
  return nil
end

function T.setHome()
  if T.pos then T.home = { lat = T.pos.lat, lon = T.pos.lon }; T.trail = {}; return true end
  return false
end

-- ------------------------------------------------------------- flight stats
local function newFlight(now)
  return { t0 = now, tlast = now, dur = 0, alt = nil, spd = nil, rx = nil, rq = nil, cur = nil, cap = nil, dist = 0, vmax = nil }
end
local function upd(f, k, v, isMin)
  if v == nil then return end
  if f[k] == nil then f[k] = v
  elseif isMin then if v < f[k] then f[k] = v end
  elseif v > f[k] then f[k] = v end
end

local function finishFlight()
  local f = T.flight
  T.flight = nil
  if not f or f.dur < 30 then return end
  local dt = getDateTime and getDateTime() or {}
  f.date = string.format("%02d.%02d %02d:%02d", dt.day or 0, dt.mon or 0, dt.hour or 0, dt.min or 0)
  T.report, T.newReport = f, true
  T.saveReport(f)
end

local KEYS = { "date", "dur", "alt", "spd", "rx", "rq", "cur", "cap", "dist", "vmax" }
function T.saveReport(f)
  if not PL18CFG then PL18CFG = loadScript("/SCRIPTS/PL18/cfg.lua")() end
  local parts = {}
  for _, k in ipairs(KEYS) do
    local v = f[k]
    if type(v) == "number" then v = string.gsub(string.format("%.2f", v), "%.?0+$", "") end
    parts[#parts + 1] = v ~= nil and tostring(v) or ""
  end
  local hist = T.history()
  table.insert(hist, 1, table.concat(parts, ";"))
  while #hist > 10 do table.remove(hist) end
  PL18CFG.set("fl_hist", table.concat(hist, "|"))
  PL18CFG.set("fl_count", (tonumber(PL18CFG.get("fl_count", 0)) or 0) + 1)
end
-- list of raw history strings (newest first)
function T.history()
  if not PL18CFG then PL18CFG = loadScript("/SCRIPTS/PL18/cfg.lua")() end
  local s = tostring(PL18CFG.get("fl_hist", "") or "")
  local out = {}
  for e in string.gmatch(s, "[^|]+") do out[#out + 1] = e end
  return out
end
function T.parse(e)
  local f, i = {}, 1
  for v in string.gmatch(e .. ";", "([^;]*);") do
    local k = KEYS[i]
    if k then f[k] = (k == "date") and v or tonumber(v) end
    i = i + 1
  end
  return f
end

-- ------------------------------------------------------------------ update
function T.update()
  local now = getTime()
  if not T.disc or now - T.disc > 1000 then T.discover() end
  if now - T.t < T.PERIOD then return end
  local dtick = (T.t > 0) and (now - T.t) or T.PERIOD
  T.t = now
  -- sample every role into the ring buffer
  T.head = T.head % T.N + 1
  T.count = min(T.N, T.count + 1)
  for _, r in ipairs(T.ROLES) do
    local v = val(T.src[r.id])
    T.last[r.id] = v
    local b = T.buf[r.id]
    if not b then b = {}; T.buf[r.id] = b end
    b[T.head] = v or false
  end
  -- GPS
  local g = readGPS()
  if g then
    local prev = T.pos
    T.pos = { lat = g.lat, lon = g.lon }
    if not T.home then T.home = { lat = g.lat, lon = g.lon }; T.homeNew = true end
    local lastT = T.trail[#T.trail]
    if not lastT or T.distBrg(lastT, T.pos) > 3 then
      T.trail[#T.trail + 1] = { lat = g.lat, lon = g.lon }
      if #T.trail > 150 then table.remove(T.trail, 1) end
      if prev then
        local d, b = T.distBrg(prev, T.pos)
        if d > 1 then T.course = b end
      end
    end
    T.lastFix = now
  end
  -- flight detection
  local link = T.linked()
  if link then
    if not T.flight then T.flight = newFlight(now) end
    local f = T.flight
    f.dur = f.dur + dtick / 100
    f.tlast = now
    local alt = T.last.alt
    upd(f, "alt", alt)
    upd(f, "spd", T.last.spd)
    upd(f, "rx", T.last.rxbt, true)
    upd(f, "rq", T.last.rq, true)
    upd(f, "cur", T.last.curr)
    if T.last.capa then f.cap = T.last.capa end
    upd(f, "vmax", T.last.vspd)
    if T.home and T.pos then f.dist = max(f.dist, T.distBrg(T.home, T.pos)) end
  elseif T.flight and now - T.flight.tlast > 1500 then
    finishFlight()
  end
end

-- history of a role as an ordered array (oldest first), false = no data
-- padded at the front with false so the newest sample is always at index N
function T.series(id)
  local b, out = T.buf[id], {}
  local pad = T.N - T.count
  for k = 1, pad do out[k] = false end
  if not b then for k = pad + 1, T.N do out[k] = false end; return out end
  for k = 1, T.count do
    local i = (T.head - T.count + k - 1) % T.N + 1
    out[pad + k] = b[i]
  end
  return out
end

-- speak a flight report (Polish prompts + EdgeTX number voice)
function T.speak(f, A)
  if not f then return end
  local say = A and A.say or function() end
  say("report")
  if f.dur then say("r_time"); playDuration(floor(f.dur)) end
  if f.alt then say("r_alt"); playNumber(floor(f.alt + 0.5), 9) end
  if f.spd then say("r_spd"); playNumber(floor(f.spd + 0.5), T.unitCode("spd") ~= 0 and T.unitCode("spd") or 7) end
  if f.rx then say("r_rx"); playNumber(floor(f.rx * 10 + 0.5), 1, PREC1) end
  if f.dist and f.dist > 0 then say("r_dist"); playNumber(floor(f.dist + 0.5), 9) end
  if f.cap then say("r_cap"); playNumber(floor(f.cap + 0.5), 14) end
end

return T
