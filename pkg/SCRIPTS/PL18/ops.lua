---------------------------------------------------------------------------
-- PL18 Ultra OS  -  operations core (global PL18OPS), runs in background
-- * battery pack profiles: chemistry, cells (auto), sag filter, average
--   current, remaining capacity and ETA, Polish voice alarms
-- * scale speed from GPS (Froude / linear), Vmax, target overspeed alarm
-- * race timer (NS 1+7, NSS 2+10, run, sprint, custom) with voice count
-- * engine hours with service interval
---------------------------------------------------------------------------
local O = {}
local floor, max, min, abs, sqrt = math.floor, math.max, math.min, math.abs, math.sqrt

local function CF()
  if not PL18CFG then PL18CFG = loadScript("/SCRIPTS/PL18/cfg.lua")() end
  return PL18CFG
end
local function say(k)
  if CF().gget("voice", "1") == "1" then playFile("/SCRIPTS/PL18/snd/" .. ((CF().gget("vgender", "f") == "m") and "plm/" or "pl/") .. k .. ".wav") end
end

-- ---------------------------------------------------------------- battery
-- nominal / warn / critical volts per cell, full charge per cell
O.CHEM = {
  { "LiPo", 3.70, 3.55, 3.35, 4.20 },
  { "LiFe", 3.20, 3.05, 2.85, 3.60 },
  { "Pb (lead)", 2.00, 1.97, 1.90, 2.15 },
  { "NiMH", 1.20, 1.08, 0.98, 1.45 },
}
O.pack = { state = "--" }
local function packSrc()
  local n = CF().get("pk_src", "")
  if n ~= "" then return n end
  local T = PL18TEL
  return T and (T.src.vbat or T.src.rxbt) or nil
end
function O.packCells(v)
  local c = CF().get("pk_cells", 0)
  if c > 0 then return c end
  if not v or v <= 0 then return nil end
  local ch = O.CHEM[CF().get("pk_chem", 1)]
  -- auto: smallest cell count whose full voltage covers the reading
  return max(1, math.ceil(v / (ch[5] + 0.05)))
end
local function packUpdate(now)
  local P = O.pack
  local name = packSrc()
  local v = name and getValue(name) or nil
  if type(v) ~= "number" or v <= 0 then P.v, P.state = nil, "no sensor"; return end
  P.v = v
  local ch = O.CHEM[CF().get("pk_chem", 1)]
  local cells = P.autoCells or O.packCells(v)
  P.autoCells = (CF().get("pk_cells", 0) == 0) and (P.autoCells or cells) or nil
  P.cells = cells
  P.vc = v / cells
  -- remaining by capacity (preferred) or by voltage
  local capa = CF().get("pk_mah", 0)
  local used = PL18TEL and PL18TEL.last.capa or nil
  P.used = used
  if capa > 0 and used then P.pct = max(0, floor(100 - used * 100 / capa))
  else P.pct = max(0, min(100, floor((P.vc - ch[4]) * 100 / (ch[5] - ch[4])))) end
  -- average current (exponential, ~30 s) and ETA
  local cur = PL18TEL and PL18TEL.last.curr or nil
  if cur then P.avg = P.avg and (P.avg * 0.97 + cur * 0.03) or cur end
  if capa > 0 and used and P.avg and P.avg > 0.2 then P.eta = max(0, (capa - used) / (P.avg * 1000 / 60)) else P.eta = nil end
  -- sag filter: alarm only after N seconds below the threshold
  local sag = CF().get("pk_sag", 3) * 100
  local lvl = (P.vc < ch[4]) and 2 or ((P.vc < ch[3]) and 1 or 0)
  if capa > 0 and used and used >= capa * CF().get("pk_warnpct", 80) / 100 then lvl = max(lvl, 1) end
  if lvl > 0 then P.below = P.below or now else P.below = nil end
  local alarm = (P.below and now - P.below >= sag) and lvl or 0
  P.state = ({ [0] = "OK", "LOW", "CRITICAL" })[alarm]
  if alarm > 0 and CF().get("pk_alarm", 1) == 1 and (not P.said or now - P.said > (alarm == 2 and 1000 or 3000)) then
    P.said = now
    say((capa > 0 and used and used >= capa * 0.8) and "cap_low" or "bat_low")
    playHaptic(15, 5)
  end
end
function O.packReset() O.pack = { state = "--" } end

-- ---------------------------------------------------------------- scale speed
O.SCALES = { 10, 15, 20, 25, 35, 48, 50, 72, 100, 144, 200, 350 }
O.spd = { vmax = 0, smax = 0 }
local function spdUpdate(now)
  local T = PL18TEL
  local raw = T and T.last.spd or nil
  local S = O.spd
  if not raw then S.v = nil; return end
  local unitIn = CF().get("ss_in", 1)                 -- 1 km/h, 2 kt
  local kmh = (unitIn == 2) and raw * 1.852 or raw
  local sc = O.SCALES[CF().get("ss_scale", 7)]
  local f = (CF().get("ss_law", 1) == 1) and sqrt(sc) or sc
  S.kmh, S.scaleKmh = kmh, kmh * f
  S.vmax = max(S.vmax, kmh); S.smax = max(S.smax, S.scaleKmh)
  local tgt = CF().get("ss_target", 0)                -- in display unit
  local disp = (CF().get("ss_out", 2) == 2) and S.scaleKmh / 1.852 or S.scaleKmh
  S.disp = disp
  S.over = tgt > 0 and disp > tgt
  if S.over and CF().get("ss_alarm", 1) == 1 and (not S.said or now - S.said > 800) then S.said = now; say("overspd") end
