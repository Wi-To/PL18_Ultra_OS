-- GPS radar: home point (pilot), model position with heading, flight trail,
-- auto-scaled range rings, distance / bearing / altitude / speed, last known
-- coordinates and a "Find model" mode with a big arrow and spoken distance.
return function(L, U, M, A)
  local C = L.C
  local T = A.T
  local floor, sin, cos, rad, abs = math.floor, math.sin, math.cos, math.rad, math.abs
  local CX, CY, R = 120, 134, 100
  local RANGES = { 25, 50, 100, 200, 500, 1000, 2000, 5000, 10000, 20000 }
  local DIRS = { "N", "NE", "E", "SE", "S", "SW", "W", "NW" }
  local function dirName(b) return DIRS[floor(((b or 0) + 22.5) / 45) % 8 + 1] end
  local function distTxt(d)
    if not d then return "--" end
    if d >= 10000 then return string.format("%.1f km", d / 1000) end
    if d >= 1000 then return string.format("%.2f km", d / 1000) end
    return floor(d + 0.5) .. " m"
  end
  local function arrow(cx, cy, len, b, col, wid)
    local a = rad(b)
    local dx, dy = sin(a), -cos(a)
    local tx, ty = cx + dx * len, cy + dy * len
    local bx, by = cx - dx * len * 0.55, cy - dy * len * 0.55
    local px, py = -dy * wid, dx * wid
    L.tri(tx, ty, bx + px, by + py, cx - dx * len * 0.25, cy - dy * len * 0.25, col)
    L.tri(tx, ty, bx - px, by - py, cx - dx * len * 0.25, cy - dy * len * 0.25, col)
  end

  local P = {}
  function P.draw(st, s)
    U.header(s, st.find and "Find model" or "GPS radar")
    local home, pos = T.home, T.pos
    -- radar background
    L.circle(CX, CY, R + 4, lcd.RGB(8, 30, 22))
    if not T.gps then
      L.ctext(CX - R, CY - 20, 2 * R, 20, "No GPS sensor", C.WHITE)
      L.ctext(CX - R, CY + 2, 2 * R, 18, "MDL > Telemetry > Discover", SMLSIZE + C.GREY)
    elseif not pos then
      L.ctext(CX - R, CY - 10, 2 * R, 20, "Waiting for GPS fix...", C.YELLOW)
    end
    local ref = home or pos
    local d, brg = nil, nil
    if home and pos then d, brg = T.distBrg(home, pos) end
    if st.find and home and pos then
      -- find mode: one big arrow from the pilot towards the model
      L.ring(CX, CY, R, C.EDGE)
      L.text(CX - 4, CY - R - 2, "N", SMLSIZE + C.MINT)
      arrow(CX, CY, R * 0.85, brg, C.MINT, 28)
      L.ctext(CX - 60, CY + R - 40, 120, 30, distTxt(d), DBLSIZE + C.WHITE)
      local now = getTime()
      if not st.spoke or now - st.spoke > 500 then
        st.spoke = now
        if A.CF.gget("voice", "1") == "1" then playNumber(floor(d + 0.5), 9) end
      end
    elseif ref then
      local far = 0
      for _, p in ipairs(T.trail) do
        local dd = T.distBrg(ref, p); if dd > far then far = dd end
      end
      if d and d > far then far = d end
      local range = RANGES[#RANGES]
      for _, rg in ipairs(RANGES) do if far * 1.15 <= rg then range = rg; break end end
      st.range = range
      L.ring(CX, CY, R, C.EDGE); L.ring(CX, CY, R / 2, C.PANEL2)
      L.line(CX - R, CY, CX + R, CY, C.PANEL); L.line(CX, CY - R, CX, CY + R, C.PANEL)
      L.text(CX + 3, CY - R + 1, "N", SMLSIZE + C.MINT)
      L.dtext(L.X(CX + R * 0.35 + 2), L.Y(CY - R * 0.35 - 12), distTxt(range / 2), TINSIZE + C.GREY)
      L.dtext(L.X(CX + R * 0.71 + 2), L.Y(CY - R * 0.71 - 12), distTxt(range), TINSIZE + C.GREY)
      local function scr(p)
        local e, n = T.en(ref, p)
        return CX + e / range * R, CY - n / range * R
      end
      local nt = #T.trail
      for k, p in ipairs(T.trail) do
        local x, y = scr(p)
        L.rect(x - 1, y - 1, 2, 2, (k > nt - 20) and C.MINT or C.DGREY)
      end
      if home then
        local hx, hy = scr(home)
        L.frame(hx - 5, hy - 5, 10, 10, C.YELLOW)
        L.ctext(hx - 5, hy - 5, 10, 10, "H", TINSIZE + C.YELLOW)
      end
      if pos then
        local x, y = scr(pos)
        if home then L.line(CX, CY, x, y, C.DGREY) end
        local hdg = (T.hdg and getValue(T.hdg)) or T.course or 0
        if type(hdg) ~= "number" then hdg = T.course or 0 end
        arrow(x, y, 11, hdg, C.WHITE, 7)
      end
    end
    -- info panel
    local ix = 240
    local function row(i, label, value, col)
      local y = 28 + (i - 1) * 27
      L.text(ix, y + 4, label, SMLSIZE + C.GREY)
      L.text(444, y, value, MIDSIZE + (col or C.WHITE) + RIGHT)
    end
    row(1, "Distance", distTxt(d))
    row(2, "Bearing", brg and (floor(brg + 0.5) .. "\194\176 " .. dirName(brg)) or "--")
    row(3, "Altitude", T.last.alt and (U.fmtv(T.last.alt, 0) .. " " .. T.unit("alt")) or "--")
    row(4, "Speed", T.last.spd and (U.fmtv(T.last.spd, 0) .. " " .. T.unit("spd")) or "--")
    local sats = T.sats and getValue(T.sats)
    local age = T.lastFix and floor((getTime() - T.lastFix) / 100) or nil
    row(5, "Sats / fix", (type(sats) == "number" and floor(sats) or "-") .. " / " .. (age and (age .. "s") or "--"),
      (age and age > 5) and C.YELLOW or C.WHITE)
    if pos then
      L.text(ix, 166, string.format("%.6f", pos.lat), SMLSIZE + C.MINT)
      L.text(ix + 104, 166, string.format("%.6f", pos.lon), SMLSIZE + C.MINT)
      L.text(ix, 182, (age and age > 5) and "Last known position" or "Model position", TINSIZE + C.GREY)
    end
    U.button(240, 204, 100, 34, "Set home")
    U.button(346, 204, 100, 34, st.find and "Radar" or "Find", st.find and "on" or nil)
  end
  function P.touch(st, ts)
    if L.hit(ts, 240, 200, 100, 42) then
      return U.confirm("Set home here?\nPilot position = model\nposition now", function()
        if T.setHome() then A.say("home_set"); L.toast("Home set") else L.toast("No GPS fix") end
      end)
    end
    if L.hit(ts, 346, 200, 100, 42) then
      st.find = not st.find
      if st.find then
        if not (T.home and T.pos) then st.find = false; L.toast("Needs home + GPS fix"); A.sfx("error")
        else A.say("find_on"); st.spoke = nil end
      end
      return true
    end
  end
  return P
end
