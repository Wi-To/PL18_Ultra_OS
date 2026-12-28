---------------------------------------------------------------------------
-- PL18 Ultra UI for EdgeTX  -  shared library
-- Recreates the look & feel of the FlySky PL18 Ultra main interface on
-- RadioMaster TX16S (MK2 480x272 and MK3 800x480) colour radios.
--
-- All layout is authored in a virtual 480x272 space and scaled at runtime.
---------------------------------------------------------------------------
local L = { VERSION = "6.0.0" }

local floor, max, min, abs = math.floor, math.max, math.min, math.abs
local fmt = string.format

-- ------------------------------------------------------------------ metrics
L.W, L.H = LCD_W, LCD_H
L.sx, L.sy = LCD_W / 480, LCD_H / 272
L.big = LCD_W >= 700
L.res = L.big and "800" or "480"
L.s = L.big and (5 / 3) or 1
L.IMG = "/SCRIPTS/PL18/img/" .. L.res .. "/"

local sx, sy, ss = L.sx, L.sy, L.s
-- optional uniform-scale frame (keeps overlays aligned with bitmaps that
-- are scaled uniformly on 800x480)
local UX, UY = nil, nil
-- animation offset (virtual units) applied to everything drawn through L
local OX, OY = 0, 0
local function X(v)
  if UX then return floor((UX + OX) * sx + (v - UX) * ss + 0.5) end
  return floor((v + OX) * sx + 0.5)
end
local function Y(v)
  if UY then return floor((UY + OY) * sy + (v - UY) * ss + 0.5) end
  return floor((v + OY) * sy + 0.5)
end
function L.uniform(ox, oy) UX, UY = ox, oy end
function L.offset(ox, oy) OX, OY = ox or 0, oy or 0 end
function L.getOffset() return OX, OY end
-- easing for animations, p in 0..1
function L.ease(p)
  if p >= 1 then return 1 elseif p <= 0 then return 0 end
  local q = 1 - p
  return 1 - q * q * q
end
-- animations can be switched off in System > Display (global cfg "anim")
function L.animOn()
  if L._anim == nil then
    local f = io.open("/SCRIPTS/PL18/cfg/_radio.txt", "r")
    local d = ""
    if f then
      for _ = 1, 16 do local s = io.read(f, 1024); if not s or #s == 0 then break end; d = d .. s end
      io.close(f)
    end
    L._anim = not string.find(d, "anim=0", 1, true)
  end
  return L._anim
end
local function S(v) return floor(v * ss + 0.5) end
L.X, L.Y, L.S = X, Y, S

-- ------------------------------------------------------------------ colours
local RGB = lcd.RGB
L.C = {
  BG     = RGB(0, 16, 8),
  BAR    = RGB(33, 45, 49),
  PANEL  = RGB(33, 45, 49),
  PANEL2 = RGB(44, 58, 63),
  EDGE   = RGB(64, 82, 88),
  MINT   = RGB(29, 233, 182),
  MINTD  = RGB(14, 120, 94),
  GREEN  = RGB(16, 214, 80),
  TRIM   = RGB(0, 190, 40),
  YELLOW = RGB(245, 196, 0),
  WHITE  = RGB(255, 255, 255),
  GREY   = RGB(134, 167, 171),
  DGREY  = RGB(80, 96, 100),
  DOT    = RGB(110, 120, 124),
  RED    = RGB(232, 36, 36),
  BLACK  = RGB(0, 0, 0),
  BOXLN  = RGB(40, 200, 120),
  TILE   = RGB(40, 53, 58),
  CARD   = RGB(34, 46, 51),   -- card face
  CARDHI = RGB(58, 74, 80),   -- 1px top highlight
  CARDLO = RGB(18, 28, 30),   -- 1px bottom shade
  MINTBG = RGB(10, 64, 51),   -- tinted active face
  REDBG  = RGB(120, 22, 28),
  YELBG  = RGB(92, 72, 0),
  GRNBG  = RGB(10, 76, 40),
}
local C = L.C

-- --------------------------------------------------------------- primitives
-- all take virtual coordinates
function L.rect(x, y, w, h, c)
  local px, py = X(x), Y(y)
  lcd.drawFilledRectangle(px, py, X(x + w) - px, Y(y + h) - py, c)
end

function L.frame(x, y, w, h, c, t)
  local px, py = X(x), Y(y)
  lcd.drawRectangle(px, py, X(x + w) - px, Y(y + h) - py, c, t or 1)
end

-- filled rounded rectangle, r in virtual units (uniform scale)
function L.rrect(x, y, w, h, r, c)
  local px, py = X(x), Y(y)
  local pw, ph = X(x + w) - px, Y(y + h) - py
  local pr = min(S(r), floor(min(pw, ph) / 2))
  if pr < 2 then
    lcd.drawFilledRectangle(px, py, pw, ph, c)
    return
  end
  lcd.drawFilledRectangle(px + pr, py, pw - 2 * pr, ph, c)
  lcd.drawFilledRectangle(px, py + pr, pr, ph - 2 * pr, c)
  lcd.drawFilledRectangle(px + pw - pr, py + pr, pr, ph - 2 * pr, c)
  lcd.drawFilledCircle(px + pr, py + pr, pr, c)
  lcd.drawFilledCircle(px + pw - pr - 1, py + pr, pr, c)
  lcd.drawFilledCircle(px + pr, py + ph - pr - 1, pr, c)
  lcd.drawFilledCircle(px + pw - pr - 1, py + ph - pr - 1, pr, c)
