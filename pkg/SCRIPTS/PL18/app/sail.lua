-- Sail winch (NSS): main sail + jib channels, modes Stick / 4 courses /
-- Hybrid, jib trim, squall release with smooth return.
-- Course and trim are written into the "SW_*" mix lines from the panel.
return function(L, U, M, A)
  local C = L.C
  local CF = A.CF
  local floor, max, min = math.floor, math.max, math.min
  local COURSES = { { "Close-hauled", -85 }, { "Beam reach", -25 }, { "Broad reach", 35 }, { "Running", 90 } }
  local CHL = { "--" }
  for c = 1, 16 do CHL[#CHL + 1] = "CH" .. c .. "  " .. U.chFn(c) end
  local function course(k) return CF.get("sail_c" .. k, COURSES[k][2]) end

  local function apply()
    M.mixPurge({ SW_ST = true, SW_CR = true, SW_JT = true, SW_SQ = true })
    if CF.get("sail_on", 0) ~= 1 then return end
    local main, jib = CF.get("sail_main", 0), CF.get("sail_jib", 0)
    if main <= 0 then return end
    local mode = CF.get("sail_mode", 2)               -- 1 stick, 2 courses, 3 hybrid
    local sel = CF.get("sail_sel", 2)
    local stick = CF.get("sail_src", M.fnSrc("Thr"))
    local sq, sqsw, sqslow = CF.get("sail_sq", 20), CF.get("sail_sqsw", 0), CF.get("sail_sqslow", 15)
    for _, ch in ipairs({ main, jib }) do
      if ch > 0 then
        local c0 = ch - 1
        if mode == 1 then
          M.mixAdd(c0, { name = "SW_ST", source = stick, weight = 100, multiplex = 2, speedUp = 5, speedDown = 5 })
        else
          M.mixAdd(c0, { name = "SW_CR", source = M.src("max"), weight = course(sel), multiplex = 2, carryTrim = false, speedUp = 15, speedDown = 15 })
          if mode == 3 then M.mixAdd(c0, { name = "SW_ST", source = stick, weight = CF.get("sail_hyb", 25), multiplex = 0 }) end
        end
        if ch == jib then
          M.mixAdd(c0, { name = "SW_JT", source = M.src("max"), weight = CF.get("sail_trim", 0), multiplex = 0, carryTrim = false })
        end
        if sqsw ~= 0 then
          M.mixAdd(c0, { name = "SW_SQ", source = M.src("max"), weight = sq, multiplex = 0, switch = sqsw, carryTrim = false, speedUp = 0, speedDown = sqslow })
        end
      end
    end
  end
  -- quick updates from the panel (no full rebuild)
  local function setLine(name, w)
    for _, ch in ipairs({ CF.get("sail_main", 0), CF.get("sail_jib", 0) }) do
      if ch > 0 then local j = M.mixFind(ch - 1, name); if j then M.mixUpdate(ch - 1, j, { weight = w }) end end
    end
  end
  local function pick(k) CF.set("sail_sel", k); setLine("SW_CR", course(k)) end
  local function trim(d)
    local v = max(-30, min(30, CF.get("sail_trim", 0) + d)); CF.set("sail_trim", v)
    local jib = CF.get("sail_jib", 0)
    if jib > 0 then local j = M.mixFind(jib - 1, "SW_JT"); if j then M.mixUpdate(jib - 1, j, { weight = v }) end end
  end

  local function setupForm()
    local function n(label, key, def, lo, hi, f) return { t = "num", label = label, min = lo, max = hi, default = def, fmt = f or function(v) return v .. "%" end,
      get = function() return CF.get(key, def) end, set = function(v) CF.set(key, v); apply() end } end
    local fields = {
      { t = "choice", label = "Main sail channel", list = CHL, get = function() return CF.get("sail_main", 0) + 1 end, set = function(v) CF.set("sail_main", v - 1); apply() end },
      { t = "choice", label = "Jib channel", list = CHL, get = function() return CF.get("sail_jib", 0) + 1 end, set = function(v) CF.set("sail_jib", v - 1); apply() end },
      { t = "choice", label = "Mode", list = { "Stick", "4 courses", "Hybrid" }, get = function() return CF.get("sail_mode", 2) end, set = function(v) CF.set("sail_mode", v); apply() end },
      { t = "src", label = "Winch stick", get = function() return CF.get("sail_src", M.fnSrc("Thr")) end, set = function(v) CF.set("sail_src", v); apply() end },
      n("Hybrid stick share", "sail_hyb", 25, 5, 60),
    }
    for k = 1, 4 do fields[#fields + 1] = n(COURSES[k][1], "sail_c" .. k, COURSES[k][2], -100, 100) end
    fields[#fields + 1] = { t = "sw", label = "Squall switch", get = function() return CF.get("sail_sqsw", 0) end, set = function(v) CF.set("sail_sqsw", v); apply() end }
    fields[#fields + 1] = n("Squall ease-out", "sail_sq", 20, 0, 40)
    fields[#fields + 1] = n("Return after squall", "sail_sqslow", 15, 0, 50, function(v) return string.format("%.1f s", v / 10) end)
    return U.form({ title = "Sail winch setup", fields = fields })
  end

  local P = {}
  local function onoff() return CF.get("sail_on", 0) == 1 end
  local function toggle(b) CF.set("sail_on", b and 1 or 0); apply(); A.sfx(b and "on" or "off") end
  function P.draw(st, s)
    U.header(s, "Sail winch", { toggle = { get = onoff, set = toggle } })
    local sel = CF.get("sail_sel", 2)
    for k = 1, 4 do
      local x = 6 + (k - 1) * 111
      local on = sel == k
      L.rrect(x, 30, 105, 86, 8, on and C.MINT or C.TILE)
      L.ctext(x, 40, 105, 22, COURSES[k][1], SMLSIZE + (on and C.BLACK or C.WHITE))
      L.ctext(x, 64, 105, 34, course(k) .. "%", MIDSIZE + (on and C.BLACK or C.WHITE))
    end
    local mode = CF.get("sail_mode", 2)
    if CF.get("sail_main", 0) <= 0 then L.text(8, 124, "Pick the sail channels in Setup", SMLSIZE + C.YELLOW)
    else L.text(8, 124, "Mode: " .. ({ "Stick", "4 courses", "Hybrid" })[mode] .. (onoff() and "" or "   (off)"), SMLSIZE + C.GREY) end
    L.text(8, 150, "Jib trim", C.WHITE)
    local tr = CF.get("sail_trim", 0)
    U.track(110, 148, 200, tr, 30, nil, false)
    L.text(320, 150, (tr > 0 and "+" or "") .. tr .. "%", C.WHITE)
    U.pill(370, 140, 34, 30, "-"); U.pill(410, 140, 34, 30, "+")
    local sqsw = CF.get("sail_sqsw", 0)
    local sqOn = sqsw ~= 0 and getSwitchValue(sqsw)
    L.rrect(6, 186, 300, 34, 6, sqOn and C.RED or C.PANEL2)
    L.ctext(6, 186, 300, 34, sqsw ~= 0 and ("Squall +" .. CF.get("sail_sq", 20) .. "% on " .. U.swName(sqsw)) or "Squall: set a switch in Setup", SMLSIZE + C.WHITE)
    U.button(334, 230, 110, 30, "Setup")
  end
  function P.touch(st, ts)
    for k = 1, 4 do
      if L.hit(ts, 6 + (k - 1) * 111, 30, 105, 86) then
        pick(k); A.sfx("yes")
        if not onoff() then L.toast("Turn the winch on (toggle on the right)") end
        return true
      end
    end
    if L.hit(ts, 370, 136, 34, 38) then trim(-2); return true end
    if L.hit(ts, 410, 136, 34, 38) then trim(2); return true end
    if L.hit(ts, 334, 226, 110, 38) then return setupForm() end
  end
  function P.key(st, ev)
    if ev == EVT_VIRTUAL_NEXT then pick(CF.get("sail_sel", 2) % 4 + 1); return true end
    if ev == EVT_VIRTUAL_PREV then pick((CF.get("sail_sel", 2) + 2) % 4 + 1); return true end
  end
  return P
end
