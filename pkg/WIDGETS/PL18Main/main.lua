---------------------------------------------------------------------------
-- PL18 Ultra UI  -  Main interface (page 2 of 4)
-- Use on a "Full screen" layout with Top bar, Sliders, Trims and Flight
-- mode turned OFF. Long-press the widget (or tap it and pick "Full screen")
-- to make the tiles touch-active, exactly like the PL18 main screen.
---------------------------------------------------------------------------
local NAME = "PL18Main"

local function lib()
  if not PL18LIB then PL18LIB = loadScript("/SCRIPTS/PL18/lib.lua")() end
  return PL18LIB
end

local function apps()
  if not PL18APPS then PL18APPS = loadScript("/SCRIPTS/PL18/apps.lua")()(lib()) end
  return PL18APPS
end

local options = {
  { "ThrCut", SWITCH, 0 },
  { "IdleUp", SWITCH, 0 },
  { "Sensor1", SOURCE, 0 },
  { "Sensor2", SOURCE, 0 },
  { "PlaneArt", BOOL, 1 },
}

local function create(zone, opts)
  -- start chime + spoken greeting once per power-on
  if not PL18_WELCOMED then
    PL18_WELCOMED = true
    if not PL18CFG then PL18CFG = loadScript("/SCRIPTS/PL18/cfg.lua")() end
    if PL18CFG.gget("sfx", "1") == "1" then playFile("/SCRIPTS/PL18/snd/fx_start.wav") end
    if PL18CFG.gget("voice", "1") == "1" then playFile("/SCRIPTS/PL18/snd/" .. ((PL18CFG.gget("vgender", "f") == "m") and "plm/" or "pl/") .. "welcome.wav") end
  end
  -- point this model's PL18 voice alerts at the chosen voice (female p18*, male m18*)
  pcall(function()
    if not PL18CFG then PL18CFG = loadScript("/SCRIPTS/PL18/cfg.lua")() end
    local want = (PL18CFG.gget("vgender", "f") == "m") and "m18" or "p18"
    for i = 0, 63 do
      local cf = model.getCustomFunction(i)
      if cf and cf.func == 11 and cf.name then
        local pre = string.sub(cf.name, 1, 3)
        if (pre == "p18" or pre == "m18") and pre ~= want then
          cf.name = want .. string.sub(cf.name, 4); model.setCustomFunction(i, cf)
        end
      end
    end
  end)
  return { zone = zone, opts = opts, press = {}, locked = false, app = nil }
end

local function update(w, opts)
  w.opts = opts
end

local function swOn(sw)
  if not sw or sw == 0 or not getSwitchValue then return false end
  local ok, v = pcall(getSwitchValue, sw)
  return ok and v == true
end

-- -------------------------------------------------------------- drawing
local function drawBanner(L, w, s)
  local C = L.C
  -- name "wordmark" with speed slashes
  local name = s.name ~= "" and string.upper(s.name) or "EDGETX"
  local tw = L.tsize(name, DBLSIZE) / L.sx
  if tw > 250 then
    tw = L.tsize(name, MIDSIZE) / L.sx
    L.ctext(0, 23, 480, 30, name, MIDSIZE + C.MINT)
  else
    L.ctext(0, 22, 480, 30, name, DBLSIZE + C.MINT)
  end
  local half = tw / 2
  for i = 0, 2 do
    local len = 16 - i * 4
    L.slash(240 - half - 14 - i * 6 - len, 29 + i * 6, len, 4, C.MINT)
    L.slash(240 + half + 8 + i * 6, 29 + i * 6, len, 4, C.MINT)
  end
  -- status column icons (only shown when active, like on the PL18)
  if swOn(w.opts.ThrCut) then L.cimg("ic_thrcut", 70, 37) end
  if swOn(w.opts.IdleUp) then L.cimg("ic_idleup", 410, 37) end
end

local function drawTimers(L, x, y, wd, h)
  local C = L.C
  L.rrect(x, y, wd, h, 6, C.PANEL)
  for i = 0, 1 do
    local tm = L.timer(i)
    local cy = y + h * (0.27 + i * 0.5)
    local label = (tm and tm.name ~= "") and tm.name or ("Timer" .. (i + 1))
    L.vtext(x + 8, cy, label, C.WHITE)
    lcd.drawText(L.X(x + wd - 7), L.Y(cy), L.timeStr(tm), DBLSIZE + C.WHITE + RIGHT + VCENTER)
  end
end