end

-- PL18 card: rounded face, 1px top highlight, 1px bottom shade, optional edge
function L.card(x, y, w, h, r, face, edge, hi)
  r = r or 6
  L.rrect(x, y, w, h, r, face or C.CARD)
  local px, py = X(x), Y(y)
  local pw, ph = X(x + w) - px, Y(y + h) - py
  local pr = min(S(r), floor(min(pw, ph) / 2))
  if hi ~= false then
    lcd.drawLine(px + pr, py + 1, px + pw - pr - 1, py + 1, SOLID, hi or C.CARDHI)
    lcd.drawLine(px + pr, py + ph - 1, px + pw - pr - 1, py + ph - 1, SOLID, C.CARDLO)
  end
  if edge then L.rframe(x, y, w, h, r, edge, 1) end
end

-- rounded outline (1px, or t px)
function L.rframe(x, y, w, h, r, c, t)
  t = t or 1
  local px, py = X(x), Y(y)
  local pw, ph = X(x + w) - px, Y(y + h) - py
  local pr = min(S(r), floor(min(pw, ph) / 2))
  for i = 0, t - 1 do
    lcd.drawLine(px + pr, py + i, px + pw - pr - 1, py + i, SOLID, c)
    lcd.drawLine(px + pr, py + ph - 1 - i, px + pw - pr - 1, py + ph - 1 - i, SOLID, c)
    lcd.drawLine(px + i, py + pr, px + i, py + ph - pr - 1, SOLID, c)
    lcd.drawLine(px + pw - 1 - i, py + pr, px + pw - 1 - i, py + ph - pr - 1, SOLID, c)
  end
  if pr >= 2 then
    lcd.drawAnnulus(px + pr, py + pr, pr - t, pr, 270, 360, c)
    lcd.drawAnnulus(px + pw - pr - 1, py + pr, pr - t, pr, 0, 90, c)
    lcd.drawAnnulus(px + pw - pr - 1, py + ph - pr - 1, pr - t, pr, 90, 180, c)
    lcd.drawAnnulus(px + pr, py + ph - pr - 1, pr - t, pr, 180, 270, c)
  end
end

-- ------------------------------------------------------------------ i18n
-- UI is authored in English; PL / DE dictionaries live in /SCRIPTS/PL18/lang.
-- tr(): exact match, then longest known prefix ("Timer: " .. value), cached.
local LANG, DICT, PFX, TCACHE, TCOUNT = nil, nil, nil, {}, 0
-- plain-letter fallback for firmware fonts without PL / DE glyphs
local PLAIN = { ["ą"]="a",["ć"]="c",["ę"]="e",["ł"]="l",["ń"]="n",["ó"]="o",["ś"]="s",["ź"]="z",["ż"]="z",
  ["Ą"]="A",["Ć"]="C",["Ę"]="E",["Ł"]="L",["Ń"]="N",["Ó"]="O",["Ś"]="S",["Ź"]="Z",["Ż"]="Z",
  ["ä"]="ae",["ö"]="oe",["ü"]="ue",["Ä"]="Ae",["Ö"]="Oe",["Ü"]="Ue",["ß"]="ss" }
