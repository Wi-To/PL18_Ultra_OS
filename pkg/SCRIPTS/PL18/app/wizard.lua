-- Model wizard: from an empty model to a ready one, step by step, with Polish
-- voice guidance.  Template -> name -> build (inputs, mixes, channels) ->
-- live direction check with per-channel reverse -> rates & expo preset ->
-- timer and RX battery alarm -> summary.
return function(L, U, M, A)
  local C = L.C
  local CF = A.CF
  local floor, max, min, abs = math.floor, math.max, math.min, math.abs
  local MT = A.load("modeltype", "api")

  -- templates: model type structure + sensible defaults
  local TPL = {
    { "Trainer", "tpl_trainer", "High wing trainer", { type = 1, wing = 1, tail = 1, thr = 1 }, rates = 1, timer = 6 },
    { "Aerobatic 3D", "tpl_aero", "2 ailerons, big throws", { type = 1, wing = 2, tail = 1, thr = 1 }, rates = 3, timer = 5 },
    { "Flying wing", "tpl_wing", "Elevons (tailless)", { type = 1, wing = 2, tail = 4, thr = 1 }, rates = 2, timer = 6 },
    { "V-tail plane", "tpl_vtail", "Ruddervator mix", { type = 1, wing = 2, tail = 3, thr = 1 }, rates = 2, timer = 6 },
    { "Thermal glider", "tpl_glider", "2 ailerons + 2 flaps", { type = 2, wing = 4, tail = 1, thr = 0 }, rates = 4, timer = 10 },
    { "Glider DLG/F3K", "tpl_dlg", "2 ailerons, no motor", { type = 2, wing = 2, tail = 1, thr = 0 }, rates = 2, timer = 10 },
    { "Helicopter", "tpl_heli", "CCPM 120, hold, idle up", { type = 3, swash = 2 }, rates = 2, timer = 5 },
    { "Boat NS / NSS", "tpl_boat", "Rudder + throttle", { type = 6, drive = 1 }, rates = 2, timer = 0 },
    { "Boat 2 motors", "tpl_boat2", "Differential thrust", { type = 6, drive = 2 }, rates = 2, timer = 0 },
    { "Car / crawler", "tpl_car", "Steering + throttle", { type = 5, move = 1 }, rates = 2, timer = 0 },
    { "Multicopter", "tpl_multi", "Flight controller", { type = 4 }, rates = 2, timer = 5 },
    { "Tracked robot", "tpl_robot", "Tank mixing", { type = 7, move = 2 }, rates = 2, timer = 0 },
  }
  local RATES = {
    { "Beginner", "Soft: 70 % / expo 35 %, low 50 %", 70, 35, 50 },
    { "Sport", "100 % / expo 25 %, low 70 %", 100, 25, 70 },
    { "3D / extreme", "100 % / expo 45 %, low 60 %", 100, 45, 60 },
    { "Precise", "100 % / expo 15 %, low 80 %", 100, 15, 80 },
  }
  local TIMERS = { 0, 3, 5, 6, 8, 10, 15 }
  local BATT = { { "None", nil }, { "4.8 V NiMH", 4.4 }, { "6 V NiMH", 5.6 }, { "2S LiPo", 7.0 }, { "2S LiFe", 6.2 },
                 { "HV BEC 7.4 V", 6.8 }, { "1S LiPo", 3.5 } }

  -- direction checks per model type: { stick function, voice, text, channel tags }
  local function checks(t, P)
    if t == 1 or t == 2 then
      local list = {}
      local tl, vt = P.tail == 4, P.tail == 3
      list[#list + 1] = { "Ail", "wiz_ail", "Aileron stick RIGHT: right aileron UP", { "AILE", "AIL2" } }
      if tl then list[#list + 1] = { "Ele", "wiz_ele", "Elevator stick BACK: both elevons UP", { "AILE", "AIL2" } }
      else list[#list + 1] = { "Ele", "wiz_ele", "Elevator stick BACK: elevator UP", vt and { "ELEV", "RUDD" } or { "ELEV", "ELE2" } } end
      if not tl then list[#list + 1] = { "Rud", "wiz_rud", "Rudder stick RIGHT: rudder RIGHT", vt and { "ELEV", "RUDD" } or { "RUDD" } } end
      if (P.thr or 1) >= 1 then list[#list + 1] = { "Thr", "wiz_thr", "Throttle UP: motor faster (props OFF!)", { "THRO", "THR2", "THR3", "THR4" } } end
      if P.wing >= 3 then list[#list + 1] = { nil, nil, "Flap switch / slider: flaps DOWN", { "FLAP", "FLP2" } } end
      return list
    elseif t == 3 then
      return { { "Thr", "wiz_pit", "Throttle stick UP: pitch +, throttle up", { "THRO", "PITC" } },
               { "Rud", "wiz_rud", "Rudder stick RIGHT: nose turns RIGHT", { "RUDD" } },
               { "Ail", nil, "Aileron RIGHT: swash tilts RIGHT (else Swashplate menu)", { "AILE", "ELEV", "PITC" } },
               { "Ele", nil, "Elevator BACK: swash tilts BACK (else Swashplate menu)", { "AILE", "ELEV", "PITC" } } }
    elseif t == 5 or t == 7 then
      if (P.move or 1) == 1 then
        return { { "Ail", "wiz_str", "Steering RIGHT: wheels turn RIGHT", { "STER" } },
                 { "Ele", "wiz_thr", "Throttle FORWARD: model drives forward", { "THRO" } } }
      end
      return { { "Ele", "wiz_thr", "Stick FORWARD: both tracks forward", { "TRKL", "TRKR" } },
               { "Ail", "wiz_str", "Stick RIGHT: model turns RIGHT", { "TRKL", "TRKR" } } }
    elseif t == 6 then
      if (P.drive or 1) == 2 then
        return { { "Thr", "wiz_thr", "Throttle UP: both motors forward", { "THRO", "THR2" } },
                 { "Ail", "wiz_str", "Steering RIGHT: left motor faster, boat turns RIGHT", { "THRO", "THR2" } } }
      end
      return { { "Ail", "wiz_rud", "Steering stick RIGHT: rudder RIGHT", { "RUDD", "RUD2" } },
               { "Thr", "wiz_thr", "Throttle UP: forward / faster", { "THRO", "THR2" } } }
    end
    return {}
  end
  local function tagChannels(tags)
    local out = {}
    for _, tg in ipairs(tags) do
      local ch = M.chOf(tg)
      if ch then out[#out + 1] = { tg, ch } end
    end
    return out
  end

  -- applying presets -------------------------------------------------------
  local function applyRates(r)
    local hi, ex, lo = r[3], r[4], r[5]
    local sw = M.sw("SB", 1)
    for _, fn in ipairs({ "Ail", "Ele", "Rud" }) do
      local inp = M.inputFor(fn)
      if inp then
        local base = model.getInput(inp, M.inCount(inp) - 1)
        while M.inCount(inp) > 0 do model.deleteInput(inp, 0) end
        local function line(w, swi, name)
          model.insertInput(inp, M.inCount(inp), { name = name, inputName = base.inputName or fn, source = base.source, weight = w, offset = 0,
            switch = swi, curveType = 1, curveValue = ex, side = 3, trimSource = base.trimSource or 0, flightModes = 0 })
        end
        if lo < hi and sw ~= 0 then line(lo, sw, "Low") end
        line(hi, 0, "High")
      end
    end
    if lo < hi and sw ~= 0 and CF.gget("vauto", "1") == "1" then A.voiceLink(sw, "rates_b") end
    CF.set("wiz_rates", r[1])
  end
  local function applyTimer(minutes)
    if minutes > 0 then
      model.setTimer(0, { start = minutes * 60, value = minutes * 60, minuteBeep = true, countdownBeep = 2 })
    else
      model.setTimer(0, { start = 0, value = 0 })
    end
  end
  local function applyBatt(b)
    local thr = b[2]
    local old = CF.get("rxlow_ls", -1)
    if old >= 0 then M.lsClear(old) end
    local osf = CF.get("rxlow_sf", -1)
    if osf >= 0 then M.cfClear(osf) end
    CF.set("rxlow_ls", -1); CF.set("rxlow_sf", -1)
    if not thr then return true end
    local l, f = M.lsFree(), M.cfFree()
    if not l or not f then L.toast("No free logical switch / SF"); return false end
    local src = M.src("RxBt")
    if src == 0 then src = M.src("A1") end
    model.setLogicalSwitch(l, { func = 4, v1 = src, v2 = floor(thr * 10 + 0.5), v3 = 0, ["and"] = 0, delay = 10, duration = 0 })
    local V = loadScript("/SCRIPTS/PL18/voices.lua")()
    model.setCustomFunction(f, { switch = M.lsSw(l), func = 11, name = V.rx_low[1], value = 0, mode = 0, param = 0, active = 1, repetition = 10 })
    CF.set("rxlow_ls", l); CF.set("rxlow_sf", f); CF.set("rxlow_snd", 19); CF.set("rxlow_rep", 10)
    if src == 0 then L.toast("Alarm set - discover sensors to link RxBt") end
    return true
  end

  -- wizard page -------------------------------------------------------------
  local STEPS = { "Template", "Name", "Build", "Directions", "Rates", "Timer & alarm", "Done" }
  local P = {}
  local function go(st, n)
    st.step, st.t0 = n, getTime()
    local v = ({ "wiz_tpl", nil, nil, "wiz_check", "wiz_rates", nil, "wiz_done" })[n]
    if v then A.say(v) end
    if n == 7 then A.sfx("done") end
    st.ci = 1
  end
  local function stepBar(st)
    for i = 1, #STEPS do
      local x = 8 + (i - 1) * 62
      local c = (i < st.step) and C.MINTD or ((i == st.step) and C.MINT or C.PANEL2)
      L.rrect(x, 26, 56, 6, 3, c)
    end
    L.text(8, 34, st.step .. "/" .. #STEPS .. "  " .. L.tr(STEPS[st.step]), SMLSIZE + C.GREY)
  end
  local function nav(st, back, nextLabel)
    if back then U.button(6, 242, 100, 28, "< Back") end
    if nextLabel then U.button(340, 242, 104, 28, nextLabel, "on") end
  end

  function P.draw(st, s)
    if not st.step then st.tpl = 1; st.rate = 2; st.timer = 0; st.batt = 1; go(st, 1); A.say("wiz_start") end
    U.header(s, "Model wizard")
    stepBar(st)
    local tp = TPL[st.tpl]
    if st.step == 1 then
      for k, t in ipairs(TPL) do
        local col, row = (k - 1) % 4, floor((k - 1) / 4)
        local x, y = 6 + col * 111, 54 + row * 61
        local on = k == st.tpl
        L.card(x, y, 105, 57, 7, on and C.MINTBG or C.CARD, on and C.MINT or C.EDGE)
        L.cimg(t[2], x + 52, y + 22)
        L.ctext(x, y + 41, 105, 15, t[1], SMLSIZE + (on and C.MINT or C.WHITE))
      end
      L.text(8, 240, tp[3], SMLSIZE + C.MINT)
      nav(st, false, "Next >")
    elseif st.step == 2 then
      local info = model.getInfo() or {}
      L.text(20, 60, "Model name", C.GREY)
      U.box(20, 84, 300, 40, info.name or "", false, true)
      L.text(20, 136, "Template: " .. tp[1] .. "  (" .. MT.TYPES[tp[4].type] .. ")", SMLSIZE + C.WHITE)
      L.text(20, 156, "Tap the name to change it", SMLSIZE + C.DGREY)
      nav(st, true, "Next >")
    elseif st.step == 3 then
      L.text(20, 58, "Ready to build: " .. tp[1], C.WHITE)
      L.text(20, 84, "Inputs, mixes, channel order and names", SMLSIZE + C.GREY)
      L.text(20, 102, "will be created for " .. MT.TYPES[tp[4].type] .. ".", SMLSIZE + C.GREY)
      L.text(20, 132, "The current model setup is replaced.", SMLSIZE + C.YELLOW)
      if st.built then L.text(20, 160, "Built: " .. st.built .. " channels", C.GREEN) end
      nav(st, true, st.built and "Next >" or "Build")
    elseif st.step == 4 then
      local list = checks(tp[4].type, MT.P)
      if #list == 0 then
        L.ctext(0, 90, 450, 24, "Directions are set in the flight controller.", C.WHITE)
        nav(st, true, "Next >")
        return
      end
      st.ci = min(st.ci or 1, #list)
      local c = list[st.ci]
      L.text(8, 50, string.format("%d/%d  %s", st.ci, #list, c[3]), SMLSIZE + C.WHITE)
      if c[1] then
        local v = getValue(M.fnSrc(c[1])) or 0
        L.text(8, 70, "Stick " .. c[1], SMLSIZE + C.GREY)
        U.track(90, 74, 340, v / 10.24, 100, nil, false)
      end
      local chs = tagChannels(c[4])
      st.chs = chs
      for k, e in ipairs(chs) do
        local y = 96 + (k - 1) * 34
        local o = model.getOutput(e[2]) or {}
        L.text(8, y + 6, string.format("CH%d %s", e[2] + 1, e[1]), C.WHITE)
        local out = getOutputValue(e[2]) or 0
        L.rect(140, y + 8, 180, 12, C.PANEL)
        local w = 90 * max(-1, min(1, out / 1024))
        if w >= 0 then L.rect(230, y + 8, w, 12, C.GREEN) else L.rect(230 + w, y + 8, -w, 12, C.GREEN) end
        L.line(230, y + 4, 230, y + 24, C.WHITE)
        U.button(330, y + 2, 114, 26, (o.revert == 1) and "Reversed" or "Normal", (o.revert == 1) and "on" or nil)
      end
      U.button(6, 242, 100, 28, "< Back")
      U.button(116, 242, 110, 28, "Correct", "on")
      U.button(340, 242, 104, 28, (st.ci < #list) and "Skip >" or "Next >")
    elseif st.step == 5 then
      for k, r in ipairs(RATES) do
        local y = 50 + (k - 1) * 46
        L.rrect(8, y, 436, 42, 6, (k == st.rate) and C.MINTD or C.TILE)
        L.text(20, y + 4, r[1], C.WHITE)
        L.text(20, y + 23, r[2], SMLSIZE + C.GREY)
        U.checkbox(424, y + 21, k == st.rate, true)
      end
      L.text(444, 34, "Low rate: switch SB down", SMLSIZE + C.GREY + RIGHT)
      nav(st, true, "Next >")
    elseif st.step == 6 then
      L.text(8, 52, "Flight timer (countdown)", C.WHITE)
      for k, m in ipairs(TIMERS) do
        U.box(8 + (k - 1) * 62, 76, 58, 32, (m == 0) and "Off" or (m .. " min"), m == st.timer)
      end
      L.text(8, 122, "RX battery alarm (Polish voice)", C.WHITE)
      for k, b in ipairs(BATT) do
        local col, row = (k - 1) % 4, floor((k - 1) / 4)
        U.box(8 + col * 110, 146 + row * 40, 104, 34, b[1], k == st.batt)
      end
      nav(st, true, "Next >")
    elseif st.step == 7 then
      local info = model.getInfo() or {}
      L.text(20, 54, info.name or "", DBLSIZE + C.WHITE)
      L.text(20, 96, tp[1] .. " - " .. MT.TYPES[tp[4].type], C.MINT)
      L.text(20, 122, "Channels: " .. (st.built or "-"), SMLSIZE + C.GREY)
      L.text(20, 140, "Rates: " .. RATES[st.rate][1], SMLSIZE + C.GREY)
      L.text(20, 158, "Timer: " .. ((st.timer > 0) and (st.timer .. " min") or "off") .. "   RX alarm: " .. BATT[st.batt][1], SMLSIZE + C.GREY)
      L.text(20, 184, "Next: subtrims, end points (Channel route), telemetry.", SMLSIZE + C.DGREY)
      U.button(6, 242, 100, 28, "Subtrim")
      U.button(116, 242, 110, 28, "Telemetry")
      U.button(340, 242, 104, 28, "Finish", "on")
    end
  end

  function P.touch(st, ts)
    local back = L.hit(ts, 6, 238, 100, 34)
    local nextb = L.hit(ts, 340, 238, 104, 34)
    local tp = TPL[st.tpl]
    if st.step == 1 then
      for k = 1, #TPL do
        local col, row = (k - 1) % 4, floor((k - 1) / 4)
        if L.hit(ts, 6 + col * 111, 54 + row * 61, 105, 57) then st.tpl = k; st.rate = TPL[k].rates or 2; st.timer = TPL[k].timer or 0; return true end
      end
      if nextb then go(st, 2); return true end
    elseif st.step == 2 then
      if L.hit(ts, 20, 84, 300, 40) then
        local info = model.getInfo() or {}
        return U.keyboard("Model name", info.name or "", 15, function(v) model.setInfo({ name = v }) end)
      end
      if back then go(st, 1); return true end
      if nextb then go(st, 3); return true end
    elseif st.step == 3 then
      if back then go(st, 2); return true end
      if nextb then
        if st.built then go(st, 4); return true end
        return U.confirm("Build " .. tp[1] .. "?\nThe model setup\nwill be replaced.", function()
          for k, v in pairs(tp[4]) do MT.P[k] = v end
          if MT.P.type ~= 3 then MT.P.swash = MT.P.swash or 2 end
          MT.apply()
          local n = 0
          for ch = 0, 17 do if M.mixCount(ch) > 0 then n = n + 1 end end
          st.built = n
          A.say("saved")
          go(st, 4)
          return true
        end)
      end
    elseif st.step == 4 then
      local list = checks(tp[4].type, MT.P)
      for k, e in ipairs(st.chs or {}) do
        if L.hit(ts, 330, 96 + (k - 1) * 34, 114, 30) then
          local o = model.getOutput(e[2]) or {}
          local rev = (o.revert == 1) and 0 or 1
          M.outSet(e[2], { revert = rev })
          if rev == 1 then A.say("wiz_rev") end
          return true
        end
      end
      local function nextCheck()
        if st.ci < #list then
          st.ci = st.ci + 1
          if list[st.ci][2] then A.say(list[st.ci][2]) end
        else go(st, 5) end
      end
      if L.hit(ts, 116, 238, 110, 34) and #list > 0 then A.say("wiz_ok"); nextCheck(); return true end
      if nextb then if #list == 0 then go(st, 5) else nextCheck() end; return true end
      if back then
        if (st.ci or 1) > 1 then st.ci = st.ci - 1 else go(st, 3) end
        return true
      end
    elseif st.step == 5 then
      for k = 1, #RATES do if L.hit(ts, 8, 50 + (k - 1) * 46, 436, 42) then st.rate = k; return true end end
      if back then go(st, 4); return true end
      if nextb then
        if tp[4].type ~= 4 then applyRates(RATES[st.rate]) end
        go(st, 6); return true
      end
    elseif st.step == 6 then
      for k = 1, #TIMERS do if L.hit(ts, 8 + (k - 1) * 62, 76, 58, 32) then st.timer = TIMERS[k]; return true end end
      for k = 1, #BATT do
        local col, row = (k - 1) % 4, floor((k - 1) / 4)
        if L.hit(ts, 8 + col * 110, 146 + row * 40, 104, 34) then st.batt = k; return true end
      end
      if back then go(st, 5); return true end
      if nextb then applyTimer(st.timer); applyBatt(BATT[st.batt]); go(st, 7); return true end
    elseif st.step == 7 then
      if back then return "subtrim" end
      if L.hit(ts, 116, 238, 110, 34) then return "telemetry" end
      if nextb then return "back" end
    end
  end
  function P.key(st, ev)
    if ev == EVT_VIRTUAL_ENTER then return P.touch(st, { x = floor(392 * L.sx), y = floor(256 * L.sy) }) end
  end
  return P
end