local function drawSensors(L, s, x, y, wd, h)
  local C = L.C
  L.rrect(x, y, wd, h, 6, C.PANEL)
  local rows = {
    { "RX voltage[1]/V", s.rxv and L.num(s.rxv, 1) or nil },
    { "Signal[1]", s.sig and L.num(s.sig, 0) or nil },
  }
  for i = 1, 2 do
    local cy = y + h * (0.27 + (i - 1) * 0.48)
    L.vtext(x + 8, cy, rows[i][1], C.WHITE)
    if rows[i][2] then
      L.dtext(L.X(x + wd - 7), L.Y(cy), rows[i][2], MIDSIZE + C.WHITE + RIGHT + VCENTER)
    end
  end
end

local function drawCustom(L, x, y, wd, h, src)
  local C = L.C
  L.rrect(x, y, wd, h, 5, C.PANEL)
  if src and src ~= 0 then
    local v = getValue(src)
    local name = L.sourceName(src)
    lcd.drawText(L.X(x + 5), L.Y(y + 2), name, TINSIZE + C.GREY)
    local txt
    if type(v) == "number" then
      txt = L.isPercentSource(name) and (L.pct(v) .. "%") or L.num(v)
    else
      txt = "- -"
    end
    L.ctext(x, y + 6, wd, h - 6, txt, MIDSIZE + C.WHITE)
  else
    L.ctext(x, y, wd, h, "- -", DBLSIZE + C.WHITE)
  end
end

local function drawButton(L, x, y, wd, h, icon, label)
  local C = L.C
  L.rrect(x, y, wd, h, 5, C.PANEL)
  L.img(icon, x + 12, y + (h - 24) / 2)
  L.vtext(x + 44, y + h / 2, label, C.WHITE)
end

local function drawHome(L, w, s)
  local C = L.C
  lcd.drawFilledRectangle(0, 0, LCD_W, LCD_H, C.BG)
  L.statusBar(s, w.locked)
  drawBanner(L, w, s)

  -- model picture
  L.rrect(13, 56, 214, 132, 6, C.PANEL)
  local px, py = L.X(17), L.Y(60)
  local ok = L.modelImage(px, py, L.X(223) - px, L.Y(184) - py)
  if not ok and w.opts.PlaneArt ~= 0 then
    if not PL18CFG then PL18CFG = loadScript("/SCRIPTS/PL18/cfg.lua")() end
    local ART = { "mdl_plane", "mdl_glider", "mdl_heli", "mdl_multi", "mdl_car", "mdl_boat", "mdl_robot" }
    L.cimg(ART[tonumber(PL18CFG.get("type", 1)) or 1] or "mdl_plane", 120, 122)
  end

  drawTimers(L, 235, 56, 231, 70)
  drawSensors(L, s, 235, 131, 231, 57)

  drawButton(L, 13, 194, 103, 44, "ic_rx", "Bind")
  drawButton(L, 124, 194, 103, 44, "ic_user", "Menu")
  -- free slots are shortcuts (Telemetry / Model wizard) until a source is set
  if w.opts.Sensor1 and w.opts.Sensor1 ~= 0 then drawCustom(L, 235, 194, 113, 44, w.opts.Sensor1)
  else drawButton(L, 235, 194, 113, 44, "ic_tele", "Telemetry") end
  if w.opts.Sensor2 and w.opts.Sensor2 ~= 0 then drawCustom(L, 353, 194, 113, 44, w.opts.Sensor2)
  else drawButton(L, 353, 194, 113, 44, "ic_wiz", "Wizard") end

  -- trims: verticals at the screen edges, horizontals at the bottom
  L.trimBar(3, 60, 6, 176, L.trim("ele"))
  L.trimBar(471, 60, 6, 176, L.trim("thr"))
  L.trimBar(13, 249, 170, 6, L.trim("rud"))
  L.trimBar(297, 249, 170, 6, L.trim("ail"))
  L.dots(240, 252, 4, 2)
end

-- small-zone fallback (widget not placed full screen)
local function drawCompact(L, w, s)
  local z = w.zone
  local C = L.C
  lcd.drawFilledRectangle(0, 0, z.w, z.h, C.PANEL)
  lcd.drawText(6, 4, s.name, BOLD + C.MINT)
  local tm = L.timer(0)
  lcd.drawText(z.w - 6, 4, L.timeStr(tm), BOLD + C.WHITE + RIGHT)
  L.dtext(6, z.h - 4, "PL18Main: use a full screen layout", TINSIZE + C.GREY + VCENTER)
end

