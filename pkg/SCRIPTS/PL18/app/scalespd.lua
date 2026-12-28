-- Scale speed (GPS): real speed converted to the full-size speed of the
-- model (Froude sqrt(S) for ships, linear S for planes / cars), Vmax,
-- scale target with overspeed alarm.
return function(L, U, M, A)
  local C = L.C
  local CF = A.CF
  local O = A.OPS
  local floor = math.floor
  local function unitOut() return CF.get("ss_out", 2) == 2 and "kt" or "km/h" end
  local function conv(kmh) return CF.get("ss_out", 2) == 2 and kmh / 1.852 or kmh end
  local function setupForm()
    local SC = {}
    for i, s in ipairs(O.SCALES) do SC[i] = "1:" .. s end
    return U.form({ title = "Scale speed settings", fields = {
      { t = "choice", label = "Scale", list = SC, get = function() return CF.get("ss_scale", 7) end, set = function(v) CF.set("ss_scale", v) end },
      { t = "choice", label = "Law", list = { "Froude (ships) V x sqrt(S)", "Linear (planes / cars) V x S" }, get = function() return CF.get("ss_law", 1) end, set = function(v) CF.set("ss_law", v) end },
      { t = "choice", label = "GPS speed sensor unit", list = { "km/h", "knots" }, get = function() return CF.get("ss_in", 1) end, set = function(v) CF.set("ss_in", v) end },
      { t = "choice", label = "Display unit", list = { "km/h", "knots" }, get = function() return CF.get("ss_out", 2) end, set = function(v) CF.set("ss_out", v) end },
      { t = "num", label = "Scale target", min = 0, max = 200, default = 0, fmt = function(v) return v == 0 and "off" or (v .. " " .. unitOut()) end,
        get = function() return CF.get("ss_target", 0) end, set = function(v) CF.set("ss_target", v) end },
      { t = "bool", label = "Voice alarm over target", get = function() return CF.get("ss_alarm", 1) == 1 end, set = function(b) CF.set("ss_alarm", b and 1 or 0) end },
    }, hint = "Froude keeps the bow wave realistic for NS / NSS ships" })
  end
  local P = {}
  function P.draw(st, s)
    U.header(s, "Scale speed")
    local S = O.spd
    local sc = O.SCALES[CF.get("ss_scale", 7)]
    L.rrect(8, 30, 264, 150, 10, S.over and C.RED or C.TILE)
    L.ctext(8, 34, 264, 18, "SCALE 1:" .. sc .. "  " .. (CF.get("ss_law", 1) == 1 and "FROUDE" or "LINEAR"), SMLSIZE + C.WHITE)
    L.ctext(8, 60, 264, 60, S.disp and string.format("%.1f", S.disp) or "--", XXLSIZE + C.WHITE)
    L.ctext(8, 128, 264, 20, unitOut() .. " (full size)", SMLSIZE + C.WHITE)
    L.ctext(8, 152, 264, 20, S.kmh and string.format("real %.1f km/h", S.kmh) or "no GPS speed (GSpd)", SMLSIZE + C.GREY)
    local tgt = CF.get("ss_target", 0)
    L.text(286, 34, "Target", SMLSIZE + C.GREY)
    L.text(444, 30, tgt > 0 and (tgt .. " " .. unitOut()) or "off", C.WHITE + RIGHT)
    L.text(286, 64, "Vmax scale", SMLSIZE + C.GREY)
    L.text(444, 60, string.format("%.1f %s", conv(S.smax or 0), unitOut()), C.WHITE + RIGHT)
    L.text(286, 94, "Vmax real", SMLSIZE + C.GREY)
    L.text(444, 90, string.format("%.1f km/h", S.vmax or 0), C.WHITE + RIGHT)
    if tgt > 0 then
      local fr = math.min(1, (S.disp or 0) / (tgt * 1.3))
      L.rect(286, 130, 158, 14, C.PANEL)
      L.rect(286, 130, floor(158 * fr), 14, S.over and C.RED or C.GREEN)
      L.line(286 + floor(158 / 1.3), 124, 286 + floor(158 / 1.3), 148, C.WHITE)
      L.text(286, 150, S.over and "OVER TARGET" or "within target", SMLSIZE + (S.over and C.RED or C.GREEN))
    end
    U.button(6, 230, 110, 30, "Reset Vmax")
    U.button(122, 230, 110, 30, unitOut() == "kt" and "Show km/h" or "Show kt")
    U.button(334, 230, 110, 30, "Settings")
  end
  function P.touch(st, ts)
    if L.hit(ts, 6, 226, 110, 38) then O.spdReset(); A.sfx("yes"); return true end
    if L.hit(ts, 122, 226, 110, 38) then CF.set("ss_out", CF.get("ss_out", 2) == 2 and 1 or 2); return true end
    if L.hit(ts, 334, 226, 110, 38) then return setupForm() end
  end
  return P
end