local function plain(t) return (string.gsub(t, "[\195\196\197][\128-\191]", function(ch) return PLAIN[ch] or ch end)) end
local PLAINON = false
function L.setLang(code, plainLetters)
  if code ~= "pl" and code ~= "de" then code = "en" end
  if plainLetters ~= nil and plainLetters ~= PLAINON then PLAINON = plainLetters; LANG = nil end
  if code == LANG then return end
  LANG, DICT, PFX, TCACHE, TCOUNT = code, nil, nil, {}, 0
  if code ~= "en" then
    local ok, chunk = pcall(loadScript, "/SCRIPTS/PL18/lang/" .. code .. ".lua")
    if ok and chunk then
      local ok2, t = pcall(chunk)
      if ok2 and type(t) == "table" then DICT = t end
    end
    if DICT and PLAINON then for k, v in pairs(DICT) do DICT[k] = plain(v) end end
    if DICT then
      PFX = {}
      for k in pairs(DICT) do
        local c = string.sub(k, -1)
        if #k >= 3 and (c == " " or c == ":" or c == "(") then PFX[#PFX + 1] = k end
      end
      table.sort(PFX, function(a, b) return #a > #b end)
    end
  end
end
function L.lang() return LANG or "en" end
function L.plain() return PLAINON end
function L.tr(s)
  if not DICT or type(s) ~= "string" or s == "" then return s end
  local r = DICT[s]
  if r then return r end
  r = TCACHE[s]
  if r then return r end
  r = s
  if string.find(s, "%d") then
    -- numbers as placeholders: "4 of 64 used" -> "# of # used"
    local nums = {}
    local pat = string.gsub(s, "%d+%.?%d*", function(n) nums[#nums + 1] = n; return "#" end)
    local t = DICT[pat]
    if t then
      local i = 0
      r = string.gsub(t, "#", function() i = i + 1; return nums[i] or "" end)
    end
  end
  local sub = string.sub
  for i = 1, (r == s) and #PFX or 0 do
    local k = PFX[i]
    if #k < #s and sub(s, 1, #k) == k then r = DICT[k] .. sub(s, #k + 1); break end
  end
  if r == s then
    -- trailing unit/value removed: "Weight 50%" style -> try word before
    local head, tail = string.match(s, "^(.-)(%s*[%-%+]?[%d%.]+%s*%S*)$")
    if head and DICT[head] then r = DICT[head] .. tail end
  end
  if TCOUNT > 300 then TCACHE, TCOUNT = {}, 0 end
  TCACHE[s] = r; TCOUNT = TCOUNT + 1
  return r
end
local tr = L.tr
-- translated drawText in real pixels (drop-in for lcd.drawText)
function L.dtext(x, y, s, f)
  lcd.drawText(x, y, tr(s), f or 0)
end

function L.text(x, y, s, f)
  lcd.drawText(X(x), Y(y), tr(s), f or 0)
end

function L.line(x1, y1, x2, y2, c)
  lcd.drawLine(X(x1), Y(y1), X(x2), Y(y2), SOLID, c)
end

function L.tri(x1, y1, x2, y2, x3, y3, c)
  lcd.drawFilledTriangle(X(x1), Y(y1), X(x2), Y(y2), X(x3), Y(y3), c)
end

function L.circle(x, y, r, c)
  lcd.drawFilledCircle(X(x), Y(y), max(1, S(r)), c)
end

function L.ring(x, y, r, c)
  lcd.drawCircle(X(x), Y(y), max(1, S(r)), c)
end

-- thick line by stacking offset lines (virtual coords, t in px)
function L.thick(x1, y1, x2, y2, t, c)
  local a, b, cc, d = X(x1), Y(y1), X(x2), Y(y2)
  local dx, dy = cc - a, d - b
  local horiz = abs(dx) > abs(dy)
  local h = floor(t / 2)
  for i = -h, t - 1 - h do
    if horiz then
      lcd.drawLine(a, b + i, cc, d + i, SOLID, c)
    else
      lcd.drawLine(a + i, b, cc + i, d, SOLID, c)
    end
  end
end

-- text size in pixels
function L.tsize(s, f)
  local w, h = lcd.sizeText(tr(s), f or 0)
  return w, h
end

-- draw text centred in a virtual box
-- font ladder used to shrink text that does not fit its box (long translations)
local LADDER = { DBLSIZE or 0, MIDSIZE or 0, 0, SMLSIZE or 0, TINSIZE or 0 }
local SIZEMASK = (DBLSIZE or 0) | (MIDSIZE or 0) | (SMLSIZE or 0) | (TINSIZE or 0) | (XXLSIZE or 0)
function L.fit(s, f, wpx)
  f = f or 0
  local size = f & SIZEMASK
  local w = lcd.sizeText(s, f)
  if w <= wpx then return f end
  local base, start = f - size, 3
  for i = 1, #LADDER do if LADDER[i] == size then start = i end end
  for i = start + 1, #LADDER do
    local nf = base + LADDER[i]
    if lcd.sizeText(s, nf) <= wpx or i == #LADDER then return nf end
  end
  return f
end
function L.ctext(x, y, w, h, s, f)
  s = tr(s)
  f = L.fit(s, f, X(x + w) - X(x) - 4)
  lcd.drawText(floor((X(x) + X(x + w)) / 2), floor((Y(y) + Y(y + h)) / 2), s, f + CENTER + VCENTER)
end

-- draw text vertically centred at virtual y, aligned left at x
function L.vtext(x, cy, s, f)
  lcd.drawText(X(x), Y(cy), tr(s), (f or 0) + VCENTER)
end

-- ------------------------------------------------------------------ bitmaps
L.bmps = {}
function L.bmp(name)
  local b = L.bmps[name]
  if b == nil then
    b = Bitmap.open(L.IMG .. name .. ".png") or false
    L.bmps[name] = b
  end
  return b or nil
end

-- draw an asset at virtual position (asset already rendered for this res)
function L.img(name, x, y)
  local b = L.bmp(name)
  if b then lcd.drawBitmap(b, X(x), Y(y)) end
  return b
end

-- draw an asset centred on virtual point
function L.cimg(name, cx, cy)
  local b = L.bmp(name)
  if b then
    local w, h = Bitmap.getSize(b)
    lcd.drawBitmap(b, X(cx) - floor(w / 2), Y(cy) - floor(h / 2))
  end
  return b
end

-- model image, fitted into a pixel box, cached per file name + size
L.modelBmp = { key = nil, bmp = nil }
function L.modelImage(px, py, pw, ph)
  local info = model.getInfo() or {}
  local name = info.bitmap or ""
  local key = name .. pw .. "x" .. ph
  local mb = L.modelBmp
  if mb.key ~= key then
    mb.key, mb.bmp = key, false
    if name ~= "" then
      local b = Bitmap.open("/IMAGES/" .. name)
      if b then
        local w, h = Bitmap.getSize(b)
        if w > 0 and h > 0 then
          local k = min(pw / w, ph / h)
          local nw, nh = max(1, floor(w * k)), max(1, floor(h * k))
          if Bitmap.resize and (nw ~= w or nh ~= h) then
            mb.bmp = Bitmap.resize(b, nw, nh) or b
          else
            mb.bmp = b
          end
        end
      end
    end
  end
  if mb.bmp then
    local w, h = Bitmap.getSize(mb.bmp)
    lcd.drawBitmap(mb.bmp, px + floor((pw - w) / 2), py + floor((ph - h) / 2))
    return true
  end
  return false
end

-- ------------------------------------------------------------ data helpers
local fieldCache, fieldRetry = {}, {}

-- resolve the first available field from a list of names -> id or nil
function L.field(names)
  local key = type(names) == "table" and names[1] or names
  local id = fieldCache[key]
  if id then return id end
  local now = getTime()
  if fieldRetry[key] and now < fieldRetry[key] then return nil end
  local list = type(names) == "table" and names or { names }
  for i = 1, #list do
    local fi = getFieldInfo(list[i])
    if fi and fi.id then
      fieldCache[key] = fi.id
      L.fieldName = L.fieldName or {}
      L.fieldName[fi.id] = list[i]
      return fi.id
    end
  end
  fieldRetry[key] = now + 200 -- retry in 2 s (sensors appear after discovery)
  return nil
end

function L.val(names)
  local id = L.field(names)
  if id then return getValue(id) end
  return nil
end

function L.num(v, dec)
  if v == nil then return "--" end
  if type(v) ~= "number" then return tostring(v) end
  if dec == nil then
    if math.type and math.type(v) == "integer" then return tostring(v) end
    if v == floor(v) and abs(v) >= 100 then return tostring(floor(v)) end
    dec = 1
  end
  return fmt("%." .. dec .. "f", v)
end

-- -1024..1024 -> -100..100 (integer)
function L.pct(v)
  if v == nil then return 0 end
  local p = v * 100 / 1024
  return (p >= 0) and floor(p + 0.5) or -floor(-p + 0.5)
end

L.SENS = {
  rxv = { "RxBt", "A1", "RxBat", "VFAS", "BtRx", "Batt" },
  sig = { "RQly", "TQly", "RSSI", "1RSS", "Sgnl", "LQ" },
}

-- ------------------------------------------------------------------- timers
L.tstate = {}
function L.timer(i)
  local t = model.getTimer(i)
  if not t then return nil end
  local st = L.tstate[i]
  local now = getTime()
  local v = t.value or 0
  if not st then
    st = { v = v, t = now, run = false, dir = 1 }
    L.tstate[i] = st
  end
  if v ~= st.v then
    st.dir = (v > st.v) and 1 or -1
    st.run = true
    st.v, st.t = v, now
  elseif now - st.t > 120 then
    st.run = false
  end
  local tenth = 0
  if st.run then
    tenth = min(9, floor((now - st.t) / 10))
  end
  return { value = v, run = st.run, tenth = tenth, dir = st.dir, name = t.name or "",
           mode = t.mode, switch = t.switch, start = t.start or 0, raw = t }
end

-- "mm:ss.t" (with sign for negative values / overflow)
function L.timeStr(tm)
  if not tm then return "--:--.-" end
  local v = tm.value
  local neg = v < 0
  local a = abs(v)
  local t = tm.tenth
  -- counting down: tenths go 9..0 while the second ticks
  if tm.run and tm.dir < 0 and t > 0 then t = 10 - t; a = max(0, a - (neg and -1 or 1)) end
  if neg and tm.run then t = tm.tenth end
  local m, s = floor(a / 60), a % 60
  if m > 99 then
    return fmt("%s%d:%02d", neg and "-" or "", floor(m / 60), m % 60)
  end
  return fmt("%s%02d:%02d.%d", neg and "-" or "", m, s, tm.run and t or 0)
end

-- PL18-style manual start/stop: sticky logical switches L63 / L64 drive
-- Timer1 / Timer2 in the bundled template. Falls back to toggling an
-- OFF/ON timer mode. Returns a short status string.
L.TIMER_LS = { [0] = 62, [1] = 63 } -- zero-based logical switch index
function L.timerToggle(i)
  local t = model.getTimer(i)
  if not t then return "No timer" end
  local lsi = L.TIMER_LS[i]
  local lsIdx = getSwitchIndex and getSwitchIndex("L" .. (lsi + 1)) or nil
  if lsIdx and t.switch == lsIdx and setStickySwitch then
    local on = getLogicalSwitchValue(lsi)
    setStickySwitch(lsi, not on)
    return on and "Stop" or "Start"
  end
  if (t.switch == 0 or t.switch == nil) and (t.mode == 0 or t.mode == 1) then
    model.setTimer(i, { mode = (t.mode == 1) and 0 or 1 })
    return (t.mode == 1) and "Stop" or "Start"
  end
  return "Switch controlled"
end

function L.timerReset(i)
  model.resetTimer(i)
  if L.tstate[i] then L.tstate[i].run = false end
end

-- ------------------------------------------------------------- radio state
function L.poll()
  local s = {}
  local info = model.getInfo() or {}
  s.name = info.name or ""
  local num = info.filename and string.match(info.filename, "(%d+)")
  s.num = num and tonumber(num) or nil
  local fm, fmName = getFlightMode()
  s.fm, s.fmName = fm or 0, fmName or ""
  s.txv = getValue("tx-voltage") or 0
  local gs = getGeneralSettings() or {}
  local bmin, bmax = gs.battMin or 6.6, gs.battMax or 8.4
  if bmax <= bmin then bmax = bmin + 1 end
  s.txp = max(0, min(1, (s.txv - bmin) / (bmax - bmin)))
  s.txlow = gs.battWarn and s.txv < gs.battWarn
  s.charging = getChargingState and getChargingState() or 0
  local rssi = getRSSI()
  s.rssi = rssi or 0
  s.linked = s.rssi > 0
  -- RF modules
  local rfOn = false
  for m = 0, 1 do
    local md = model.getModule(m)
    if md and md.Type and md.Type ~= 0 then rfOn = true end
  end
  s.rfOn = rfOn
  s.rxv = s.linked and L.val(L.SENS.rxv) or nil
  s.sig = s.linked and L.val(L.SENS.sig) or nil
  if s.linked and s.sig == nil then s.sig = s.rssi end
  return s
end

-- --------------------------------------------------------------- status bar
-- signal bars (5) at virtual x,y (bottom-left), height h
local function bars(x, y, n, lit)
  for i = 1, n do
    local bh = 3 + i * 2.4
    L.rect(x + (i - 1) * 3.4, y - bh, 2.2, bh, i <= lit and C.WHITE or C.DGREY)
  end
end

function L.battery(x, y, p, charging, low)
  -- body 24x11 + nib
  L.frame(x, y, 24, 11, C.WHITE)
  L.rect(x + 24, y + 3, 2, 5, C.WHITE)
  local fw = floor(20 * p + 0.5)
  if fw > 0 then
    L.rect(x + 2, y + 2, fw, 7, low and C.RED or C.WHITE)
  end
  if charging and charging ~= 0 then
    -- green lightning bolt
    L.tri(x + 13, y + 1, x + 8, y + 6, x + 12, y + 6, C.GREEN)
    L.tri(x + 11, y + 5, x + 16, y + 5, x + 10, y + 10, C.GREEN)
  end
end

-- condensed = true leaves room on the right for a title tab (sub pages)
function L.statusBar(s, locked, condensed)
  L.rect(0, 0, 480, 22, C.BAR)
  local x = 4
  if not s.rfOn then
    L.vtext(x, 11, "RF", BOLD + C.WHITE); x = x + 22
    L.frame(x, 4, 14, 14, C.YELLOW); L.ctext(x, 4, 14, 14, "x", BOLD + C.YELLOW); x = x + 16
    L.rect(x + 1, 4, 2, 9, C.YELLOW); L.rect(x + 1, 15, 2, 3, C.YELLOW); x = x + 6
  elseif not s.linked then
    L.vtext(x, 11, "RX", BOLD + C.WHITE); x = x + 22
    L.frame(x, 4, 14, 14, C.YELLOW); L.ctext(x, 4, 14, 14, "x", BOLD + C.YELLOW); x = x + 16
    L.rect(x + 1, 4, 2, 9, C.YELLOW); L.rect(x + 1, 15, 2, 3, C.YELLOW); x = x + 6
  else
    local lit = 1
    local q = s.sig or s.rssi
    if q >= 90 then lit = 5 elseif q >= 70 then lit = 4 elseif q >= 50 then lit = 3 elseif q >= 30 then lit = 2 end
    bars(x, 18, 5, lit); x = x + 20
  end
  local title = (s.num and (s.num .. ": ") or "") .. s.name
  L.vtext(x + 2, 11, title, BOLD + C.WHITE)
  if not condensed then
    L.cimg(locked and "lock_closed" or "lock_open", 240, 11)
  end
  local rx = condensed and 212 or 352
  -- condition box
  local ctext = "C" .. (s.fm + 1)
  L.frame(rx, 3, 22, 16, C.YELLOW)
  L.ctext(rx, 3, 22, 16, ctext, BOLD + C.YELLOW)
  -- TX battery
  L.vtext(rx + 28, 11, "TX", BOLD + C.WHITE)
  L.battery(rx + 50, 6, s.txp, s.charging, s.txlow)
  if not condensed then
    lcd.drawText(X(477), Y(11), fmt("%.1fV", s.txv), BOLD + C.WHITE + RIGHT + VCENTER)
  end
end

-- ----------------------------------------------------------------- page dots
function L.dots(cx, y, n, active)
  local gap = 18
  local x0 = cx - (n - 1) * gap / 2
  for i = 1, n do
    if i == active then
      L.circle(x0 + (i - 1) * gap, y, 5, C.WHITE)
    else
      L.circle(x0 + (i - 1) * gap, y, 3, C.DOT)
    end
  end
end

-- ------------------------------------------------------------------- trims
-- value -1024..1024; bar rect in virtual coords
function L.trimBar(x, y, w, h, v)
  L.frame(x, y, w, h, C.DGREY)
  v = max(-1024, min(1024, v or 0))
  if w > h then
    local cx = x + w / 2
    L.line(cx, y + 1, cx, y + h - 1, C.DGREY)
    local mx = x + 2 + (w - 4) * (v + 1024) / 2048
    L.rect(mx - 1, y - 2, 2, h + 4, C.TRIM)
  else
    local cy = y + h / 2
    L.line(x + 1, cy, x + w - 1, cy, C.DGREY)
    local my = y + 2 + (h - 4) * (1024 - v) / 2048
    L.rect(x - 2, my - 1, w + 4, 2, C.TRIM)
  end
end

L.TRIMS = { rud = "trim-rud", ele = "trim-ele", thr = "trim-thr", ail = "trim-ail", t5 = "trim-t5", t6 = "trim-t6" }
function L.trim(k)
  return L.val(L.TRIMS[k]) or 0
end

-- ----------------------------------------------------------- touch helpers
-- is the touch inside virtual rect?
function L.hit(ts, x, y, w, h)
  if not ts or not ts.x then return false end
  return ts.x >= X(x) and ts.x < X(x + w) and ts.y >= Y(y) and ts.y < Y(y + h)
end

-- long press tracker: returns "tap", "long" or nil
function L.press(state, event, ts)
  if event == EVT_TOUCH_FIRST then
    state.down = getTime(); state.x = ts and ts.x; state.y = ts and ts.y; state.fired = false
    return nil
  end
  if state.down and not state.fired and (getTime() - state.down) > 90 and event ~= EVT_TOUCH_BREAK then
    if event == EVT_TOUCH_SLIDE or event == 0 or event == nil then
      state.fired = true
      return "long", { x = state.x, y = state.y }
    end
  end
  if event == EVT_TOUCH_BREAK then
    local was = state.down
    state.down = nil
    if was and not state.fired and (getTime() - was) > 90 then
      return "long", { x = state.x, y = state.y }
    end
  end
  if event == EVT_TOUCH_TAP then
    state.down = nil
    if state.fired then state.fired = false; return nil end
    return "tap", ts
  end
  return nil
end

-- toast message
L.toastMsg, L.toastT = nil, 0
function L.toast(msg)
  L.toastMsg, L.toastT = msg, getTime()
end
function L.drawToast()
  if L.toastMsg and getTime() - L.toastT < 150 then
    local w = max(140, floor(L.tsize(L.toastMsg) / sx) + 30)
    L.rrect(240 - w / 2, 214, w, 30, 8, C.PANEL2)
    L.rframe(240 - w / 2, 214, w, 30, 8, C.MINT)
    L.ctext(240 - w / 2, 214, w, 30, L.toastMsg, C.WHITE)
  else
    L.toastMsg = nil
  end
end

-- ---------------------------------------------------- source display names
local stickNames = { "Ail", "Ele", "Thr", "Rud", "S1", "S2", "LS", "RS", "6P" }
function L.sourceName(src, fallback)
  if not src or src == 0 then return fallback or "--" end
  if getSourceName then
    local ok, n = pcall(getSourceName, src)
    if ok and n then return (string.gsub(n, "^[^%w]+", "")) end
  end
  if L.fieldName and L.fieldName[src] then return L.fieldName[src] end
  return fallback or ("Src " .. src)
end

function L.isPercentSource(name)
  if not name then return false end
  if string.match(name, "^CH%d") or string.match(name, "^ch%d") then return true end
  for i = 1, #stickNames do
    if string.lower(name) == string.lower(stickNames[i]) then return true end
  end
  return string.match(name, "^Trim") ~= nil or string.match(name, "^I%d") ~= nil
end

-- ------------------------------------------------------- units / modules
L.UNITS = { [1] = "V", [2] = "A", [3] = "mA", [4] = "kts", [5] = "m/s", [6] = "f/s", [7] = "km/h",
  [8] = "mph", [9] = "m", [10] = "ft", [11] = "\194\176C", [12] = "\194\176F", [13] = "%", [14] = "mAh",
  [15] = "W", [16] = "mW", [17] = "dB", [18] = "rpm", [19] = "g", [20] = "\194\176", [21] = "rad",
  [22] = "ml", [23] = "fOz", [24] = "ml/m", [25] = "Hz", [26] = "ms", [27] = "us", [28] = "km", [29] = "dBm" }

L.MODULES = { [0] = "OFF", "PPM", "XJT", "ISRM", "DSM2", "CRSF / ELRS", "Multi 4-in-1", "R9M", "R9M ACCESS",
  "R9M Lite", "R9M Lite ACCESS", "Ghost", "R9M Lite Pro", "SBUS", "XJT Lite", "FlySky AFHDS2A",
  "FlySky AFHDS3", "Lemon DSMP" }

-- -------------------------------------------------- controls (left) page
local G
function L.geom()
  if not G then G = loadScript("/SCRIPTS/PL18/geom.lua")() end
  return G
end

local function arrowUp(x, y, c) L.tri(x, y - 4, x - 4, y + 2, x + 4, y + 2, c) end
local function arrowDn(x, y, c) L.tri(x, y + 4, x - 4, y - 2, x + 4, y - 2, c) end

-- draws the TX16S silhouette with live control positions
function L.drawControls()
  local g = L.geom()
  L.uniform(g.origin[1], g.origin[2])
  L.img("radio", g.origin[1], g.origin[2])
  -- switches: slot with 3 (or 2) positions, active one lit
  for i = 1, #g.switches do
    local sw = g.switches[i]
    local name, x, y, kind = sw[1], sw[2], sw[3], sw[4]
    local v = L.val({ string.lower(name), name })
    local pos = nil
    if v ~= nil then
      if v < -100 then pos = -1 elseif v > 100 then pos = 1 else pos = 0 end
    end
    local steps = (kind == 3) and { -1, 0, 1 } or { -1, 1 }
    for k = 1, #steps do
      local p = steps[k]
      if pos == p then L.circle(x, y + p * 6, 3, C.MINT) else L.circle(x, y + p * 6, 1.3, C.DGREY) end
    end
    lcd.drawText(X(x), Y(y + 15), L.tr(name), TINSIZE + C.GREY + CENTER + VCENTER)
  end
  -- dials with pointer + value
  for i = 1, #g.pots do
    local p = g.pots[i]
    local v = L.val(p[1])
    if v then
      local a = math.rad(-150 + 300 * (v + 1024) / 2048)
      L.thick(p[2], p[3], p[2] + 6.5 * math.sin(a), p[3] - 6.5 * math.cos(a), max(2, S(2)), C.MINT)
      lcd.drawText(X(p[2]), Y(p[3] - 16), tostring(L.pct(v)), TINSIZE + C.WHITE + CENTER + VCENTER)
    end
  end
  -- 6POS
  local six = L.val("6pos")
  if six then
    local idx = max(0, min(5, floor((six + 1024) * 6 / 2049)))
    local x = g.sixpos[1] + (idx - 2.5) * g.sixpos[3]
    L.rect(x - 3.5, g.sixpos[2] - 2, 7, 4, C.MINT)
  end
  -- gimbals
  for i = 1, #g.gimbals do
    local gm = g.gimbals[i]
    local cx, cy, hs = gm[1], gm[2], gm[3]
    local h = L.val(gm[4]) or 0
    local v = L.val(gm[5]) or 0
    local px = cx + (hs - 5) * h / 1024
    local py = cy - (hs - 5) * v / 1024
    L.line(cx, cy, px, py, C.MINTD)
    L.circle(px, py, 4, C.MINT)
    L.circle(px, py, 1.6, C.BG)
    lcd.drawText(X(cx - hs + 1), Y(cy - hs + 1), tostring(L.pct(v)), TINSIZE + C.GREY)
    lcd.drawText(X(cx + hs - 1), Y(cy + hs - 4), tostring(L.pct(h)), TINSIZE + C.GREY + RIGHT + VCENTER)
  end
  -- trims (T1..T6)
  for i = 1, #g.trims do
    local t = g.trims[i]
    local v = L.val(t[4])
    if v ~= nil then
      local hl = t[5] or 18
      if t[3] == "h" then
        L.rect(t[1] + (hl - 3) * v / 1024 - 1.5, t[2] - 3.5, 3, 7, C.TRIM)
        lcd.drawText(X(t[1]), Y(t[2] + 9), tostring(L.pct(v)), TINSIZE + C.WHITE + CENTER + VCENTER)
      else
        L.rect(t[1] - 3.5, t[2] - (hl - 3) * v / 1024 - 1.5, 7, 3, C.TRIM)
        local tx = (t[1] < 240) and (t[1] - 6) or (t[1] + 6)
        lcd.drawText(X(tx), Y(t[2]), tostring(L.pct(v)), TINSIZE + C.WHITE + VCENTER + ((t[1] < 240) and RIGHT or 0))
      end
    end
  end
  -- side sliders
  for i = 1, #g.sliders do
    local sl = g.sliders[i]
    local v = L.val(sl[3])
    if v then
      local hl = sl[4] or 14
      L.rect(sl[1] - 5, sl[2] - (hl - 2) * v / 1024 - 1.5, 10, 3, C.MINT)
      local tx = (sl[1] < 240) and (sl[1] + 7) or (sl[1] - 7)
      lcd.drawText(X(tx), Y(sl[2] + hl + 5), tostring(L.pct(v)), TINSIZE + C.WHITE + VCENTER + ((sl[1] < 240) and 0 or RIGHT))
    end
  end
  L.uniform(nil, nil)
end

-- PL18-like "speed slash" parallelogram
function L.slash(x, y, w, h, c)
  L.tri(x + 6, y, x + w + 6, y, x, y + h, c)
  L.tri(x + w + 6, y, x + w, y + h, x, y + h, c)
end

-- seven segment display (PL18 timer digits)
-- seven segment glyphs: a b c d e f g
local SEG = {
  ["0"] = "abcdef", ["1"] = "bc", ["2"] = "abged", ["3"] = "abgcd", ["4"] = "fgbc",
  ["5"] = "afgcd", ["6"] = "afgedc", ["7"] = "abc", ["8"] = "abcdefg", ["9"] = "abcdfg",
  ["-"] = "g", [" "] = "",
}

-- outlined (hollow) segment, PL18 style. pixel coordinates.
local function segH(x, y, len, t, c)
  local h = math.floor(t / 2)
  lcd.drawLine(x + h, y - h, x + len - h, y - h, SOLID, c)
  lcd.drawLine(x + h, y + h, x + len - h, y + h, SOLID, c)
  lcd.drawLine(x, y, x + h, y - h, SOLID, c)
  lcd.drawLine(x, y, x + h, y + h, SOLID, c)
  lcd.drawLine(x + len, y, x + len - h, y - h, SOLID, c)
  lcd.drawLine(x + len, y, x + len - h, y + h, SOLID, c)
end
local function segV(x, y, len, t, c)
  local h = math.floor(t / 2)
  lcd.drawLine(x - h, y + h, x - h, y + len - h, SOLID, c)
  lcd.drawLine(x + h, y + h, x + h, y + len - h, SOLID, c)
  lcd.drawLine(x, y, x - h, y + h, SOLID, c)
  lcd.drawLine(x, y, x + h, y + h, SOLID, c)
  lcd.drawLine(x, y + len, x - h, y + len - h, SOLID, c)
  lcd.drawLine(x, y + len, x + h, y + len - h, SOLID, c)
end

-- filled hexagonal segments (large digits) with dim "ghost" segments behind
local function fsegH(x, y, len, t, c)
  local h = math.floor(t / 2)
  lcd.drawFilledRectangle(x + h, y - h, len - 2 * h + 1, 2 * h + 1, c)
  lcd.drawFilledTriangle(x, y, x + h, y - h, x + h, y + h, c)
  lcd.drawFilledTriangle(x + len, y, x + len - h, y - h, x + len - h, y + h, c)
end
local function fsegV(x, y, len, t, c)
  local h = math.floor(t / 2)
  lcd.drawFilledRectangle(x - h, y + h, 2 * h + 1, len - 2 * h + 1, c)
  lcd.drawFilledTriangle(x, y, x - h, y + h, x + h, y + h, c)
  lcd.drawFilledTriangle(x, y + len, x - h, y + len - h, x + h, y + len - h, c)
end
local GHOST = lcd.RGB(22, 36, 34)
local function digit(ch, x, y, w, h, t, c, filled)
  local s = SEG[ch] or ""
  local hh = math.floor(h / 2)
  local g = filled and math.max(2, math.floor(t / 3)) or 1
  local H, V = segH, segV
  if filled then H, V = fsegH, fsegV end
  local function seg(k, f, a, b, l)
    local on = string.find(s, k) ~= nil
    if on or filled then f(a, b, l, t, on and c or GHOST) end
  end
  seg("a", H, x + g, y, w - 2 * g)
  seg("g", H, x + g, y + hh, w - 2 * g)
  seg("d", H, x + g, y + h, w - 2 * g)
  seg("f", V, x, y + g, hh - 2 * g)
  seg("b", V, x + w, y + g, hh - 2 * g)
  seg("e", V, x, y + hh + g, hh - 2 * g)
  seg("c", V, x + w, y + hh + g, hh - 2 * g)
end

-- draw "mm:ss.t" centred in pixel box
function L.sevenSeg(str, bx, by, bw, bh, c, filled)
  local h = math.floor(bh * 0.62)
  local w = math.floor(h * 0.52)
  local t = math.max(5, math.floor(h / 6))
  local gap = math.floor(w * 0.42)
  local colon = math.floor(w * 0.45)
  -- total width
  local tot = 0
  for i = 1, #str do
    local ch = string.sub(str, i, i)
    if ch == ":" or ch == "." then tot = tot + colon else tot = tot + w + gap end
  end
  tot = tot - gap
  local x = bx + math.floor((bw - tot) / 2)
  local y = by + math.floor((bh - h) / 2)
  local r = math.max(2, math.floor(t / 2.2))
  for i = 1, #str do
    local ch = string.sub(str, i, i)
    if ch == ":" then
      local cx = x + math.floor(colon / 2) - math.floor(gap / 3)
      local dr = filled and lcd.drawFilledRectangle or lcd.drawRectangle
      dr(cx - r, y + math.floor(h * 0.28) - r, 2 * r, 2 * r, c)
      dr(cx - r, y + math.floor(h * 0.72) - r, 2 * r, 2 * r, c)
      x = x + colon
    elseif ch == "." then
      local cx = x + math.floor(colon / 2) - math.floor(gap / 3)
      lcd.drawRectangle(cx - r, y + h - 2 * r + math.floor(t / 2), 2 * r, 2 * r, c)
      x = x + colon
    else
      digit(ch, x, y, w, h, t, c, filled)
      x = x + w + gap
    end
  end
end


-- language from System > Language (global cfg "lang", default English)
do
  local f = io.open("/SCRIPTS/PL18/cfg/_radio.txt", "r")
  local d = ""
  if f then
    for _ = 1, 16 do local c = io.read(f, 1024); if not c or #c == 0 then break end; d = d .. c end
    io.close(f)
  end
  L.setLang(string.match(d, "lang=(%a+)") or "en", string.find(d, "plain=1", 1, true) ~= nil)
end

return L
