-- GPS (PL18 manual 7.12): position, speed, altitude, satellites
return function(L, U, M, A)
  local C, X, Y = L.C, L.X, L.Y
  local function v(names)
    for _, n in ipairs(names) do
      local x = getValue(n)
      if type(x) == "table" or (type(x) == "number" and x ~= 0) then return x, n end
    end
    return nil
  end
  local P = {}
  function P.draw(st, s)
    U.header(s, "GPS")
    local g = v({ "GPS" })
    local rows = {
      { "Latitude", (type(g) == "table" and g.lat) and string.format("%.6f", g.lat) or "--" },
      { "Longitude", (type(g) == "table" and g.lon) and string.format("%.6f", g.lon) or "--" },
      { "Speed", (function() local x = v({ "GSpd" }); return x and (L.num(x) .. " " .. ((A.T and A.T.src.spd) and A.T.unit("spd") or "km/h")) or "--" end)() },
      { "GPS altitude", (function() local x = v({ "GAlt", "Alt" }); return x and (L.num(x) .. " m") or "--" end)() },
      { "Heading", (function() local x = v({ "Hdg" }); return x and (L.num(x, 0) .. "\194\176") or "--" end)() },
      { "Satellites", (function() local x = v({ "Sats", "Tmp2" }); return x and L.num(x, 0) or "--" end)() },
    }
    for i = 1, #rows do
      local y = 30 + (i - 1) * 34
      L.rrect(6, y, 440, 30, 5, C.PANEL)
      L.vtext(16, y + 15, rows[i][1], C.GREY)
      L.dtext(X(436), Y(y + 15), rows[i][2], MIDSIZE + C.WHITE + RIGHT + VCENTER)
    end
    L.text(14, 240, "Needs a GPS sensor (EdgeTX: MDL > Telemetry > Discover)", SMLSIZE + C.DGREY)
  end
  return P
end