-- ---------------------------------------------------------------- input
local function onTouch(L, w, kind, ts)
  if w.locked then
    if kind == "long" and L.hit(ts, 220, 0, 40, 24) then
      w.locked = false
      playHaptic(15, 0)
      L.toast("Screen unlocked")
    elseif kind == "tap" then
      L.toast("Locked - hold the lock to unlock")
    end
    return
  end
  if kind ~= "tap" then return end
  local A = apps()
  if L.hit(ts, 220, 0, 40, 24) then
    w.locked = true
    playHaptic(10, 0)
  elseif L.hit(ts, 13, 194, 103, 44) then
    w.app = A.start("rf")
  elseif L.hit(ts, 124, 194, 103, 44) then
    w.app = A.start("menu", "custom")
  elseif L.hit(ts, 235, 56, 231, 70) then
    w.app = A.start("timer")
  elseif L.hit(ts, 235, 194, 113, 44) and not (w.opts.Sensor1 and w.opts.Sensor1 ~= 0) then
    w.app = A.start("telemetry")
  elseif L.hit(ts, 353, 194, 113, 44) and not (w.opts.Sensor2 and w.opts.Sensor2 ~= 0) then
    w.app = A.start("wizard")
  elseif L.hit(ts, 235, 131, 231, 57) or L.hit(ts, 235, 194, 231, 44) then
    w.app = A.start("sensor")
  elseif L.hit(ts, 13, 56, 214, 132) then
    w.app = A.start("models")
  elseif L.hit(ts, 0, 0, 220, 24) and not lib().poll().linked then
    w.app = A.start("rf")
  end
end

-- total model running time (Timers > Model timer), saved every 30 s
local function modelTime(w, rfOn)
  local now = getTime()
  if not rfOn then w.mt = nil; return end
  w.mt = w.mt or now
  if now - w.mt >= 3000 then
    if not PL18CFG then PL18CFG = loadScript("/SCRIPTS/PL18/cfg.lua")() end
    PL18CFG.set("mtime", PL18CFG.get("mtime", 0) + math.floor((now - w.mt) / 100))
    w.mt = now
  end
end

-- a channel test that is no longer driven by its page is removed (PL18 7.1.2)
local function chtGuard(w)
  local now = getTime()
  if w.cg and now - w.cg < 100 then return end
  w.cg = now
  if PL18_CHT_ALIVE and now - PL18_CHT_ALIVE < 100 then return end
  if not PL18CFG then PL18CFG = loadScript("/SCRIPTS/PL18/cfg.lua")() end
  if tonumber(PL18CFG.get("cht", 0)) == 1 then
    if not PL18MDL then PL18MDL = loadScript("/SCRIPTS/PL18/mdl.lua")() end
    PL18MDL.chtCleanup()
  end
end

-- telemetry recorder (graphs, GPS trail, flight detection / report)
local function telemetry(w, full)
  if not PL18TEL then PL18TEL = loadScript("/SCRIPTS/PL18/tel.lua")() end
  local T = PL18TEL
  T.update()
  if not PL18MSW then PL18MSW = loadScript("/SCRIPTS/PL18/mswcore.lua")() end
  if not PL18OPS then PL18OPS = loadScript("/SCRIPTS/PL18/ops.lua")() end
  pcall(PL18MSW.update)
  pcall(PL18OPS.update)
  if T.homeNew then
    T.homeNew = false
    apps().say("home_set")
  end
  if T.newReport then
    T.newReport = false
    local A = apps()
    A.sfx("report")
    T.speak(T.report, A)
    if full and not w.app then w.app = A.start("report") end
  end
end

local function background(w)
  chtGuard(w)
  telemetry(w, false)
  modelTime(w, lib().poll().rfOn)
end

local function refresh(w, event, ts)
  local L = lib()
  local full = w.zone.w >= LCD_W - 8 and w.zone.h >= LCD_H - 8

  if w.app then
    local r = w.app.run(event, ts)
    if r ~= "exit" then return end
    w.app = nil
    event = 0
  end

  local s = L.poll()
  chtGuard(w)
  -- SAFETY start check (once per power-on, needs the full screen)
  if not PL18_SAFE_DONE and not w.app then
    if not PL18CFG then PL18CFG = loadScript("/SCRIPTS/PL18/cfg.lua")() end
    if PL18CFG.get("safe_on", 0) == 1 then
      if full then w.app = apps().start("safety", "check"); return end
    else PL18_SAFE_DONE = true end
  end
  telemetry(w, full)
  if w.app then return end
  modelTime(w, s.rfOn)
  if not full then
    drawCompact(L, w, s)
    return
  end
  drawHome(L, w, s)

  if event ~= nil then
    -- full screen: interactive
    if event == EVT_VIRTUAL_EXIT and not w.locked then
      lcd.exitFullScreen()
    elseif (event == EVT_VIRTUAL_ENTER or event == EVT_VIRTUAL_MENU) and not w.locked then
      w.app = apps().start("menu", "model")
    else
      local kind, pt = L.press(w.press, event, ts)
      if kind then onTouch(L, w, kind, pt) end
    end
  end
  L.drawToast()
end

return { name = NAME, options = options, create = create, update = update, refresh = refresh, background = background }
