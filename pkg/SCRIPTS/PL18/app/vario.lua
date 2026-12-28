-- Vario: analog climb-rate dial (+-5 m/s), altitude with max, altitude graph
-- of the last 2 minutes, audio vario on / off (special function Vario)
return function(L, U, M, A)
  local C = L.C
  local T = A.T
  local sin, cos, rad, floor, max, min = math.sin, math.cos, math.rad, math.floor, math.max, math.min
  local CX, CY, R = 108, 142, 88
  local P = {}
  local function sfIdx()
    local i = A.CF.get("vario_sf", -1)
    return (i >= 0) and i or nil
  end
  local function varioOn()
    local i = sfIdx()
    return i ~= nil and (model.getCustomFunction(i).func or -1) == 16
  end
  local function setVario(b)
    if b and not varioOn() then
      local i = M.cfFree()
      if not i then L.toast("No free special function"); return end
      local src = T.src.vspd and M.src(T.src.vspd) or 0
      model.setCustomFunction(i, { switch = M.sw("ON") or 0, func = 16, param = src, value = 0, mode = 0, active = 1, repetition = 0 })
      A.CF.set("vario_sf", i)
      A.sfx("on")
    elseif not b and varioOn() then
      M.cfClear(sfIdx()); A.CF.set("vario_sf", -1); A.sfx("off")
    end
  end
  function P.draw(st, s)
    U.header(s, "Vario", { toggle = { get = varioOn, set = setVario } })
    local v = T.last.vspd or 0
    -- dial like a glider vario: zero at 9 o'clock, climb above, sink below
    local function pt(k, r) local th = rad(180 - k * 27); return CX + cos(th) * r, CY - sin(th) * r end
    L.circle(CX, CY, R + 6, C.TILE)
    L.circle(CX, CY, R - 18, C.BG)
    for k = -5, 5 do
      local x1, y1 = pt(k, R)
      local x2, y2 = pt(k, (k % 5 == 0) and R - 16 or R - 8)
      L.thick(x1, y1, x2, y2, (k % 5 == 0) and 3 or 1, k > 0 and C.GREEN or (k < 0 and C.RED or C.WHITE))
      if k ~= 0 then
        local tx, ty = pt(k, R - 30)
        L.dtext(L.X(tx), L.Y(ty - 7), tostring(math.abs(k)), SMLSIZE + C.GREY + CENTER)
      end
    end
    local vv = max(-5.5, min(5.5, v))
    local nx, ny = pt(vv, R - 4)
    L.thick(CX, CY, nx, ny, 4, v >= 0 and C.GREEN or C.RED)
    L.circle(CX, CY, 9, C.WHITE)
    L.ctext(CX - 6, CY + 10, 66, 22, string.format("%+.1f", v), MIDSIZE + (v >= 0 and C.GREEN or C.RED))
    L.ctext(CX - 6, CY + 30, 66, 12, "m/s", TINSIZE + C.GREY)
    -- altitude
    local alt = T.last.alt
    L.text(232, 28, "Altitude", SMLSIZE + C.GREY)
    L.text(444, 22, alt and (U.fmtv(alt, 0) .. " m") or "--", DBLSIZE + C.WHITE + RIGHT)
    local f = T.flight
    L.text(232, 64, "Max " .. ((f and f.alt) and (U.fmtv(f.alt, 0) .. " m") or "--"), SMLSIZE + C.MINT)
    L.text(340, 64, "Max climb " .. ((f and f.vmax) and string.format("%.1f", f.vmax) or "--"), SMLSIZE + C.MINT)
    U.graph(232, 84, 212, 130, T.series("alt"), { fill = true, prec = 0, n = T.N, empty = T.src.alt and "Waiting" or "No altitude sensor" })
    if T.src.vspd then L.text(232, 222, varioOn() and "Audio vario ON" or "Audio vario: toggle on the right", SMLSIZE + (varioOn() and C.GREEN or C.DGREY)) end
    if not T.src.vspd then L.ctext(232, 236, 212, 16, "No vario sensor (VSpd)", SMLSIZE + C.YELLOW) end
  end
  function P.touch(st, ts)
    if U.toggleHit(ts) then setVario(not varioOn()); return true end
  end
  return P
end
