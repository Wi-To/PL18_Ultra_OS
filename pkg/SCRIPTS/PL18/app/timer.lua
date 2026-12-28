-- Timers (PL18 7.14): tabs Timer 1 / Timer 2 / Engine timer / Model timer,
-- big digits, Reset, Start/Stop and the timer settings
return function(L, U, M, A)
  local C, X, Y = L.C, L.X, L.Y
  local TABS = { "Timer 1", "Timer 2", "Engine timer", "Model timer" }
  local MODES = { "OFF", "ON", "Start", "Throttle", "Throttle %", "Thr. start" }
  local BEEPS = { "Silent", "Beeps", "Voice", "Haptic" }
  local function tset(i, p) model.setTimer(i, p) end
  local function hms(v)
    v = math.max(0, math.floor(v))
    local h = math.floor(v / 3600)
    -- flight timers: MM:SS (HH:MM:SS past an hour); model timer: hours can run high
    if h == 0 then return string.format("%02d:%02d", math.floor(v / 60) % 60, v % 60) end
    return string.format("%d:%02d:%02d", h, math.floor(v / 60) % 60, v % 60)
  end
  local P = {}
  local function rowsFor(tab)
    local i = tab - 1
    local function g(k) return model.getTimer(i)[k] end
    if tab == 4 then
      return { { "Total model time", function() return hms(A.CF.get("mtime", 0)) end } }
    end
    local r = {
      { "Mode", function() return MODES[(g("mode") or 0) + 1] end, function() local l = {}; for k, n in ipairs(MODES) do l[k] = { k, n } end
          return U.picker("Timer mode", l, (g("mode") or 0) + 1, function(v) tset(i, { mode = v - 1 }) end) end },
      { "Switch", function() return U.swName(g("switch")) end, function() return U.picker("Timer switch", U.switchList(), g("switch"), function(v) tset(i, { switch = v }) end) end },
      { "Start time", function() local v = g("start") or 0; return v == 0 and "Count up" or U.timeFmt(v) end, function()
          return U.numEditor({ label = "Start time (0 = up)", min = 0, max = 35999, step = 5, fmt = U.timeFmt, track = false,
            get = function() return g("start") or 0 end, set = function(v) tset(i, { start = v, value = v }) end }) end },
      { "Alarm", function() return BEEPS[(g("countdownBeep") or 0) + 1] end, function() local l = {}; for k, n in ipairs(BEEPS) do l[k] = { k, n } end
          return U.picker("Count-down alarm", l, (g("countdownBeep") or 0) + 1, function(v) tset(i, { countdownBeep = v - 1 }) end) end },
    }
    return r
  end
  function P.draw(st, s)
    st.tab = st.tab or 1
    U.header(s, TABS[st.tab])
    for k = 1, 4 do
      local x = (k - 1) * 111.5
      U.button(x + 1, 24, 109, 26, TABS[k], (k == st.tab) and "on" or nil)
    end
    local txt
    if st.tab == 4 then txt = hms(A.CF.get("mtime", 0))
    else
      local tm = L.timer(st.tab - 1)
      local v = tm and tm.value or 0
      txt = hms(math.abs(v))
    end
    L.sevenSeg(txt, X(4), Y(54), X(300) - X(4), Y(112) - Y(54), C.WHITE)
    U.pill(316, 60, 124, 34, "Reset")
    if st.tab < 4 then
      local tm = L.timer(st.tab - 1)
      U.button(316, 100, 124, 26, (tm and tm.run) and "Stop" or "Start", (tm and tm.run) and "on" or nil)
    end
    local rs = rowsFor(st.tab)
    for k, r in ipairs(rs) do
      local y = 132 + (k - 1) * 28
      L.vtext(6, y + 13, r[1], C.WHITE)
      U.box(220, y + 2, 220, 24, r[2](), false)
    end
    if st.tab == 3 then L.text(6, 244, "Engine timer runs while the throttle is open (mode Throttle)", SMLSIZE + C.DGREY) end
  end
  function P.touch(st, ts)
    for k = 1, 4 do if L.hit(ts, (k - 1) * 111.5, 22, 111, 30) then st.tab = k; return true end end
    if L.hit(ts, 312, 56, 132, 40) then
      if st.tab == 4 then return U.confirm("Reset model timer?", function() A.CF.set("mtime", 0); return true end) end
      L.timerReset(st.tab - 1); L.toast(TABS[st.tab] .. " reset"); A.say("tmr_reset"); return true
    end
    if st.tab < 4 and L.hit(ts, 312, 98, 132, 30) then
      local msg = L.timerToggle(st.tab - 1); L.toast(msg)
      if msg == "Start" then A.say("tmr_start") elseif msg == "Stop" then A.say("tmr_stop") end
      return true
    end
    for k, r in ipairs(rowsFor(st.tab)) do
      if r[3] and L.hit(ts, 0, 132 + (k - 1) * 28, 446, 28) then return r[3]() end
    end
  end
  function P.key(st, ev)
    if ev == EVT_VIRTUAL_NEXT then st.tab = st.tab % 4 + 1 elseif ev == EVT_VIRTUAL_PREV then st.tab = (st.tab - 2) % 4 + 1 else return nil end
    return true
  end
  return P
end
