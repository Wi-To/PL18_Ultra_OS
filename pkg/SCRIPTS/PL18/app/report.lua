-- Flight report: statistics of the last flight (opened automatically after
-- landing) and the history of the last 10 flights of this model
return function(L, U, M, A)
  local C = L.C
  local T = A.T
  local floor = math.floor
  local P = {}
  local function durTxt(d) if not d then return "--" end return string.format("%d:%02d", floor(d / 60), floor(d % 60)) end
  local function n(v, p, u) if v == nil then return "--" end return U.fmtv(v, p) .. (u and (" " .. u) or "") end
  local function list()
    local out = {}
    for _, e in ipairs(T.history()) do out[#out + 1] = T.parse(e) end
    return out
  end
  function P.draw(st, s)
    U.header(s, "Flight report")
    local fl = list()
    st.i = st.i or 1
    if st.i > #fl then st.i = math.max(1, #fl) end
    local f = fl[st.i]
    if not f then
      L.ctext(0, 70, 450, 30, "No flights recorded yet", C.WHITE)
      L.ctext(0, 100, 450, 20, "A flight is recorded while the telemetry link is up (min. 30 s)", SMLSIZE + C.GREY)
      L.ctext(0, 120, 450, 20, "and ends 15 s after the link is lost (receiver off).", SMLSIZE + C.GREY)
      return
    end
    L.text(8, 26, (st.i == 1 and "Last flight  " or ("Flight -" .. (st.i - 1) .. "  ")) .. (f.date or ""), SMLSIZE + C.GREY)
    L.text(8, 40, durTxt(f.dur), DBLSIZE + C.WHITE)
    L.text(150, 54, "flight time", SMLSIZE + C.GREY)
    local cells = {
      { "Max altitude", n(f.alt, 0, "m") }, { "Max speed", n(f.spd, 0, T.unit("spd")) },
      { "Max distance", n(f.dist, 0, "m") }, { "Min RX batt", n(f.rx, 1, "V") },
      { "Min link", n(f.rq, 0, "%") }, { "Max current", n(f.cur, 1, "A") },
      { "Used", n(f.cap, 0, "mAh") }, { "Max climb", n(f.vmax, 1, "m/s") },
    }
    for k, c in ipairs(cells) do
      local col, row = (k - 1) % 4, floor((k - 1) / 4)
      local x, y = 6 + col * 111, 92 + row * 66
      L.rrect(x, y, 105, 60, 6, C.TILE)
      L.text(x + 6, y + 4, c[1], TINSIZE + C.GREY)
      L.ctext(x, y + 20, 105, 34, c[2], MIDSIZE + C.WHITE)
    end
    L.ctext(0, 228, 450, 16, st.i .. " / " .. #fl .. "   (total flights: " .. (A.CF.get("fl_count", 0) or 0) .. ")", SMLSIZE + C.GREY)
    U.button(6, 244, 70, 26, "<<"); U.button(82, 244, 70, 26, ">>")
    U.button(300, 244, 70, 26, "Speak", "on")
    U.button(376, 244, 70, 26, "Clear")
  end
  function P.touch(st, ts)
    local fl = list()
    if L.hit(ts, 6, 240, 70, 32) then st.i = math.max(1, (st.i or 1) - 1); return true end
    if L.hit(ts, 82, 240, 70, 32) then st.i = math.min(#fl, (st.i or 1) + 1); return true end
    if L.hit(ts, 300, 240, 70, 32) then T.speak(fl[st.i or 1], A); return true end
    if L.hit(ts, 376, 240, 70, 32) then
      return U.confirm("Clear flight history?", function() A.CF.set("fl_hist", ""); A.say("deleted") end)
    end
  end
  function P.key(st, ev)
    if ev == EVT_VIRTUAL_NEXT then st.i = (st.i or 1) + 1; return true end
    if ev == EVT_VIRTUAL_PREV then st.i = math.max(1, (st.i or 1) - 1); return true end
  end
  return P
end
