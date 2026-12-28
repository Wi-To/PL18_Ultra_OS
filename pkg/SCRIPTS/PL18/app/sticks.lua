-- Sticks / knobs / sliders monitor (PL18 stick calibration view)
return function(L, U, M, A)
  local C, X, Y = L.C, L.X, L.Y
  local LIST = { { "rud", "Left H" }, { "ele", "Left V" }, { "thr", "Right V" }, { "ail", "Right H" },
                 { "s1", "S1" }, { "s2", "S2" }, { "6pos", "6POS" }, { "ls", "LS" }, { "rs", "RS" } }
  local P = {}
  function P.draw(st, s)
    U.header(s, "Sticks")
    local y = 28
    for i = 1, #LIST do
      local v = L.val(LIST[i][1])
      if v then
        L.text(14, y + 2, LIST[i][2], C.WHITE)
        L.rrect(96, y + 6, 290, 12, 6, C.PANEL)
        local w = 143 * math.max(-1, math.min(1, v / 1024))
        if w > 0 then L.rect(241, y + 7, w, 10, C.GREEN) elseif w < 0 then L.rect(241 + w, y + 7, -w, 10, C.GREEN) end
        L.line(241, y + 4, 241, y + 20, C.WHITE)
        L.dtext(X(446), Y(y + 12), L.pct(v) .. "%", C.WHITE + RIGHT + VCENTER)
        y = y + 24
      end
    end
    L.text(14, 248, "Calibration: SYS > Hardware > Calibration", SMLSIZE + C.GREY)
  end
  return P
end
