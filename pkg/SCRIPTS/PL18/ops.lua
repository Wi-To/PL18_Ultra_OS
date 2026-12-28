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
-- Dock clock rules of the NS/NSS competition system (RumbaZSZ "Zegar pomostowy"):
-- Call 1 min -> Preparation (class) -> Run (class) -> Dock 3 s ends the run.
-- Each phase can be switched off; auto steps: prep after call, run after prep,
-- run starts by itself (or waits for Start). Last 5 s beep every second,
-- double beep every full minute of the run, separate signals for end / dock.
O.RACES = {
  { "F2-A / F2-B / F2-C", 120, 420 }, { "F4-A / F4-B / F4-C", 120, 420 }, { "F6 / F7", 600, 900 },
  { "F-DS", 900, 900 }, { "F-S", 300, 600 }, { "NSS", 240, 900 }, { "Custom", 0, 0 },
}
O.CUSTOM = #O.RACES
O.PHASES = { "call", "prep", "run" }
O.race = { phase = "idle" }
local function rcfg(k, d) return CF().get(k, d) end
function O.raceTimes()
  local k = rcfg("rc_preset", 1)
  if k == O.CUSTOM or not O.RACES[k] then return rcfg("rc_prep", 120), rcfg("rc_run", 420) end
  return O.RACES[k][2], O.RACES[k][3]
end
function O.phaseOn(ph)
  if ph == "call" then return rcfg("rc_call", 1) == 1 end
  if ph == "prep" then return rcfg("rc_prepon", 1) == 1 end
  return rcfg("rc_runon", 1) == 1
end
local function phaseLen(ph)
  local prep, run = O.raceTimes()
  if ph == "call" then return 60 end
  if ph == "prep" then return prep end
  return run
end
local function firstPhase(from)
  local seen = (from == nil)
  for _, ph in ipairs(O.PHASES) do
    if seen and O.phaseOn(ph) and phaseLen(ph) > 0 then return ph end
    if ph == from then seen = true end
  end
  return nil
end
local function tone(f, d) playTone(f, d, 0) end
-- set a phase: running now or waiting for Start
local function enter(ph, run)
  O.race = { phase = ph, len = phaseLen(ph), left = phaseLen(ph), running = run, t0 = getTime(), spoken = {} }
  if run then tone(ph == "run" and 1250 or 1050, 120) end
  if run and ph == "run" then say("start_go") end
end
function O.raceStart()
  local R = O.race
  if R.phase == "idle" or R.phase == "done" then
    local ph = firstPhase(nil)
    if ph then enter(ph, true) end
    return
  end
  if R.phase == "dock" then return end
  if not R.running then R.running = true; R.t0 = getTime() - (R.len - R.left) * 100; tone(1050, 90) end
end
function O.racePause()
  local R = O.race
  if R.running and R.phase ~= "dock" then R.running = false; R.left = O.raceLeft(); tone(620, 90) end
end
function O.raceReset() O.race = { phase = "idle" }; tone(500, 70) end
-- skip to the next enabled phase (e.g. the competitor is ready before preparation ends)
function O.raceNext()
  local R = O.race
  if R.phase == "idle" or R.phase == "done" or R.phase == "dock" then return end
  local nxt = firstPhase(R.phase)
  if nxt then enter(nxt, true) end
end
-- dock: only during the run, 3 s count with a beep each second, then the run is over
function O.raceDock()
  local R = O.race
  if R.phase ~= "run" then return false end
  local used = R.len - O.raceLeft()
  O.race = { phase = "dock", len = 3, left = 3, running = true, t0 = getTime(), spoken = {}, used = used, beep = 3 }
  tone(1650, 160)
  return true
end
function O.raceLeft()
  local R = O.race
  if R.phase == "idle" then local ph = firstPhase(nil); return ph and phaseLen(ph) or 0, ph or "run" end
  if R.phase == "done" then return 0, "done" end
  if not R.running then return R.left, R.phase end
  return max(0, R.len - (getTime() - R.t0) / 100), R.phase
end
local function finishRun(dock, used)
  local R = O.race
  O.race = { phase = "done", dock = dock, used = used }
  if dock then tone(1650, 250); tone(1950, 400) else tone(880, 700) end
  say("time_up"); playHaptic(50, 0)
  local T = PL18TEL
  if T and T.saveReport then
    local dt = getDateTime and getDateTime() or {}
    T.saveReport({ date = string.format("%02d.%02d %02d:%02d R", dt.day or 0, dt.mon or 0, dt.hour or 0, dt.min or 0),
      dur = floor(used or 0), alt = T.flight and T.flight.alt, spd = O.spd.vmax > 0 and O.spd.vmax or nil,
      rx = T.flight and T.flight.rx, rq = T.flight and T.flight.rq, cur = T.flight and T.flight.cur,
      cap = T.last.capa, dist = T.flight and T.flight.dist, vmax = T.flight and T.flight.vmax })
  end
end
local function edge(key, sw)
  local v = (sw ~= 0) and getSwitchValue(sw) or false
  local was = O[key]; O[key] = v
  return v and not was
end
local function raceUpdate(now)
  if edge("raceSw", rcfg("rc_sw", 0)) then
    local R = O.race
    if R.running then O.racePause() else O.raceStart() end
  end
  if edge("dockSw", rcfg("rc_dsw", 0)) then O.raceDock() end
  if edge("nextSw", rcfg("rc_nsw", 0)) then O.raceNext() end
  if edge("resetSw", rcfg("rc_rsw", 0)) then O.raceReset() end
  local R = O.race
  if not R.running then return end
  local left = O.raceLeft()
  local s = math.ceil(left)
  local function once(key, fn) if not R.spoken[key] then R.spoken[key] = true; fn() end end
  if R.phase == "dock" then
    if s < R.beep and s > 0 then R.beep = s; tone(1650, 160) end
    if left <= 0 then finishRun(true, R.used) end
    return
  end
  if s <= 5 and s > 0 then once("c" .. s, function() tone(1500, 90) end) end
  if R.phase == "run" and s > 5 and s % 60 == 0 and rcfg("rc_minbeep", 1) == 1 then
    once("m" .. s, function() tone(1350, 80); tone(1350, 80) end)
  end
  if left > 0 then return end
  -- phase over
  if R.phase == "run" then finishRun(false, R.len); return end
  local nxt = firstPhase(R.phase)
  if not nxt then O.race = { phase = "done" }; tone(880, 700); return end
  if nxt == "prep" then enter(nxt, rcfg("rc_autoprep", 1) == 1)
  elseif rcfg("rc_autotrans", 1) == 1 then enter(nxt, rcfg("rc_autorun", 0) == 1)
  else enter(nxt, false) end
  tone(880, 400)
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
