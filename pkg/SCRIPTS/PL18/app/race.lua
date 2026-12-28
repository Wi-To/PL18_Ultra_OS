-- Race timer with the dock-clock rules of the NS/NSS competition system:
-- Call 1 min -> Preparation -> Run -> Dock (3 s, ends the run).
-- Phases can be switched off with check boxes; every event can be put on a switch
-- (start / pause, dock, next phase, reset). Result goes to the run history.
return function(L, U, M, A)
  local C = L.C
  local CF = A.CF
  local O = A.OPS
  local floor = math.floor
  local function mmss(s) s = math.max(0, math.ceil(s)); return string.format("%d:%02d", floor(s / 60), s % 60) end
  local NAMES = { call = "CALL", prep = "PREPARATION", run = "RUN", dock = "DOCK", done = "FINISHED" }
  local SHORT = { call = "Call 1:00", prep = "Preparation", run = "Run", dock = "Dock 3 s" }

  local function setupForm()
    local PR = {}
    for i, r in ipairs(O.RACES) do PR[i] = (i == O.CUSTOM) and "Custom" or string.format("%s  %s + %s", r[1], mmss(r[2]), mmss(r[3])) end
    local function b(key, def) return { get = function() return CF.get(key, def) == 1 end, set = function(v) CF.set(key, v and 1 or 0) end } end
    local function f(t) return t end
    return U.form({ title = "Race timer settings", fields = function()
      local B = {
        { t = "choice", label = "Class", list = PR, get = function() return CF.get("rc_preset", 1) end, set = function(v) CF.set("rc_preset", v); O.raceReset() end },
        { t = "num", label = "Custom preparation", min = 0, max = 1800, step = 15, default = 120, fmt = mmss, get = function() return CF.get("rc_prep", 120) end, set = function(v) CF.set("rc_prep", v) end },
        { t = "num", label = "Custom run", min = 30, max = 3600, step = 30, default = 420, fmt = mmss, get = function() return CF.get("rc_run", 420) end, set = function(v) CF.set("rc_run", v) end },
      }
      local function add(label, key, def) local x = b(key, def); B[#B + 1] = { t = "bool", label = label, get = x.get, set = x.set } end
      add("Phase: call (1 min)", "rc_call", 1)
      add("Phase: preparation", "rc_prepon", 1)
      add("Phase: run", "rc_runon", 1)
      add("Auto: preparation after call", "rc_autoprep", 1)
      add("Auto: run after preparation", "rc_autotrans", 1)
      add("Auto: run starts by itself", "rc_autorun", 0)
      add("Double beep every minute of the run", "rc_minbeep", 1)
      B[#B + 1] = { t = "sw", label = "Switch: start / pause", get = function() return CF.get("rc_sw", 0) end, set = function(v) CF.set("rc_sw", v) end }
      B[#B + 1] = { t = "sw", label = "Switch: dock (3 s)", get = function() return CF.get("rc_dsw", 0) end, set = function(v) CF.set("rc_dsw", v) end }
      B[#B + 1] = { t = "sw", label = "Switch: next phase", get = function() return CF.get("rc_nsw", 0) end, set = function(v) CF.set("rc_nsw", v) end }
      B[#B + 1] = { t = "sw", label = "Switch: reset", get = function() return CF.get("rc_rsw", 0) end, set = function(v) CF.set("rc_rsw", v) end }
      return B
    end, hint = "Last 5 s: beep every second. Dock ends the run after 3 s." })
  end

  local P = {}
  function P.draw(st, s)
    U.header(s, "Race timer")
    local R = O.race
    local left, ph = O.raceLeft()
    local k = CF.get("rc_preset", 1)
    local prep, run = O.raceTimes()
    local col = (ph == "call" and C.MINT) or (ph == "prep" and C.YELLOW) or (ph == "dock" and C.MINT) or (ph == "done" and C.RED) or C.GREEN
    local cls = (O.RACES[k] and k ~= O.CUSTOM) and O.RACES[k][1] or "Custom"
    L.text(8, 28, cls .. "   " .. mmss(prep) .. " + " .. mmss(run), SMLSIZE + C.WHITE)
    local state = NAMES[ph] or ""
    if R.phase == "idle" then state = "READY" elseif R.running == false and ph ~= "done" then state = L.tr(state) .. "  (" .. L.tr("PAUSED") .. ")" end
    L.text(444, 28, state, SMLSIZE + col + RIGHT)
    -- phase chips: enabled phases, current one highlighted
    local x = 20
    for _, p in ipairs({ "call", "prep", "run", "dock" }) do
      local on = (p == "dock") or O.phaseOn(p)
      local cur = (p == ph)
      local w = (p == "prep") and 110 or 92
      if on then
        L.card(x, 46, w, 18, 9, cur and C.MINTBG or C.CARD, cur and col or C.EDGE, false)
        L.ctext(x, 46, w, 18, SHORT[p], SMLSIZE + (cur and col or C.GREY))
      else
        L.rframe(x, 46, w, 18, 9, C.PANEL, 1)
        L.ctext(x, 46, w, 18, SHORT[p], SMLSIZE + C.DGREY)
      end
      x = x + w + 8
    end
    L.card(20, 70, 410, 104, 10, lcd.RGB(8, 20, 16), C.EDGE)
    L.sevenSeg(mmss(left), L.X(20), L.Y(73), L.X(430) - L.X(20), L.Y(171) - L.Y(73), col, true)
    -- progress of the current phase
    local total = (R.len and R.len > 0) and R.len or 1
    local fr = (ph == "done") and 1 or ((R.phase == "idle") and 0 or (1 - left / total))
    L.rrect(20, 180, 410, 8, 4, C.PANEL)
    local pw = floor(410 * math.max(0, math.min(1, fr)))
    if pw > 0 then L.rrect(20, 180, math.max(pw, 8), 8, 4, col) end
    if ph == "done" and R.used then
      L.text(20, 194, (R.dock and "Dock OK - run time " or "Run time ") .. mmss(R.used), SMLSIZE + C.WHITE)
    end
    local running = R.running == true
    U.button(6, 226, 120, 34, running and "Pause" or "Start", "on")
    U.button(132, 226, 92, 34, "Dock", (R.phase == "run") and "on" or "dim")
    U.button(230, 226, 72, 34, "Next", (R.phase == "call" or R.phase == "prep") and nil or "dim")
    U.button(308, 226, 66, 34, "Reset")
    U.button(380, 226, 64, 34, "Set")
  end
  function P.touch(st, ts)
    local R = O.race
    if L.hit(ts, 6, 222, 120, 42) then
      if R.running then O.racePause() else O.raceStart() end
      return true
    end
    if L.hit(ts, 132, 222, 92, 42) then O.raceDock(); return true end
    if L.hit(ts, 230, 222, 72, 42) then O.raceNext(); return true end
    if L.hit(ts, 308, 222, 66, 42) then O.raceReset(); return true end
    if L.hit(ts, 380, 222, 64, 42) then return setupForm() end
  end
  function P.key(st, ev)
    if ev == EVT_VIRTUAL_ENTER then return P.touch(st, { x = floor(60 * L.sx), y = floor(240 * L.sy) }) end
  end
  return P
end
