-- Drive PRO (boats / scale models)
--  * Forward limit: scale-speed limit on forward only, reverse keeps 100 %
--    (fixed = output endpoint of the throttle channel, knob = mixes)
--  * Cruise control: momentary switch engages a held throttle, pulling the
--    stick below -15 % releases it (sticky logical switch); throttle cut
--    (special function override) still wins
--  * 2 x ESC balance: 9-point output curves CV10 / CV11 with separate
--    forward / reverse bias and start dead-band per motor
--  * Bow thruster: active only while the throttle is near neutral
--  * Zero-turn: differential thrust left / right motor
return function(L, U, M, A)
  local C = L.C
  local CF = A.CF
  local floor, max, min, abs = math.floor, math.max, math.min, math.abs
  local function thrCh() return M.chOf("THRO") or M.thrChannel() end
  local function thrSrc() return M.fnSrc("Thr") end
  local function pct(v) return v .. "%" end
  local CHL = { "--" }
  for c = 1, 16 do CHL[#CHL + 1] = "CH" .. c .. "  " .. U.chFn(c) end

  -- ------------------------------------------------------------ forward limit
  local function limApply()
    local ch = thrCh()
    local on, v, knob = CF.get("drv_lim", 0) == 1, CF.get("drv_limv", 70), CF.get("drv_limk", 0)
    local mn = CF.get("drv_limmin", 30)
    for _, n in ipairs({ "DR_P", "DR_K", "DR_N" }) do local j = M.mixFind(ch, n); if j then model.deleteMix(ch, j) end end
    local o = model.getOutput(ch)
    local saved = CF.get("drv_limold", -1)
    if saved >= 0 and (not on or knob ~= 0) then M.outSet(ch, { max = saved }); CF.set("drv_limold", -1); saved = -1 end
    if not on then return end
    if knob == 0 then
      if saved < 0 then CF.set("drv_limold", o.max or 1000) end
      M.outSet(ch, { max = floor((CF.get("drv_limold", 1000)) * v / 100) })
    else
      -- knob: positive half x factor (min..100 %), negative half added after the multiply
      local s = thrSrc()
      local n = M.mixCount(ch)
      M.mixAdd(ch, { name = "DR_P", source = s, weight = 100, multiplex = 2, curveType = 2, curveValue = 1 }, n)
      M.mixAdd(ch, { name = "DR_K", source = knob, weight = floor((100 - mn) / 2), offset = floor((100 + mn) / 2), multiplex = 1, carryTrim = false }, n + 1)
      M.mixAdd(ch, { name = "DR_N", source = s, weight = 100, multiplex = 0, curveType = 2, curveValue = 2 }, n + 2)
    end
  end
  local KNOBS = { { 0, "Fixed value" }, { M.src("s1"), "Knob S1" }, { M.src("s2"), "Knob S2" }, { M.src("ls"), "Slider LS" }, { M.src("rs"), "Slider RS" } }
  local function knobIdx() local k = CF.get("drv_limk", 0); for i, e in ipairs(KNOBS) do if e[1] == k then return i end end; return 1 end
  local function limitForm()
    return U.form({ title = "Forward limit", toggle = {
        get = function() return CF.get("drv_lim", 0) == 1 end,
        set = function(b) CF.set("drv_lim", b and 1 or 0); limApply(); A.sfx(b and "on" or "off") end },
      fields = {
        { t = "info", label = "Throttle channel", value = function() return U.chName(thrCh() + 1) end },
        { t = "num", label = "Forward maximum", min = 30, max = 100, default = 70, fmt = pct,
          get = function() return CF.get("drv_limv", 70) end, set = function(v) CF.set("drv_limv", v); limApply() end },
        { t = "choice", label = "Adjust with", list = (function() local l = {}; for i, e in ipairs(KNOBS) do l[i] = e[2] end; return l end)(),
          get = knobIdx, set = function(v) CF.set("drv_limk", KNOBS[v][1]); limApply() end },
        { t = "num", label = "Knob minimum", min = 10, max = 90, default = 30, fmt = pct,
          get = function() return CF.get("drv_limmin", 30) end, set = function(v) CF.set("drv_limmin", v); limApply() end },
        { t = "info", label = "Reverse", value = function() return "always 100 %" end },
      }, hint = "Knob mode rebuilds the throttle as forward x knob + full reverse" })
  end

  -- ------------------------------------------------------------ cruise control
  local function cruApply()
    local ch = thrCh()
    local j = M.mixFind(ch, "DR_CRU"); if j then model.deleteMix(ch, j) end
    local oc = CF.get("drv_cls", -1); if oc >= 0 then A.voiceUnlink(M.lsSw(oc)) end
    for _, k in ipairs({ "drv_cls", "drv_rls" }) do local l = CF.get(k, -1); if l >= 0 then M.lsClear(l) end; CF.set(k, -1) end
    if CF.get("drv_cru", 0) ~= 1 then return end
    local r = M.lsFree(); if not r then L.toast("No free logical switch"); return end
    model.setLogicalSwitch(r, { func = 4, v1 = M.src("thr"), v2 = -15, v3 = 0, ["and"] = 0, delay = 0, duration = 0 })
    local c = M.lsFree(); if not c then M.lsClear(r); L.toast("No free logical switch"); return end
    model.setLogicalSwitch(c, { func = 17, v1 = CF.get("drv_crusw", M.sw("SH", 1)), v2 = M.lsSw(r), v3 = 0, ["and"] = 0, delay = 0, duration = 0 })
    CF.set("drv_rls", r); CF.set("drv_cls", c)
    M.mixAdd(ch, { name = "DR_CRU", source = M.src("max"), weight = CF.get("drv_cruv", 40), multiplex = 2, switch = M.lsSw(c), carryTrim = false,
      speedUp = 10, speedDown = 5 })
    if CF.gget("vauto", "1") == "1" then A.voiceLink(M.lsSw(c), "cruise") end
  end
  local function cruiseForm()
    return U.form({ title = "Cruise control", toggle = {
        get = function() return CF.get("drv_cru", 0) == 1 end,
        set = function(b) CF.set("drv_cru", b and 1 or 0); cruApply(); A.sfx(b and "on" or "off") end },
      fields = {
        { t = "num", label = "Cruise throttle", min = 10, max = 100, default = 40, fmt = pct,
          get = function() return CF.get("drv_cruv", 40) end, set = function(v) CF.set("drv_cruv", v); cruApply() end },
        { t = "act", label = "Set from the stick now", btn = "Capture", run = function()
            local v = floor((getValue(M.src("thr")) or 0) / 10.24 + 0.5)
            v = max(10, min(100, v)); CF.set("drv_cruv", v); cruApply(); L.toast("Cruise " .. v .. "%"); A.sfx("yes"); return true end },
        { t = "sw", label = "Engage switch", get = function() return CF.get("drv_crusw", M.sw("SH", 1)) end,
          set = function(v) CF.set("drv_crusw", v); cruApply() end },
        { t = "info", label = "Release", value = function() return "stick < -15 % / cut" end },
        { t = "info", label = "State", value = function() local c = CF.get("drv_cls", -1); return (c >= 0 and getLogicalSwitchValue(c)) and "ENGAGED" or "off" end },
      }, hint = "Momentary SH engages, pulling the throttle back releases" })
  end

  -- ------------------------------------------------------------ 2 x ESC balance
  local function escCurve(fwd, rev, db, right)
    -- bias: negative slows the left ESC, positive the right one
    local kf = 1 - abs(fwd) / 100
    local kr = 1 - abs(rev) / 100
    local slowF = (fwd < 0 and not right) or (fwd > 0 and right)
    local slowR = (rev < 0 and not right) or (rev > 0 and right)
    local X = { -100, -50, -10, -1, 0, 1, 10, 50, 100 }
    local Y = {}
    for i, x in ipairs(X) do
      local y
      if x > 0 then y = db + x * (100 - db) / 100; if slowF then y = y * kf end
      elseif x < 0 then y = -db + x * (100 - db) / 100; if slowR then y = y * kr end
      else y = 0 end
      local r = (y >= 0) and floor(y + 0.5) or -floor(-y + 0.5)
      Y[i] = max(-100, min(100, r))
    end
    return X, Y
  end
  local function escApply()
    local on = CF.get("drv_esc", 0) == 1
    local cl, cr = CF.get("drv_chl", (M.chOf("THRO") or 2) + 1), CF.get("drv_chr", (M.chOf("THR2") or 3) + 1)
    if not on then
      if cl > 0 then M.outSet(cl - 1, { curve = -1 }) end
      if cr > 0 then M.outSet(cr - 1, { curve = -1 }) end
      return
    end
    local f, r = CF.get("drv_bf", 0), CF.get("drv_br", 0)
    local xl, yl = escCurve(f, r, CF.get("drv_dl", 0), false)
    local xr, yr = escCurve(f, r, CF.get("drv_dr", 0), true)
    model.setCurve(9, { type = 1, smooth = false, x = xl, y = yl, name = "ESCL" })
    model.setCurve(10, { type = 1, smooth = false, x = xr, y = yr, name = "ESCR" })
    if cl > 0 then M.outSet(cl - 1, { curve = 9 }) end
    if cr > 0 then M.outSet(cr - 1, { curve = 10 }) end
  end
  local function escForm()
    local function n(label, key, lo, hi) return { t = "num", label = label, min = lo, max = hi, default = 0, fmt = function(v) return (v > 0 and "+" or "") .. v .. "%" end,
      get = function() return CF.get(key, 0) end, set = function(v) CF.set(key, v); escApply() end } end
    return U.form({ title = "2 x ESC balance", toggle = {
        get = function() return CF.get("drv_esc", 0) == 1 end,
        set = function(b) CF.set("drv_esc", b and 1 or 0); escApply(); A.sfx(b and "on" or "off") end },
      fields = {
        { t = "choice", label = "Left motor channel", list = CHL, get = function() return CF.get("drv_chl", (M.chOf("THRO") or 2) + 1) + 1 end,
          set = function(v) CF.set("drv_chl", v - 1); escApply() end },
        { t = "choice", label = "Right motor channel", list = CHL, get = function() return CF.get("drv_chr", (M.chOf("THR2") or 3) + 1) + 1 end,
          set = function(v) CF.set("drv_chr", v - 1); escApply() end },
        n("Balance forward", "drv_bf", -25, 25),
        n("Balance reverse", "drv_br", -35, 35),
        n("Dead-band left", "drv_dl", 0, 15),
        n("Dead-band right", "drv_dr", 0, 15),
      }, hint = "- slows the left motor, + the right one (curves CV10 / CV11)" })
  end

  -- ------------------------------------------------------------ bow thruster
  local function btApply()
    local ch = CF.get("drv_btch", 0)
    M.mixPurge({ BT = true })
    local l = CF.get("drv_btls", -1); if l >= 0 then M.lsClear(l); CF.set("drv_btls", -1) end
    if CF.get("drv_bt", 0) ~= 1 or ch <= 0 then return end
    local g = M.lsFree(); if not g then L.toast("No free logical switch"); return end
    model.setLogicalSwitch(g, { func = 6, v1 = M.src("thr"), v2 = CF.get("drv_btthr", 20), v3 = 0,
      ["and"] = CF.get("drv_btsw", 0), delay = 0, duration = 0 })
    CF.set("drv_btls", g)
    M.mixAdd(ch - 1, { name = "BT", source = CF.get("drv_btsrc", M.fnSrc("Rud")), weight = 100, multiplex = 2, switch = M.lsSw(g), carryTrim = false, speedUp = 3, speedDown = 3 })
  end
  local function btForm()
    return U.form({ title = "Bow thruster", toggle = {
        get = function() return CF.get("drv_bt", 0) == 1 end,
        set = function(b) CF.set("drv_bt", b and 1 or 0); btApply(); A.sfx(b and "on" or "off") end },
      fields = {
        { t = "choice", label = "Thruster channel", list = CHL, get = function() return CF.get("drv_btch", 0) + 1 end, set = function(v) CF.set("drv_btch", v - 1); btApply() end },
        { t = "src", label = "Control", get = function() return CF.get("drv_btsrc", M.fnSrc("Rud")) end, set = function(v) CF.set("drv_btsrc", v); btApply() end },
        { t = "num", label = "Only below throttle", min = 5, max = 100, default = 20, fmt = function(v) return "|THR| < " .. v .. "%" end,
          get = function() return CF.get("drv_btthr", 20) end, set = function(v) CF.set("drv_btthr", v); btApply() end },
        { t = "sw", label = "Master switch", get = function() return CF.get("drv_btsw", 0) end, set = function(v) CF.set("drv_btsw", v); btApply() end },
      }, hint = "0 % = stop (bidirectional ESC); cuts out when you drive faster" })
  end

  -- ------------------------------------------------------------ zero-turn
  local function ztApply()
    M.mixPurge({ ZTg = true, ZTs = true })
    if CF.get("drv_zt", 0) ~= 1 then return end
    local cl, cr = CF.get("drv_ztl", 0), CF.get("drv_ztr", 0)
    if cl <= 0 or cr <= 0 then L.toast("Pick left and right channels"); return end
    local wg, wt = CF.get("drv_ztg", 100), CF.get("drv_ztt", 60)
    local steer = M.fnSrc(CF.get("drv_ztax", 1) == 1 and "Rud" or "Ail")
    local rev = CF.get("drv_ztrv", 0) == 1 and -1 or 1
    for _, e in ipairs({ { cl - 1, 1 }, { cr - 1, -1 } }) do
      local ch, side = e[1], e[2]
      local k = (side == -1) and rev or 1
      M.mixAdd(ch, { name = "ZTg", source = thrSrc(), weight = wg * k, multiplex = 2 })
      M.mixAdd(ch, { name = "ZTs", source = steer, weight = wt * side * k, multiplex = 0 })
    end
  end
  local function ztForm()
    return U.form({ title = "Zero-turn (2 motors)", toggle = {
        get = function() return CF.get("drv_zt", 0) == 1 end,
        set = function(b) CF.set("drv_zt", b and 1 or 0); ztApply(); A.sfx(b and "on" or "off") end },
      fields = {
        { t = "choice", label = "Left motor channel", list = CHL, get = function() return CF.get("drv_ztl", 0) + 1 end, set = function(v) CF.set("drv_ztl", v - 1); ztApply() end },
        { t = "choice", label = "Right motor channel", list = CHL, get = function() return CF.get("drv_ztr", 0) + 1 end, set = function(v) CF.set("drv_ztr", v - 1); ztApply() end },
        { t = "choice", label = "Steering axis", list = { "Rudder", "Aileron" }, get = function() return CF.get("drv_ztax", 1) end, set = function(v) CF.set("drv_ztax", v); ztApply() end },
        { t = "num", label = "Throttle weight", min = 10, max = 100, default = 100, fmt = pct, get = function() return CF.get("drv_ztg", 100) end, set = function(v) CF.set("drv_ztg", v); ztApply() end },
        { t = "num", label = "Turn weight", min = 10, max = 100, default = 60, fmt = pct, get = function() return CF.get("drv_ztt", 60) end, set = function(v) CF.set("drv_ztt", v); ztApply() end },
        { t = "bool", label = "Reverse right motor", get = function() return CF.get("drv_ztrv", 0) == 1 end, set = function(b) CF.set("drv_ztrv", b and 1 or 0); ztApply() end },
      }, hint = "L = THR + STEER, R = THR - STEER: turns on the spot at neutral" })
  end

  -- ------------------------------------------------------------ hub
  local function onoff(k) return function() return CF.get(k, 0) == 1 and "ON" or "OFF" end end
  return U.form({ title = "Drive PRO", fields = {
    { t = "link", label = "Forward limit (scale speed)", value = function() return CF.get("drv_lim", 0) == 1 and (CF.get("drv_limk", 0) ~= 0 and "knob" or (CF.get("drv_limv", 70) .. "%")) or "OFF" end, open = limitForm },
    { t = "link", label = "Cruise control", value = onoff("drv_cru"), open = cruiseForm },
    { t = "link", label = "2 x ESC balance", value = onoff("drv_esc"), open = escForm },
    { t = "link", label = "Bow thruster", value = onoff("drv_bt"), open = btForm },
    { t = "link", label = "Zero-turn (2 motors)", value = onoff("drv_zt"), open = ztForm },
  }, boxX = 330, boxW = 110 })
end
