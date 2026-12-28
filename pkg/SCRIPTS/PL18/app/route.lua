-- Channel route (PL18 7.5): list "CH1 (AILE) : -100, 100", detail page with
-- travel track (orange end markers, live output) DW End / UP End and - / +
return function(L, U, M, A)
  local C, X, Y = L.C, L.X, L.Y
  local function lim() local i = model.getInfo(); return (i and i.extendedLimits) and 1500 or 1000 end
  local function detail(i)
    local P = {}
    local function bump(st, d)
      local o = model.getOutput(i)
      if st.f == "min" then M.outSet(i, { min = math.max(-lim(), math.min(0, o.min - d * 10)) })
      else M.outSet(i, { max = math.max(0, math.min(lim(), o.max + d * 10)) }) end
    end
    function P.draw(st, s)
      st.f = st.f or "max"
      U.header(s, "CH" .. (i + 1) .. " Channel route")
      L.text(8, 30, U.chName(i + 1), C.WHITE)
      local o = model.getOutput(i)
      local r = lim() / 10
      U.track(20, 70, 410, (getOutputValue(i) or 0) * 100 / 1024 * 100 / r, 100, { o.min / 10 * 100 / r, o.max / 10 * 100 / r }, false)
      L.dtext(X(20), Y(92), tostring(r), TINSIZE + C.GREY + VCENTER)
      L.dtext(X(225), Y(92), "0", TINSIZE + C.GREY + CENTER + VCENTER)
      L.dtext(X(430), Y(92), tostring(r), TINSIZE + C.GREY + RIGHT + VCENTER)
      local boxes = { { "DW End", -o.min / 10, "min", 60 }, { "UP End", o.max / 10, "max", 250 } }
      for _, b in ipairs(boxes) do
        local sel = st.f == b[3]
        L.rect(b[4], 108, 140, 50, sel and C.MINT or lcd.RGB(36, 50, 55))
        L.ctext(b[4], 110, 140, 22, b[1], sel and C.BLACK or C.WHITE)
        L.ctext(b[4], 132, 140, 24, string.format("%d%%", math.floor(b[2] + 0.5)), MIDSIZE + (sel and C.BLACK or C.WHITE))
      end
      U.minusPlus(false)
      U.pill(300, 214, 110, 34, "Reset")
    end
    function P.touch(st, ts)
      if L.hit(ts, 56, 104, 148, 58) then st.f = "min"; return true end
      if L.hit(ts, 246, 104, 148, 58) then st.f = "max"; return true end
      local d = U.mpHit(ts, false)
      if d then bump(st, d); return true end
      if L.hit(ts, 300, 210, 110, 42) then
        return U.confirm("Reset end points\nto 100%?", function() M.outSet(i, { min = -1000, max = 1000 }); return true end)
      end
    end
    function P.press(st, ts) local d = U.mpHit(ts, false); if d then U.holdStart(st, d) end end
    function P.release(st) U.holdStop(st) end
    function P.tick(st) U.holdTick(st, function(d) bump(st, d) end) end
    function P.key(st, ev)
      if ev == EVT_VIRTUAL_NEXT then bump(st, 1) elseif ev == EVT_VIRTUAL_PREV then bump(st, -1)
      elseif ev == EVT_VIRTUAL_ENTER then st.f = (st.f == "min") and "max" or "min" else return nil end
      return true
    end
    return P
  end
  local fields = {}
  for i = 0, 17 do
    fields[#fields + 1] = { t = "link", label = U.chName(i + 1), open = function() return detail(i) end,
      value = function() local o = model.getOutput(i); return math.floor(-o.min / 10) .. "%  /  " .. math.floor(o.max / 10) .. "%" end }
  end
  return U.form({ title = "Channel route", fields = fields, boxX = 260, boxW = 180 })
end
