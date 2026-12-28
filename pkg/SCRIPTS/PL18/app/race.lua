-- Race timer: presets NS 1:00 + 7:00, NSS 2:00 + 10:00, Run, Sprint, Custom.
-- Preparation and run count-down with voice (last 10 s, 1 min, 30 s),
-- hardware start switch, result saved to the flight / run history.
return function(L, U, M, A)
  local C = L.C
  local CF = A.CF
  local O = A.OPS
  local floor = math.floor
  local function mmss(s) s = math.max(0, math.ceil(s)); return string.format("%d:%02d", floor(s / 60), s % 60) end
  local function setupForm()
    local PR = {}
    for i, r in ipairs(O.RACES) do PR[i] = (i == 5) and "Custom" or string.format("%s  %s + %s", r[1], mmss(r[2]), mmss(r[3])) end
    return U.form({ title = "Race timer settings", fields = {
      { t = "choice", label = "Preset", list = PR, get = function() return CF.get("rc_preset", 1) end, set = function(v) CF.set("rc_preset", v); O.raceReset() end },
      { t = "num", label = "Custom preparation", min = 0, max = 300, step = 15, default = 60, fmt = mmss, get = function() return CF.get("rc_prep", 60) end, set = function(v) CF.set("rc_prep", v) end },
      { t = "num", label = "Custom run", min = 30, max = 1800, step = 30, default = 300, fmt = mmss, get = function() return CF.get("rc_run", 300) end, set = function(v) CF.set("rc_run", v) end },
      { t = "sw", label = "Start / pause switch", get = function() return CF.get("rc_sw", 0) end, set = function(v) CF.set("rc_sw", v) end },
    }, hint = "Voice: last 10 s, 1 minute, 30 s; result goes to the history" })
  end
  local P = {}
  function P.draw(st, s)
    U.header(s, "Race timer")
    local R = O.race
    local left, ph = O.raceLeft()
    local k = CF.get("rc_preset", 1)
    local prep, run = O.raceTimes()
    local labels = { prep = "PREPARATION", run = "RUN", done = "FINISHED" }
    local col = (ph == "prep") and C.YELLOW or ((ph == "done") and C.RED or C.GREEN)
    L.text(8, 28, O.RACES[k][1] .. "   " .. mmss(prep) .. " + " .. mmss(run), C.WHITE)
    L.text(444, 30, R.phase == "paused" and "PAUSED" or (R.phase == "idle" and "READY" or labels[ph]), SMLSIZE + col + RIGHT)
    L.card(20, 50, 410, 122, 10, lcd.RGB(8, 20, 16), C.EDGE)
    L.sevenSeg(mmss(left), L.X(20), L.Y(54), L.X(430) - L.X(20), L.Y(168) - L.Y(54), col, true)
    -- progress of the current phase
    local total = (ph == "prep") and prep or run
    local fr = (total > 0) and (1 - left / total) or 0
    L.rrect(20, 180, 410, 8, 4, C.PANEL)
    local pw = floor(410 * math.max(0, math.min(1, fr)))
    if pw > 0 then L.rrect(20, 180, math.max(pw, 8), 8, 4, col) end
    local running = R.phase == "prep" or R.phase == "run"
    U.button(6, 226, 140, 34, running and "Pause" or "Start", "on")
    U.button(152, 226, 100, 34, "Reset")
    U.button(334, 226, 110, 34, "Settings")
  end
  function P.touch(st, ts)
    local R = O.race
    if L.hit(ts, 6, 222, 140, 42) then
      if R.phase == "prep" or R.phase == "run" then O.racePause() else if R.phase == "done" then O.raceReset() end; O.raceStart() end
      return true
    end
    if L.hit(ts, 152, 222, 100, 42) then O.raceReset(); return true end
    if L.hit(ts, 334, 222, 110, 42) then return setupForm() end
  end
  function P.key(st, ev)
    if ev == EVT_VIRTUAL_ENTER then return P.touch(st, { x = floor(70 * L.sx), y = floor(240 * L.sy) }) end
  end
  return P
end
