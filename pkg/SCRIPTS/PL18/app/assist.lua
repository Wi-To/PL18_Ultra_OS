-- Mixer assistant: 12 ready templates.  Flying ones open the PL18 pages,
-- boat / special ones are built here (clone channel, crane / turret 2D).
return function(L, U, M, A)
  local C = L.C
  local CF = A.CF
  local CHL = { "--" }
  for c = 1, 16 do CHL[#CHL + 1] = "CH" .. c .. "  " .. U.chFn(c) end

  -- #8 clone channel: SLAVE (follows the master channel) or COPY (mix lines)
  local function cloneForm()
    local st = { m = 1, s = 5, mode = 1, out = true, rev = false }
    local function run()
      local m, s = st.m - 1, st.s - 1
      if m < 0 or s < 0 or m == s then L.toast("Pick two different channels"); return true end
      for i = M.mixCount(s) - 1, 0, -1 do model.deleteMix(s, i) end
      local sign = st.rev and -1 or 1
      if st.mode == 1 then
        M.mixAdd(s, { name = "CLN", source = M.chSrc(m), weight = 100 * sign, carryTrim = false })
      else
        for i = 0, M.mixCount(m) - 1 do
          local l = model.getMix(m, i); l.weight = (l.weight or 100) * sign; model.insertMix(s, M.mixCount(s), l)
        end
      end
      if st.out then
        local o = model.getOutput(m)
        M.outSet(s, { min = o.min, max = o.max, offset = o.offset, ppmCenter = o.ppmCenter, symetrical = o.symetrical, curve = o.curve })
      end
      A.say("saved"); L.toast("CH" .. st.s .. " cloned from CH" .. st.m)
      return "back"
    end
    return U.form({ title = "Clone channel", fields = {
      { t = "choice", label = "Master channel", list = CHL, get = function() return st.m + 1 end, set = function(v) st.m = v - 1 end },
      { t = "choice", label = "Clone channel", list = CHL, get = function() return st.s + 1 end, set = function(v) st.s = v - 1 end },
      { t = "choice", label = "Mode", list = { "Slave (follows master)", "Copy of the mixes" }, get = function() return st.mode end, set = function(v) st.mode = v end },
      { t = "bool", label = "Reverse", get = function() return st.rev end, set = function(b) st.rev = b end },
      { t = "bool", label = "Copy end points / subtrim / curve", get = function() return st.out end, set = function(b) st.out = b end },
      { t = "act", label = "Create the clone", btn = "Create", confirm = true, confirmText = "Replace all mixes\nof the clone channel?", run = run },
    }, hint = "Slave: later changes of the master apply to the clone too" })
  end

  -- #12 crane / turret: pan + tilt with range and slow
  local function craneApply()
    M.mixPurge({ CR_P = true, CR_T = true })
    if CF.get("cr_on", 0) ~= 1 then return end
    local sl = CF.get("cr_slow", 20)
    local pc, tc = CF.get("cr_pch", 0), CF.get("cr_tch", 0)
    local sw = CF.get("cr_sw", 0)
    if pc > 0 then M.mixAdd(pc - 1, { name = "CR_P", source = CF.get("cr_psrc", M.fnSrc("Ail")), weight = CF.get("cr_prng", 100), multiplex = 2, switch = sw, speedUp = sl, speedDown = sl }) end
    if tc > 0 then M.mixAdd(tc - 1, { name = "CR_T", source = CF.get("cr_tsrc", M.fnSrc("Ele")), weight = CF.get("cr_trng", 60), multiplex = 2, switch = sw, speedUp = sl, speedDown = sl }) end
  end
  local function craneForm()
    local function n(label, key, def, lo, hi, f) return { t = "num", label = label, min = lo, max = hi, default = def, fmt = f or function(v) return v .. "%" end,
      get = function() return CF.get(key, def) end, set = function(v) CF.set(key, v); craneApply() end } end
    return U.form({ title = "Crane / turret 2D", toggle = {
        get = function() return CF.get("cr_on", 0) == 1 end, set = function(b) CF.set("cr_on", b and 1 or 0); craneApply(); A.sfx(b and "on" or "off") end },
      fields = {
        { t = "choice", label = "Pan (rotation) channel", list = CHL, get = function() return CF.get("cr_pch", 0) + 1 end, set = function(v) CF.set("cr_pch", v - 1); craneApply() end },
        { t = "src", label = "Pan control", get = function() return CF.get("cr_psrc", M.fnSrc("Ail")) end, set = function(v) CF.set("cr_psrc", v); craneApply() end },
        n("Pan range", "cr_prng", 100, 20, 100),
        { t = "choice", label = "Tilt (elevation) channel", list = CHL, get = function() return CF.get("cr_tch", 0) + 1 end, set = function(v) CF.set("cr_tch", v - 1); craneApply() end },
        { t = "src", label = "Tilt control", get = function() return CF.get("cr_tsrc", M.fnSrc("Ele")) end, set = function(v) CF.set("cr_tsrc", v); craneApply() end },
        n("Tilt range", "cr_trng", 60, 20, 100),
        n("Slow up / down", "cr_slow", 20, 0, 60, function(v) return string.format("%.1f s", v / 10) end),
        { t = "sw", label = "Mode switch", get = function() return CF.get("cr_sw", 0) end, set = function(v) CF.set("cr_sw", v); craneApply() end },
      } })
  end

  -- #13 helicopter throttle / pitch curve presets
  local HP = {
    { "Normal", { -100, -50, 0, 50, 100 }, { -60, -30, 0, 50, 100 } },
    { "Idle up 1 (V)", { 80, 50, 40, 60, 80 }, { -100, -50, 0, 50, 100 } },
    { "Idle up 2 (100%)", { 100, 100, 100, 100, 100 }, { -100, -50, 0, 50, 100 } },
    { "Hold (throttle 0)", { -100, -100, -100, -100, -100 }, { -100, -50, 0, 50, 100 } },
  }
  local function curveOf(get, set, name)
    local idx = get()
    if not idx then idx = M.curveFree(); if not idx then return nil end; M.curveSetY(idx, M.linearY(5), name); set(idx) end
    return idx
  end
  local function heliForm()
    local f = {}
    for _, p in ipairs(HP) do
      f[#f + 1] = { t = "act", label = p[1], btn = "Apply", confirm = true, confirmText = "Apply preset\n" .. p[1] .. "?", run = function()
        local ch = M.chOf("THRO") or M.thrChannel()
        local m = model.getMix(ch, 0)
        local ti = m and curveOf(function() return (m.curveType == 3 and m.curveValue > 0) and m.curveValue - 1 or nil end,
          function(i) M.mixUpdate(ch, 0, { curveType = 3, curveValue = i + 1 }) end, "THR")
        if ti then M.curveSetY(ti, p[2], "THR") end
        local inp = M.inputFor("Pit")
        if inp then
          local e = model.getInput(inp, 0)
          local pi = curveOf(function() return (e.curveType == 3 and e.curveValue > 0) and e.curveValue - 1 or nil end,
            function(i) M.inUpdate(inp, 0, { curveType = 3, curveValue = i + 1 }) end, "PIT")
          if pi then M.curveSetY(pi, p[3], "PIT") end
        end
        A.say("saved"); return true end }
    end
    return U.form({ title = "Heli throttle / pitch", fields = f, hint = "Sets the throttle and pitch curves (fine tune in the curve pages)" })
  end
  local function st(names) return function() for _, n in ipairs(names) do if M.mixFindAny(n) then return "ON" end end; return "" end end
  local function cf(k) return function() return CF.get(k, 0) == 1 and "ON" or "" end end
  return U.form({ title = "Mixer assistant", fields = {
    { t = "head", label = "Flying" },
    { t = "link", label = "1  Butterfly (crow)", value = st({ "BFa", "BFf" }), open = function() return "butterfly" end },
    { t = "link", label = "2  Combi (aileron > rudder)", value = st({ "A>R+", "A>R" }), open = function() return "aileron" end },
    { t = "link", label = "3  V-tail", value = st({ "VTr" }), open = function() return "vtail" end },
    { t = "link", label = "4  Delta / flying wing", value = st({ "ELe" }), open = function() return "modeltype" end },
    { t = "link", label = "5  Snap-flap (elevator > flap)", value = st({ "E>F+", "E>F" }), open = function() return "elevator" end },
    { t = "link", label = "6  Twin motor", value = st({ "DE" }), open = function() return "dualengine" end },
    { t = "link", label = "7  Aileron differential", open = function() return "aileron" end },
    { t = "head", label = "Boats / special" },
    { t = "link", label = "8  Clone channel", open = cloneForm },
    { t = "link", label = "9  Zero-turn (2 motors)", value = cf("drv_zt"), open = function() return "drive" end },
    { t = "link", label = "10 Sail winch + 4 courses", value = cf("sail_on"), open = function() return "sail" end },
    { t = "link", label = "11 Bow thruster", value = cf("drv_bt"), open = function() return "drive" end },
    { t = "link", label = "12 Crane / turret 2D", value = cf("cr_on"), open = craneForm },
    { t = "head", label = "Helicopter" },
    { t = "link", label = "13 Throttle / pitch presets", open = heliForm },
  }, boxX = 360, boxW = 80 })
end
