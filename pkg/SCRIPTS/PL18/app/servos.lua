-- Disp servos (PL18 manual 7.1): live channel outputs
return function(L, U, M, A)
  local C, X, Y = L.C, L.X, L.Y
  local floor, max, min = math.floor, math.max, math.min
  local function vbar(x, y, w, h, v)
    L.rrect(x, y, w, h, 3, C.CARD)
    local cy = y + h / 2
    L.line(x + 1, cy, x + w - 1, cy, C.EDGE)
    local len = (h / 2 - 2) * max(-1, min(1, v / 1024))
    if len > 0 then L.rrect(x + 2, cy - len, w - 4, len, 2, C.MINT)
    elseif len < 0 then L.rrect(x + 2, cy, w - 4, -len, 2, C.MINT) end
  end
  local TABS = { "All CH", "CH1~6", "CH7~12", "CH13~18" }
  local P = {}
  function P.draw(st, s)
    U.header(s, "Disp servos")
    st.tab = st.tab or 1
    st.us = A.CF.gget("us", "0") == "1"
    L.text(6, 26, string.format("Condition %d:  %s", s.fm + 1, s.fmName ~= "" and s.fmName or "Normal"), SMLSIZE + C.WHITE)
    U.button(370, 24, 76, 18, st.us and "us" or "%", "on")
    if st.tab == 1 then
      local cw = 444 / 18
      for i = 1, 18 do
        local v = getOutputValue(i - 1) or 0
        local x = 6 + (i - 1) * cw
        L.dtext(X(x + cw / 2), Y(44), st.us and tostring(1500 + math.floor(v * 512 / 1024)) or tostring(L.pct(v)), TINSIZE + C.WHITE + CENTER)
        vbar(x + cw / 2 - 6, 58, 12, 150, v)
        L.dtext(X(x + cw / 2), Y(212), tostring(i), SMLSIZE + C.WHITE + CENTER)
      end
    else
      local first = (st.tab - 2) * 6 + 1
      local cw = 444 / 6
      for k = 0, 5 do
        local i = first + k
        local v = getOutputValue(i - 1) or 0
        local x = 6 + k * cw
        local nm = string.gsub(U.chName(i), "^CH%d+ ?", "")
        L.rect(x + 2, 42, cw - 4, 16, C.PANEL2)
        L.ctext(x, 42, cw, 16, nm ~= "" and nm or ("AUX." .. i), SMLSIZE + C.WHITE)
        L.ctext(x, 58, cw, 16, tostring(1500 + floor(v * 500 / 1024)), SMLSIZE + C.WHITE)
        vbar(x + cw / 2 - 10, 76, 20, 112, v)
        L.ctext(x, 190, cw, 14, st.us and (tostring(1500 + math.floor(v * 512 / 1024)) .. "us") or (L.pct(v) .. "%"), SMLSIZE + C.WHITE)
        L.ctext(x, 205, cw, 14, "CH" .. i, SMLSIZE + C.GREY)
      end
    end
    -- tab bar + channel test icon (PL18 7.1.2)
    L.rect(0, 244, U.CW, 28, C.BAR)
    for i = 1, 4 do
      if i == st.tab then L.rect((i - 1) * 90, 244, 90, 28, C.MINT) end
      L.ctext((i - 1) * 90, 244, 90, 28, TABS[i], i == st.tab and (BOLD + C.BLACK) or C.WHITE)
    end
    local on = st.test ~= nil
    L.rect(362, 246, 86, 24, on and C.RED or C.PANEL2)
    -- servo-sweep icon: double arrow with a centre tick
    local ic = on and C.WHITE or C.MINT
    L.rect(372, 257, 20, 2, ic)
    L.tri(366, 258, 373, 253, 373, 263, ic)
    L.tri(398, 258, 391, 253, 391, 263, ic)
    L.rect(381, 252, 2, 12, ic)
    L.ctext(394, 246, 54, 24, on and "Stop" or "Test", SMLSIZE + (on and C.WHITE or C.MINT))
    if on then
      local blink = (getTime() // 50) % 2 == 0
      L.rect(170, 24, 170, 18, blink and C.RED or C.PANEL2)
      L.ctext(170, 24, 170, 18, "CHANNEL TEST " .. (st.test.phase == "cal" and "..." or "ACTIVE"), SMLSIZE + C.WHITE)
    end
  end

  local NCH = 16
  local PERIOD = 600          -- full sweep -100 > +100 > -100 in 6 s (PL18: "slowly")
  local function startTest(st)
    local ok, n = M.chtStart(NCH)
    if not ok then L.toast("Channel test unavailable: " .. tostring(n)); return end
    st.test = { t0 = getTime(), phase = "cal", scale = 1, n = n }
    M.chtSet(50)
    A.say("cht_on")
    L.toast("Channel test - " .. n .. " channels")
  end
  local function stopTest(st)
    if st.test then M.chtStop(); A.say("cht_off") end
    st.test = nil
  end
  P.close = stopTest

  function P.tick(st)
    local t = st.test
    if not t then return end
    if PL18_CHT_ALIVE == nil then st.test = nil; return end   -- removed elsewhere
    local now = getTime()
    PL18_CHT_ALIVE = now
    if t.phase == "cal" then
      -- GV used as a mix source: 100 = 100 % on current EdgeTX; older builds use raw
      -- -1024..1024.  Measure the real output once and scale accordingly.
      if now - t.t0 >= 40 then
        local best = 0
        for ch = 0, NCH - 1 do best = math.max(best, math.abs(getOutputValue(ch) or 0)) end
        t.scale = (best > 0 and best < 120) and 10.24 or 1
        t.phase, t.t0 = "run", now
      end
      return
    end
    local p = ((now - t.t0) % PERIOD) / PERIOD
    local v = (p < 0.25) and (p * 400) or (p < 0.75 and (200 - p * 400) or (p * 400 - 400))
    local g = math.floor(v * t.scale + 0.5)
    if g ~= t.last then M.chtSet(g); t.last = g end
  end

  function P.key(st, ev)
    if ev == EVT_VIRTUAL_NEXT then st.tab = st.tab % 4 + 1; return true end
    if ev == EVT_VIRTUAL_PREV then st.tab = (st.tab - 2) % 4 + 1; return true end
    if ev == EVT_VIRTUAL_ENTER then
      if st.test then stopTest(st); return true end
      return U.confirm("Start channel test?\nAll servos will move!\nProps off / engine stopped", function() startTest(st) end)
    end
  end
  function P.touch(st, ts)
    if L.hit(ts, 366, 20, 84, 26) then A.CF.gset("us", st.us and "0" or "1"); return true end
    for i = 1, 4 do if L.hit(ts, (i - 1) * 90, 240, 90, 32) then st.tab = i; return true end end
    if L.hit(ts, 360, 240, 90, 32) then
      if st.test then stopTest(st); return true end
      return U.confirm("Start channel test?\nAll servos will move!\nProps off / engine stopped", function() startTest(st) end)
    end
  end
  return P
end
