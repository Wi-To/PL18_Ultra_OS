-- Digital trims (PL18 7.8): graphic of all trims + knobs, live values
return function(L, U, M, A)
  local C, X, Y = L.C, L.X, L.Y
  local function vbar(x, y, h, v, label)
    L.rect(x, y, 22, h, C.WHITE); L.frame(x, y, 22, h, C.GREY)
    local my = y + h / 2 - (h / 2 - 4) * math.max(-1, math.min(1, (v or 0) / 1024))
    L.rect(x + 3, my - 2, 16, 4, C.DGREY)
    for k = 1, 7 do L.line(x + 6, y + k * h / 8, x + 16, y + k * h / 8, C.GREY) end
    L.rect(x - 2, y - 16, 26, 14, C.BG); L.frame(x - 2, y - 16, 26, 14, C.WHITE)
    L.ctext(x - 2, y - 16, 26, 14, label, TINSIZE + C.WHITE)
    L.dtext(X(x + 11), Y(y + h + 8), tostring(v and math.floor(v * 125 / 1024 + 0.5) or "--"), SMLSIZE + C.WHITE + CENTER + VCENTER)
  end
  local function hbar(x, y, w, v, label)
    L.frame(x - 30, y - 4, w + 60, 26, C.WHITE)
    L.ctext(x - 30, y - 4, 28, 26, label, SMLSIZE + C.WHITE)
    L.rect(x, y, w, 18, C.WHITE)
    local mx = x + w / 2 + (w / 2 - 4) * math.max(-1, math.min(1, (v or 0) / 1024))
    L.rect(mx - 2, y + 2, 4, 14, C.DGREY)
    for k = 1, 9 do L.line(x + k * w / 10, y + 5, x + k * w / 10, y + 13, C.GREY) end
    L.dtext(X(x + w + 16), Y(y + 9), tostring(v and math.floor(v * 125 / 1024 + 0.5) or "--"), SMLSIZE + C.WHITE + CENTER + VCENTER)
  end
  local P = {}
  function P.draw(st, s)
    U.header(s, "Digital Trims")
    U.condLine(s, 24)
    vbar(100, 66, 80, L.val("trim-t6"), "TR6")
    vbar(160, 82, 80, L.val("trim-ele"), "TR3")
    vbar(240, 82, 80, L.val("trim-thr"), "TR2")
    vbar(300, 66, 80, L.val("trim-t5"), "TR5")
    vbar(30, 136, 80, L.val("s1"), "KL")
    vbar(390, 136, 80, L.val("s2"), "KR")
    hbar(100, 186, 70, L.val("trim-rud"), "TR4")
    hbar(270, 186, 70, L.val("trim-ail"), "TR1")
    L.text(6, 246, "Trim step / trims to subtrim: EdgeTX MDL > Setup > Trims", SMLSIZE + C.DGREY)
  end
  return P
end
