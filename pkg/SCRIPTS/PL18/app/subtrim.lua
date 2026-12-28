-- Subtrim (PL18 7.6): list + detail page with scale, live output, - / +
return function(L, U, M, A)
  local C, X, Y = L.C, L.X, L.Y
  local function detail(i)
    local P = {}
    local function bump(d) local o = model.getOutput(i); M.outSet(i, { offset = math.max(-1000, math.min(1000, o.offset + d * 5)) }) end
    function P.draw(st, s)
      U.header(s, "CH" .. (i + 1) .. " Subtrim")
      local o = model.getOutput(i)
      L.text(8, 32, "Value", C.WHITE)
      U.box(300, 28, 110, 28, string.format("%.1f%%", o.offset / 10), true)
      U.track(20, 76, 410, o.offset / 10, 100, { o.offset / 10 }, true)
      L.ctext(0, 112, 450, 24, U.chName(i + 1), C.WHITE)
      U.track(20, 144, 410, (getOutputValue(i) or 0) * 100 / 1024, 100, nil, true)
      U.minusPlus(false)
      U.pill(300, 214, 110, 34, "Zero")
    end
    function P.touch(st, ts)
      local d = U.mpHit(ts, false)
      if d then bump(d); return true end
      if L.hit(ts, 300, 210, 110, 42) then M.outSet(i, { offset = 0 }); return true end
    end
    function P.press(st, ts) local d = U.mpHit(ts, false); if d then U.holdStart(st, d) end end
    function P.release(st) U.holdStop(st) end
    function P.tick(st) U.holdTick(st, bump) end
    function P.key(st, ev)
      if ev == EVT_VIRTUAL_NEXT then bump(1) elseif ev == EVT_VIRTUAL_PREV then bump(-1) else return nil end
      return true
    end
    return P
  end
  local fields = {}
  for i = 0, 17 do
    fields[#fields + 1] = { t = "link", label = U.chName(i + 1), open = function() return detail(i) end,
      value = function() return string.format("%.1f%%", model.getOutput(i).offset / 10) end }
  end
  return U.form({ title = "Subtrim", fields = fields, boxX = 290, boxW = 150 })
end
