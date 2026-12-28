-- About / Help center
return function(L, U, M, A)
  local C = L.C
  local P = {}
  function P.draw(st, s)
    U.header(s, "About")
    local ver, radio, maj, mi, rev, osname = getVersion()
    L.text(20, 30, "PL18 Ultra OS", DBLSIZE + C.MINT)
    local rows = {
      { "Package", "v" .. L.VERSION },
      { "Firmware", (osname or "EdgeTX") .. " " .. (ver or "?") },
      { "Radio", radio or "?" },
      { "Screen", LCD_W .. " x " .. LCD_H },
      { "Lua memory", getAvailableMemory and (math.floor(getAvailableMemory() / 1024) .. " kB free") or "--" },
    }
    for i = 1, #rows do
      local y = 78 + (i - 1) * 26
      L.text(20, y, rows[i][1], C.GREY)
      L.text(170, y, rows[i][2], C.WHITE)
    end
    L.text(20, 214, "Left strip / PAGE keys: Favourites, Flight, Model, Basic, System.", SMLSIZE + C.GREY)
    L.text(20, 230, "Rotary selects, ENTER opens, RTN or < goes back.", SMLSIZE + C.GREY)
    L.text(20, 250, "New model: Basic > Model wizard.  Unofficial, not affiliated with FlySky.", SMLSIZE + C.DGREY)
  end
  return P
end