end
function O.spdReset() O.spd = { vmax = 0, smax = 0 } end

-- ---------------------------------------------------------------- race timer
O.RACES = { { "NS", 60, 420 }, { "NSS", 120, 600 }, { "Run", 30, 300 }, { "Sprint", 15, 180 }, { "Custom", 0, 0 } }
O.race = { phase = "idle" }
function O.raceTimes()
  local k = CF().get("rc_preset", 1)
  if k == 5 then return CF().get("rc_prep", 60), CF().get("rc_run", 300) end
  return O.RACES[k][2], O.RACES[k][3]
end
function O.raceStart()
  local R = O.race
  local now = getTime()
  if R.phase == "paused" then R.t0 = now - R.elapsed; R.phase = R.was; return end
  local prep, run = O.raceTimes()
  O.race = { phase = prep > 0 and "prep" or "run", t0 = now, prep = prep, run = run, spoken = {} }
  if prep == 0 then say("start_go") end
end
function O.racePause()
  local R = O.race
  if R.phase == "prep" or R.phase == "run" then R.elapsed = getTime() - R.t0; R.was = R.phase; R.phase = "paused" end
end
function O.raceReset() O.race = { phase = "idle" } end
function O.raceLeft()
  local R = O.race
  if R.phase == "idle" then local p, r = O.raceTimes(); return p > 0 and p or r, p > 0 and "prep" or "run" end
  if R.phase == "done" then return 0, "done" end
  local el = ((R.phase == "paused") and R.elapsed or (getTime() - R.t0)) / 100
  local ph = (R.phase == "paused") and R.was or R.phase
  if ph == "prep" then return max(0, R.prep - el), "prep" end
  return max(0, R.run - el), "run"
end
local function raceUpdate(now)
  local R = O.race
  local sw = CF().get("rc_sw", 0)
  if sw ~= 0 then
    local v = getSwitchValue(sw)
    if v and not O.raceSw then if R.phase == "idle" or R.phase == "paused" then O.raceStart() else O.racePause() end end
    O.raceSw = v
  end
  if R.phase ~= "prep" and R.phase ~= "run" then return end
  local left, ph = O.raceLeft()
  local s = math.ceil(left)
  local function once(key, fn) if not R.spoken[key] then R.spoken[key] = true; fn() end end
  if ph == "prep" then
    if s <= 10 and s > 0 then once("p" .. s, function() playNumber(s, 0) end) end
    if left <= 0 then
      R.phase = "run"; R.t0 = now; R.spoken = {}
      say("start_go"); playHaptic(30, 0)
    end
  else
    if s == 60 then once("r60", function() say("one_min") end) end
    if s == 30 then once("r30", function() playDuration(30) end) end
    if s <= 10 and s > 0 then once("r" .. s, function() playNumber(s, 0) end) end
    if left <= 0 then
      R.phase = "done"; say("time_up"); playHaptic(50, 0)
      local T = PL18TEL
      if T and T.saveReport then
        local dt = getDateTime and getDateTime() or {}
        T.saveReport({ date = string.format("%02d.%02d %02d:%02d R", dt.day or 0, dt.mon or 0, dt.hour or 0, dt.min or 0),
          dur = R.run, alt = T.flight and T.flight.alt, spd = O.spd.vmax > 0 and O.spd.vmax or nil,
          rx = T.flight and T.flight.rx, rq = T.flight and T.flight.rq, cur = T.flight and T.flight.cur,
          cap = T.last.capa, dist = T.flight and T.flight.dist, vmax = T.flight and T.flight.vmax })
      end
    end
  end
end

-- ---------------------------------------------------------------- engine hours
O.eng = {}
local function engUpdate(now)
  local thr = getValue("thr") or -1024
  -- mode 1: throttle centred (boats, forward / reverse), mode 2: throttle at the low end (planes)
  local running
  if CF().get("eng_mode", 1) == 1 then running = abs(thr) > 60 else running = thr > -960 end
  local E = O.eng
  if running then
    E.acc = (E.acc or 0) + (now - (E.t or now))
  end
  E.t = now
  if (E.acc or 0) >= 3000 then             -- save every 30 s of running
    CF().set("eng_s", CF().get("eng_s", 0) + floor(E.acc / 100))
    E.acc = E.acc % 100
  end
end
function O.engSeconds() return CF().get("eng_s", 0) + floor((O.eng.acc or 0) / 100) end
function O.engService()
  local h = CF().get("eng_svc", 10)
  if h <= 0 then return nil end
  return (O.engSeconds() - CF().get("eng_last", 0)) / 3600 >= h
end

-- ---------------------------------------------------------------- update
O.t = 0
function O.update()
  local now = getTime()
  raceUpdate(now)
  if now - O.t < 50 then return end
  O.t = now
  pcall(packUpdate, now)
  pcall(spdUpdate, now)
  pcall(engUpdate, now)
end

return O
