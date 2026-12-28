---------------------------------------------------------------------------
-- PL18 Ultra UI  -  menu system and page runner
-- Menus follow the PL18 Ultra manual: Basic (ch. 7), Model (ch. 8),
-- System (ch. 14). Every function page is a module in /SCRIPTS/PL18/app/
-- loaded on demand (keeps Lua memory low on the radio).
---------------------------------------------------------------------------
return function(L)
  local A = {}
  local C = L.C
  local X, Y = L.X, L.Y
  local floor, max, min = math.floor, math.max, math.min

  local U = loadScript("/SCRIPTS/PL18/ui.lua")()(L)
  local M = loadScript("/SCRIPTS/PL18/mdl.lua")()
  A.U, A.M = U, M

  if not PL18CFG then PL18CFG = loadScript("/SCRIPTS/PL18/cfg.lua")() end
  local CF = PL18CFG
  A.CF = CF
  A.U = U
  if not PL18TEL then PL18TEL = loadScript("/SCRIPTS/PL18/tel.lua")() end
  A.T = PL18TEL
  if not PL18MDL then PL18MDL = M end
  if not PL18MSW then PL18MSW = loadScript("/SCRIPTS/PL18/mswcore.lua")() end
  A.MSW = PL18MSW
  if not PL18OPS then PL18OPS = loadScript("/SCRIPTS/PL18/ops.lua")() end
  A.OPS = PL18OPS

  -- ---------------------------------------------------------- catalogue
  -- every function: { module, icon, label }
  local IT = {
    servos = { "servos", "app_servos", "Disp servos" }, modeltype = { "modeltype", "app_modeltype", "Model setup" },
    models = { "models", "app_model", "Models" }, reverse = { "reverse", "app_reverse", "Reverse" },
    route = { "route", "app_route", "Channel route" }, subtrim = { "subtrim", "app_subtrim", "Subtrim" },
    funcassign = { "funcassign", "app_assign", "Func assign" }, trims = { "trims", "app_trims", "Digital trims" },
    rf = { "rf", "app_rf", "RF setting" }, sensor = { "sensor", "app_sensor", "Sensors" },
    gps = { "gps", "app_gps", "GPS" }, height = { "height", "app_height", "Prompt height" },
    datalog = { "datalog", "app_datalog", "Data record" }, timer = { "timer", "app_timer", "Timers" },
    fuel = { "fuel", "app_fuel", "Fuel alarm" }, alarm = { "alarm", "app_alarm", "Model alarm" },
    trainer = { "trainer", "app_trainer", "Trainer" },
    condition = { "condition", "app_condition", "Condition" }, afr = { "afr", "app_afr", "Func. Rate" },
    dr = { "dr", "app_dr", "DR setup" }, choffset = { "choffset", "app_choffset", "Ch. offset" },
    mixes = { "mixes", "app_mixes", "Pro. Mixes" }, speed = { "speed", "app_speed", "Servo speed" },
    thrcurve = { "thrcurve", "app_thrcurve", "Throttle curve" }, thrcut = { "thrcut", "app_thrcut", "Throttle cut" },
    idleup = { "idleup", "app_idleup", "Idle up" }, needle = { "needle", "app_needle", "Thro needle" },
    aileron = { "aileron", "app_aileron", "Aileron" }, flap = { "flap", "app_flap", "Flap" },
    airbrake = { "airbrake", "app_airbrake", "Airbrake" }, spoiler = { "spoiler", "app_spoiler", "Spoiler" },
    elevator = { "elevator", "app_elevator", "Elevator" }, rudder = { "rudder", "app_rudder", "Rudder" },
    butterfly = { "butterfly", "app_butterfly", "Butterfly" }, vtail = { "vtail", "app_vtail", "V Tail" },
    ls = { "ls", "app_ls", "Logic switches" }, attitude = { "attitude", "app_attitude", "Attitude" },
    telectl = { "telectl", "app_telectl", "Telemetry ctrl" }, curves = { "curves", "app_curves", "Curves" },
    pitchcurve = { "pitchcurve", "app_pitchcurve", "Pitch curve" }, thrhold = { "thrhold", "app_thrcut", "Throttle hold" },
    swash = { "swash", "app_swash", "Swashplate" }, thromix = { "thromix", "app_thromix", "Thro mixed" },
    swashring = { "swashring", "app_swashring", "Swash ring" }, hover = { "hover", "app_hover", "Hover adjust" },
    gyro = { "gyro", "app_gyro", "Gyroscope" }, governor = { "governor", "app_governor", "Governor" },
    abs = { "abs", "app_abs", "ABS" }, track = { "track", "app_track", "Track mixing" },
    englock = { "englock", "app_englock", "Engine lock" }, dualengine = { "dualengine", "app_dualengine", "Dual engine" },
    ruddlink = { "ruddlink", "app_ruddlink", "Rudd linkage" },
    general = { "general", "app_general", "General" }, sound = { "sound", "app_sound", "Sound" },
    display = { "display", "app_display", "Display" }, custommenu = { "custommenu", "app_custom", "Custom menu" },
    switch = { "switch", "app_switch", "Switches" }, sticks = { "sticks", "app_sticks", "Sticks" },
    rangetest = { "rangetest", "app_tools", "Tools" }, about = { "about", "app_about", "Help / About" },
    telemetry = { "telemetry", "app_telemetry", "Telemetry" }, radar = { "radar", "app_radar", "GPS radar" },
    vario = { "vario", "app_vario", "Vario" }, logview = { "logview", "app_logview", "Flight log" },
    report = { "report", "app_report", "Flight report" }, wizard = { "wizard", "app_wizard", "Model wizard" },
    voice = { "voice", "app_sound", "Voice alerts" },
    msw = { "msw", "app_msw", "MultiSwitch" }, drive = { "drive", "app_drive", "Drive PRO" },
    sail = { "sail", "app_sail", "Sail winch" }, assist = { "assist", "app_assist", "Mixer assist" },
    pack = { "pack", "app_pack", "Battery pack" }, scalespd = { "scalespd", "app_scalespd", "Scale speed" },
    race = { "race", "app_race", "Race timer" }, check = { "check", "app_check", "Checklist" },
    audit = { "audit", "app_audit", "Auditor" }, pin = { "pin", "app_pin", "PIN lock" }, safety = { "safety", "app_safety", "SAFETY check" },
    map = { "map", "app_map", "Assign map" }, gv = { "gv", "app_gv", "GV / DIGI" }, sf = { "sf", "app_sf", "Special func" },
    seq = { "seq", "app_seq", "Sequencer" }, mpos = { "mpos", "app_mpos", "MultiPos" }, servoset = { "servoset", "app_digi", "Servo setup" },
    backup = { "backup", "app_backup", "Backup" }, failsafe = { "failsafe", "app_safety", "Failsafe" }, lang = { "lang", "app_lang", "Language" },
  }
  A.IT = IT
  local function items(keys) local r = {}; for _, k in ipairs(keys) do r[#r + 1] = IT[k] end; return r end

  -- Model menu per model type (PL18 manual chapters 8 - 13)
  local MODEL_MENU = {
    [1] = { "servos", "condition", "afr", "dr", "choffset", "mixes", "speed", "thrcurve", "thrcut", "idleup",
            "needle", "aileron", "flap", "airbrake", "spoiler", "elevator", "rudder", "vtail", "ls", "attitude",
            "telectl", "curves" },
    [2] = { "servos", "condition", "afr", "dr", "choffset", "mixes", "speed", "thrcurve", "thrcut", "aileron",
            "flap", "airbrake", "spoiler", "elevator", "rudder", "butterfly", "vtail", "ls", "attitude", "telectl", "curves" },
    [3] = { "servos", "condition", "afr", "dr", "choffset", "mixes", "speed", "thrcurve", "pitchcurve", "thrhold",
            "idleup", "needle", "swash", "thromix", "swashring", "hover", "gyro", "governor", "ls", "telectl", "curves" },
    [4] = { "servos", "condition", "afr", "dr", "choffset", "mixes", "speed", "thrcurve", "thrhold", "attitude", "ls", "curves" },
    [5] = { "servos", "condition", "afr", "dr", "choffset", "mixes", "speed", "thrcurve", "abs", "track", "ls",
            "telectl", "englock", "curves" },
    [6] = { "servos", "condition", "afr", "dr", "choffset", "mixes", "speed", "thrcurve", "ls", "dualengine",
            "ruddlink", "telectl", "thrhold", "needle", "idleup", "englock", "curves" },
    [7] = { "servos", "condition", "afr", "dr", "choffset", "mixes", "speed", "telectl", "track", "ls", "thrcurve",
            "englock", "curves" },
  }
  local PRO = { "msw", "drive", "sail", "race", "scalespd", "pack", "check", "assist", "audit", "map" }
  local FLIGHT = { "telemetry", "radar", "vario", "logview", "report", "voice", "sensor", "alarm", "timer", "height", "datalog" }
  local BASIC = { "wizard", "servos", "modeltype", "models", "reverse", "route", "subtrim", "funcassign", "trims", "rf",
                  "sensor", "gps", "height", "datalog", "timer", "fuel", "alarm", "trainer", "servoset", "failsafe",
                  "gv", "sf", "seq", "mpos", "map" }
  local SYSTEM = { "general", "lang", "sound", "voice", "display", "audit", "safety", "pin", "backup", "custommenu", "switch", "sticks", "rangetest", "about" }
  local DEFAULT_FAV = "wizard,telemetry,radar,report,servos,mixes,dr,condition,timer,modeltype"

  function A.favourites()
    local r = {}
    for k in string.gmatch(CF.gget("fav", DEFAULT_FAV), "[^,]+") do if IT[k] then r[#r + 1] = k end end
    return r
  end
  function A.setFavourites(list) CF.gset("fav", table.concat(list, ",")) end
  function A.allItems()
    local seen, r = {}, {}
    local function add(keys) for _, k in ipairs(keys) do if not seen[k] then seen[k] = true; r[#r + 1] = IT[k] end end end
    add(BASIC); add(MODEL_MENU[CF.get("type", 1)] or MODEL_MENU[1]); add(SYSTEM)
    return r
  end

  local TYPE_NAMES = { "Airplane", "Glider", "Helicopter", "Multicopter", "Car", "Boat", "Robot" }
  function A.category(cat)
    if cat == "custom" then return { title = "Custom", items = items(A.favourites()) } end
    if cat == "basic" then return { title = "Basic", items = items(BASIC) } end
    if cat == "flight" then return { title = "Flight", items = items(FLIGHT) } end
    if cat == "pro" then return { title = "Pro", items = items(PRO) } end
    if cat == "system" then return { title = "System", items = items(SYSTEM) } end
    local t = CF.get("type", 1)
    return { title = TYPE_NAMES[t] or "Model", items = items(MODEL_MENU[t] or MODEL_MENU[1]) }
  end
  A.MENUS = { custom = true, model = true, basic = true, system = true, flight = true, pro = true }
  local ORDER = { "custom", "flight", "pro", "model", "basic", "system" }

  -- ------------------------------------------------------------ loader
  function A.load(name, ...)
    local chunk = loadScript("/SCRIPTS/PL18/app/" .. name .. ".lua")
    if not chunk then
      L.toast("Missing module: " .. name)
      return nil
    end
    return chunk()(L, U, M, A, ...)
  end

  -- ---------------------------------------------------------- menu page
  local STRIP = 44
  local function tilePos(k)
    local col, row = (k - 1) % 5, floor((k - 1) / 5) % 2
    return STRIP + 41 + col * 81, 62 + row * 94
  end

  local STRIP_ICONS = { { "home", "st_home" }, { "custom", "st_custom" }, { "flight", "st_flight" }, { "pro", "st_pro" }, { "model", "st_model" },
                        { "basic", "st_basic" }, { "system", "st_system" } }
  local SH = 250 / #STRIP_ICONS
  local function stripIcons(cat, st)
    L.rect(0, 22, STRIP, 250, C.BAR)
    -- the selection marker glides to the new category
    local target
    for i = 1, #STRIP_ICONS do if STRIP_ICONS[i][1] == cat then target = 22 + (i - 1) * SH end end
    if target then
      st.mk = st.mk or target
      if L.animOn() then st.mk = st.mk + (target - st.mk) * 0.45; if math.abs(st.mk - target) < 0.5 then st.mk = target end
      else st.mk = target end
      L.rect(0, st.mk + 3, 4, SH - 6, C.MINT)
    end
    for i = 1, #STRIP_ICONS do
      local cy = 22 + SH / 2 + (i - 1) * SH
      L.cimg(STRIP_ICONS[i][2], STRIP / 2, cy)
      if i < #STRIP_ICONS then L.line(10, cy + SH / 2, STRIP - 10, cy + SH / 2, C.DGREY) end
    end
  end

  function A.menu(cat)
    local P = { title = "Menu" }
    function P.draw(st, s)
      st.cat = st.cat or cat or "basic"
      local m = A.category(st.cat)
      st.page = st.page or 1
      st.sel = st.sel or 1
      U.header(s, m.title)
      stripIcons(st.cat, st)
      local n = #m.items
      local pages = floor((n + 9) / 10)
      if st.page > pages then st.page = pages end
      local key = st.cat .. st.page
      if st.animKey ~= key then st.animKey, st.animT = key, getTime() end
      local at = getTime() - (st.animT or 0)
      for k = (st.page - 1) * 10 + 1, min(n, st.page * 10) do
        local it = m.items[k]
        local cx, cy = tilePos(k)
        local j = (k - 1) % 10
        local dy = 0
        if L.animOn() then dy = 26 * (1 - L.ease((at - j * 1.5) / 16)) end
        cy = cy + dy
        L.cimg(it[2], cx, cy)
        local lab, wmax = L.tr(it[3]), X(cx + 37) - X(cx - 37)
        local f = L.fit(lab, SMLSIZE, wmax)
        if f ~= SMLSIZE and lcd.sizeText(lab, f) > wmax and string.find(lab, " ") then
          -- two lines, split at the space nearest the middle
          local best, bd = nil, 999
          for p in string.gmatch(lab, "() ") do
            local d = math.abs(p - #lab / 2); if d < bd then best, bd = p, d end
          end
          lcd.drawText(X(cx), Y(cy + 23), string.sub(lab, 1, best - 1), TINSIZE + C.WHITE + CENTER)
          lcd.drawText(X(cx), Y(cy + 33), string.sub(lab, best + 1), TINSIZE + C.WHITE + CENTER)
        else
          lcd.drawText(X(cx), Y(cy + 25), lab, f + C.WHITE + CENTER)
        end
        if st.sel == k and st.keys then L.rframe(cx - 25, cy - 25, 50, 50, 10, C.MINT, 2) end
      end
      if pages > 1 then L.dots(STRIP + (480 - STRIP) / 2, 252, pages, st.page) end
    end
    function P.key(st, ev)
      local m = A.category(st.cat)
      local n = #m.items
      st.keys = true
      if ev == EVT_VIRTUAL_NEXT then st.sel = st.sel % n + 1
      elseif ev == EVT_VIRTUAL_PREV then st.sel = (st.sel - 2) % n + 1
      elseif ev == EVT_VIRTUAL_NEXT_PAGE or ev == EVT_VIRTUAL_PREV_PAGE then
        -- PAGE keys cycle categories like the PL18 shortcut strip
        local idx = 1
        for i = 1, #ORDER do if ORDER[i] == st.cat then idx = i end end
        idx = (ev == EVT_VIRTUAL_NEXT_PAGE) and (idx % #ORDER + 1) or ((idx - 2) % #ORDER + 1)
        st.cat, st.sel, st.page = ORDER[idx], 1, 1
        return true
      elseif ev == EVT_VIRTUAL_ENTER then
        return A.load(m.items[st.sel][1]) or true
      else return nil end
      st.page = floor((st.sel - 1) / 10) + 1
      return true
    end
    function P.touch(st, ts)
      -- shortcut strip
      if L.hit(ts, 0, 22, STRIP, 250) then
        local i = floor((ts.y / L.sy - 22) / SH) + 1
        if i == 1 then return "home" end
        local c = STRIP_ICONS[i] and STRIP_ICONS[i][1]
        if c then st.cat, st.sel, st.page = c, 1, 1 end
        return true
      end
      local m = A.category(st.cat)
      for k = (st.page - 1) * 10 + 1, min(#m.items, st.page * 10) do
        local cx, cy = tilePos(k)
        if L.hit(ts, cx - 40, cy - 30, 80, 76) then
          st.sel = k
          return A.load(m.items[k][1]) or true
        end
      end
    end
    function P.slide(st, ts)
      if ts and ts.swipeLeft then st.page = st.page + 1
      elseif ts and ts.swipeRight then st.page = max(1, st.page - 1) end
    end
    return P
  end

  -- -------------------------------------------------------------- runner
  -- tap feedback like the PL18 (vibration / click), configurable in System
  -- sounds: UI effects in /SCRIPTS/PL18/snd, Polish voice in /SCRIPTS/PL18/snd/pl
  A.SND = "/SCRIPTS/PL18/snd/"
  local lastFx = 0
  function A.sfx(name)
    if CF.gget("sfx", "1") ~= "1" then return end
    local now = getTime()
    if now - lastFx < 8 then return end
    lastFx = now
    playFile(A.SND .. "fx_" .. name .. ".wav")
  end
  -- voice: female (gosia, snd/pl, SOUNDS p18*) or male (darkman, snd/plm, SOUNDS m18*)
  function A.male() return CF.gget("vgender", "f") == "m" end
  function A.vdir() return A.SND .. (A.male() and "plm/" or "pl/") end
  function A.track(name) if A.male() then return (string.gsub(name, "^p18", "m18")) end; return name end
  function A.say(key)
    if CF.gget("voice", "1") ~= "1" then return end
    playFile(A.vdir() .. key .. ".wav")
  end
  -- voice alerts on special functions "Play track" (shared with app/voice.lua)
  local VOICES
  local function voices() if not VOICES then VOICES = loadScript("/SCRIPTS/PL18/voices.lua")() end; return VOICES end
  function A.voiceList()
    local out = {}
    for v in string.gmatch(tostring(CF.get("va", "") or ""), "%d+") do
      local i = tonumber(v)
      local cf = model.getCustomFunction(i)
      if cf and cf.func == 11 then out[#out + 1] = i end
    end
    return out
  end
  function A.voiceSave(l) local t = {}; for _, i in ipairs(l) do t[#t + 1] = tostring(i) end; CF.set("va", table.concat(t, ",")) end
  -- add a voice alert: switch -> phrase key (see voices.lua); returns SF index
  function A.voiceLink(sw, key, rep)
    local v = voices()[key]
    if not v or not sw or sw == 0 then return nil end
    local tn = A.track(v[1])
    for _, i in ipairs(A.voiceList()) do if model.getCustomFunction(i).switch == sw and model.getCustomFunction(i).name == tn then return i end end
    local i = M.cfFree()
    if not i then return nil end
    model.setCustomFunction(i, { switch = sw, func = 11, name = tn, value = 0, mode = 0, param = 0, active = 1, repetition = rep or 0 })
    local l = A.voiceList(); l[#l + 1] = i; A.voiceSave(l)
    return i
  end
  -- re-point this model's PL18 voice alerts to the chosen voice (p18xxx <-> m18xxx)
  function A.voiceFix()
    local want = A.male() and "m18" or "p18"
    for _, i in ipairs(A.voiceList()) do
      local cf = model.getCustomFunction(i)
      local pre = string.sub(cf.name or "", 1, 3)
      if (pre == "p18" or pre == "m18") and pre ~= want then
        cf.name = want .. string.sub(cf.name, 4)
        model.setCustomFunction(i, cf)
      end
    end
  end
  function A.voiceUnlink(sw)
    local keep = {}
    for _, i in ipairs(A.voiceList()) do
      if model.getCustomFunction(i).switch == sw then M.cfClear(i) else keep[#keep + 1] = i end
    end
    A.voiceSave(keep)
  end

  function A.click()
    if CF.gget("tapvib", "1") == "1" then playHaptic(4, 0) end
    if CF.gget("tapsnd", "1") == "1" then A.sfx("click") end
  end

  -- returns object with run(event, ts) -> "exit" when the first page closes
  function A.start(name, arg)
    local first
    if name == "menu" or A.MENUS[name] then
      first = A.menu(A.MENUS[name] and name or arg)
    else
      first = A.load(name, arg)
    end
    if not first then first = A.menu("basic") end
    -- PIN lock: the menus open only after the PIN (once per power-on)
    if CF.gget("pin_on", "0") == "1" and not PL18_UNLOCKED and name ~= "safety" then
      first = A.load("pin", "entry", first)
    end
    pcall(M.chtCleanup)
    local R = { stack = { { app = first, st = {} } }, modal = nil }
    local ANIM_T = 22          -- page transition, 10 ms ticks

    local function animate(from, dir)
      if from and L.animOn() then R.anim = { from = from, dir = dir, t0 = getTime() } end
    end
    local function pop()
      local e = table.remove(R.stack)
      if e and e.app.close then e.app.close(e.st) end
      return e
    end
    local function push(app)
      local from = R.stack[#R.stack]
      R.stack[#R.stack + 1] = { app = app, st = {} }
      animate(from, 1)
    end
    local function handle(r, ev)
      if r == "back" then
        local e = pop(); if #R.stack > 0 then animate(e, -1) end
      elseif r == "home" then while #R.stack > 0 do pop() end
      elseif type(r) == "table" and r.modal then R.modal = r; R.modalT = getTime(); A.sfx("modal")
      elseif type(r) == "table" and r.replace then
        local e = table.remove(R.stack)
        if e and e.app.close then e.app.close(e.st) end
        R.stack[#R.stack + 1] = { app = r.replace, st = {} }
      elseif type(r) == "table" then push(r)
      elseif type(r) == "string" then
        local a = A.load(r)
        if a then push(a) end
      elseif r == nil and ev == EVT_VIRTUAL_EXIT then
        local e = pop(); if #R.stack > 0 then animate(e, -1) end
      end
    end

    -- draw one page at a horizontal offset (virtual units)
    local function drawAt(e, ox, s)
      L.offset(ox, 0)
      local ok, err = pcall(e.app.draw, e.st, s)
      L.offset(0, 0)
      if not ok then error(err, 0) end
    end

    local function drawFrame(top, s)
      local an = R.anim
      if an then
        local p = (getTime() - an.t0) / ANIM_T
        if p >= 1 or #R.stack == 0 then R.anim = nil; an = nil
        else
          local e = L.ease(p)
          if an.dir > 0 then          -- new page slides in from the right over the old one
            drawAt(an.from, -150 * e, s)
            drawAt(top, 480 * (1 - e), s)
            L.rect(480 * (1 - e) - 3, 0, 3, 272, C.BLACK)
          else                        -- old page slides out to the right, revealing the parent
            drawAt(top, -150 * (1 - e), s)
            drawAt(an.from, 480 * e, s)
            L.rect(480 * e - 3, 0, 3, 272, C.BLACK)
          end
          return
        end
      end
      top.app.draw(top.st, s)
    end

    -- touch ripple (Android-like) where the finger tapped
    local function drawRipple()
      local rp = R.rip
      if not rp then return end
      local t = getTime() - rp.t
      if t > 28 or not L.animOn() then R.rip = nil; return end
      local r = 6 + t * 1.6
      L.ring(rp.x, rp.y, r, C.MINT)
      if t < 18 then L.ring(rp.x, rp.y, r * 0.6, C.WHITE) end
    end

    -- modal pop-in: scale the dialog in from the centre
    local function drawModalAnim(m)
      local t = R.modalT and (getTime() - R.modalT) or 99
      if t < 12 and L.animOn() then
        local e = L.ease(t / 12)
        local w, h = 260 * e, 120 * e
        L.rect(230 - w / 2, 130 - h / 2, w, h, C.WHITE)
        L.frame(230 - w / 2, 130 - h / 2, w, h, C.GREY)
        return
      end
      U.drawModal(m)
    end

    function R.run(event, ts)
      if #R.stack == 0 then return "exit" end
      local top = R.stack[#R.stack]
      local s = L.poll()
      pcall(A.T.update)
      pcall(A.MSW.update)
      pcall(A.OPS.update)
      if top.app.tick then top.app.tick(top.st) end
      -- kinetic scrolling after a fling
      local fl = R.fling
      if fl then
        if top.app.slide then top.app.slide(top.st, { slideX = 0, slideY = math.floor(fl.v), x = fl.x, y = fl.y }) end
        fl.v = fl.v * 0.86
        if math.abs(fl.v) < 2 then R.fling = nil end
      end
      drawFrame(top, s)
      if R.modal then drawModalAnim(R.modal) end
      drawRipple()
      if event ~= nil and event ~= 0 then
        if R.anim and event ~= EVT_TOUCH_SLIDE then R.anim = nil end
        local r
        if R.modal then
          if event == EVT_TOUCH_TAP then
            local h = U.modalHit(R.modal, ts)
            if h then
              A.click()
              local m = R.modal
              R.modal = nil
              if h == "yes" then A.sfx("yes") end
              if h == "yes" and m.yes then handle(m.yes(), 0) end
            end
          elseif event == EVT_VIRTUAL_ENTER then
            local m = R.modal; R.modal = nil
            if m.yes then handle(m.yes(), 0) end
          elseif event == EVT_VIRTUAL_EXIT then R.modal = nil end
        elseif event == EVT_TOUCH_FIRST then
          R.fling, R.lastV = nil, nil
          if top.app.press then top.app.press(top.st, ts) end
        elseif event == EVT_TOUCH_BREAK then
          if top.app.release then top.app.release(top.st) end
          if R.lastV and math.abs(R.lastV) >= 6 and L.animOn() then
            R.fling = { v = R.lastV, x = ts and ts.x or 0, y = ts and ts.y or 0 }
          end
          R.lastV = nil
        elseif event == EVT_TOUCH_TAP then
          R.fling, R.lastV = nil, nil
          if ts then R.rip = { x = ts.x / L.sx, y = ts.y / L.sy, t = getTime() } end
          if top.app.release then top.app.release(top.st) end
          if U.backHit(ts) then r = "back"
          elseif U.homeHit(ts) and #R.stack > 0 then r = "home"
          elseif top.app.touch then r = top.app.touch(top.st, ts) end
          if r ~= nil then A.click() end
          handle(r, event)
        elseif event == EVT_TOUCH_SLIDE then
          if ts and ts.slideY and ts.slideY ~= 0 then R.lastV = ts.slideY end
          if top.app.slide then top.app.slide(top.st, ts) end
        else
          if top.app.key then r = top.app.key(top.st, event) end
          handle(r, event)
        end
        -- a picker may chain to a follow-up page (A.pending)
        if A.pending then
          local p = A.pending; A.pending = nil
          if type(p) == "table" and p.modal then R.modal = p; R.modalT = getTime() else push(p) end
        end
        if #R.stack == 0 then return "exit" end
      end
      L.drawToast()
      return nil
    end
    return R
  end

  return A
end
