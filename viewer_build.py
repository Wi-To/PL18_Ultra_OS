"""Builds docs/preview/index.html: an in-browser TX16S MK2 (480x272) preview that runs the
real PL18 Lua code with fengari (Lua 5.3 in JavaScript), a canvas lcd, side buttons, wheel,
switches, sticks and a touch screen.  usage: viewer_build.py [out.html]"""
import base64, json, os, re, sys

ROOT = os.path.dirname(os.path.abspath(__file__))
PKG = os.path.join(ROOT, "pkg")
OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "docs", "preview", "index.html")
FONTS = os.path.join(ROOT, "fonts") if os.path.isdir(os.path.join(ROOT, "fonts")) else "/home/claude/ext/edgetx/radio/src/fonts/Roboto"

files, images = {}, {}
for dp, dn, fn in os.walk(PKG):
    for f in fn:
        full = os.path.join(dp, f)
        rel = "/" + os.path.relpath(full, PKG).replace(os.sep, "/")
        if f.endswith(".lua"):
            files[rel] = open(full, encoding="utf-8").read()
        elif f.endswith(".png") and "/img/800/" not in rel:
            images[rel] = base64.b64encode(open(full, "rb").read()).decode()

# model API mock (EdgeTX-like, in memory); its desktop io/dir glue is replaced by the browser VFS
mock = open(os.path.join(ROOT, "mock_model.lua"), encoding="utf-8").read()
a, b = mock.index("-- EdgeTX-style io"), mock.index("-- swash ring")
mock = mock[:a] + mock[b:]

# voice prompt texts (shown as subtitles instead of playing the WAVs)
voices = {}
vsrc = files.get("/SCRIPTS/PL18/voices.lua", "")
for key, fn, txt in re.findall(r'(\w+)\s*=\s*\{\s*"(\w+)",\s*"([^"]*)"', vsrc):
    voices[key] = txt; voices[fn] = txt; voices["m" + fn[1:]] = txt

font_r = base64.b64encode(open(os.path.join(FONTS, "Roboto-Regular.ttf"), "rb").read()).decode()
font_b = base64.b64encode(open(os.path.join(FONTS, "Roboto-Bold.ttf"), "rb").read()).decode()

PRELUDE = r'''
-- ===== EdgeTX API for the browser preview (lcd, Bitmap, io, model data) =====
local N = __N
local function I(v, what)
  local r = math.tointeger(v)
  if r == nil then error("bad argument " .. (what or "") .. " (number has no integer representation)", 3) end
  return r
end
local function O(v, d) if v == nil then return d end; return I(v) end
LCD_W, LCD_H = 480, 272
SOLID, DOTTED, CENTER, RIGHT, LEFT, VCENTER, SHADOWED, INVERS, BLINK = 0, 0x55, 4, 8, 0, 2, 0x80, 1, 0x1000
BOLD, TINSIZE, SMLSIZE, MIDSIZE, DBLSIZE, XXLSIZE, PREC1, PREC2 = 0x100, 0x200, 0x300, 0x400, 0x500, 0x600, 0x10, 0x20
EVT_TOUCH_FIRST, EVT_TOUCH_BREAK, EVT_TOUCH_SLIDE, EVT_TOUCH_TAP = 0x3001, 0x3002, 0x3003, 0x3004
EVT_VIRTUAL_EXIT, EVT_VIRTUAL_ENTER, EVT_VIRTUAL_NEXT, EVT_VIRTUAL_PREV = 0x1001, 0x1002, 0x1003, 0x1004
EVT_VIRTUAL_NEXT_PAGE, EVT_VIRTUAL_PREV_PAGE, EVT_VIRTUAL_ENTER_LONG, EVT_VIRTUAL_MENU = 0x1005, 0x1006, 0x1007, 0x1008
EVT_EXIT_BREAK, EVT_ENTER_BREAK = 0x1001, 0x1002
VALUE, SOURCE, BOOL, STRING, COLOR, SWITCH, TIMER, CHOICE = 0, 1, 4, 5, 3, 9, 6, 11
COLOR_THEME_PRIMARY1, COLOR_THEME_SECONDARY1 = 0, 0
lcd = {}
function lcd.RGB(r, g, b)
  if g == nil then local v = I(r); r, g, b = (v >> 16) & 255, (v >> 8) & 255, v & 255 end
  r, g, b = I(r), I(g), I(b)
  local c = ((r >> 3) << 11) | ((g >> 2) << 5) | (b >> 3)
  return (c << 16) | 0x8000
end
function lcd.drawFilledRectangle(x, y, w, h, f, op) N.fill(I(x), I(y), I(w), I(h), O(f, 0), O(op, 0)) end
function lcd.drawRectangle(x, y, w, h, f, t) N.rect(I(x), I(y), I(w), I(h), O(f, 0), O(t, 1)) end
function lcd.drawLine(x1, y1, x2, y2, pat, f) I(pat, "pattern"); N.line(I(x1), I(y1), I(x2), I(y2), O(f, 0)) end
function lcd.drawPoint(x, y, f) N.fill(I(x), I(y), 1, 1, O(f, 0), 0) end
function lcd.drawCircle(x, y, r, f) N.circle(I(x), I(y), I(r), O(f, 0), 0) end
function lcd.drawFilledCircle(x, y, r, f) N.circle(I(x), I(y), I(r), O(f, 0), 1) end
function lcd.drawTriangle(a, b, c, d, e, g, f) N.tri(I(a), I(b), I(c), I(d), I(e), I(g), O(f, 0), 0) end
function lcd.drawFilledTriangle(a, b, c, d, e, g, f) N.tri(I(a), I(b), I(c), I(d), I(e), I(g), O(f, 0), 1) end
function lcd.drawArc(x, y, r, a0, a1, f) N.arc(I(x), I(y), I(r) - 1, I(r), I(a0), I(a1), O(f, 0)) end
function lcd.drawAnnulus(x, y, r1, r2, a0, a1, f) N.arc(I(x), I(y), I(r1), I(r2), I(a0), I(a1), O(f, 0)) end
function lcd.drawPie(x, y, r, a0, a1, f) N.arc(I(x), I(y), 0, I(r), I(a0), I(a1), O(f, 0)) end
function lcd.drawText(x, y, s, f) N.text(I(x), I(y), tostring(s), O(f, 0)) end
function lcd.sizeText(s, f) return N.size(tostring(s), O(f, 0)) end
function lcd.clear(f) N.fill(0, 0, 480, 272, O(f, 0), 0) end
function lcd.exitFullScreen() end
function lcd.resetBacklightTimeout() end
local function bmp(id) return setmetatable({}, { __index = function(t, k) if k == "_id" then return id end; error("attempt to index a userdata value", 2) end,
  __newindex = function() error("attempt to index a userdata value", 2) end }) end
function lcd.drawBitmap(b, x, y, scale) if b == nil then return end; N.bdraw(b._id, I(x), I(y), O(scale, 0)) end
Bitmap = {}
function Bitmap.open(p) local id = N.bopen(p); if not id then return nil end; return bmp(id) end
function Bitmap.getSize(b) return N.bsize(b._id) end
function Bitmap.resize(b, w, h) return bmp(N.bresize(b._id, I(w), I(h))) end
io = { open = function(p, m) return N.iopen(p, m or "r") end, read = function(f, n) return N.iread(f, n or 1024) end,
       write = function(f, ...) for _, s in ipairs({ ... }) do N.iwrite(f, tostring(s)) end; return true end,
       close = function(f) return N.iclose(f) end }
function loadScript(p, mode, env)
  local src = N.src(p)
  if not src then return nil, "not found" end
  if env then return load(src, "@" .. p, "t", env) end
  return load(src, "@" .. p, "t")
end
unpack = table.unpack
-- telemetry / radio state (sticks and switches are driven by the page controls)
D = { ids = {}, values = { ["tx-voltage"] = 7.9, RxBt = 7.4, RQly = 100, Tmp1 = 26.7, Alt = 87.0, VSpd = 1.6, GSpd = 54.0,
      Curr = 12.4, Capa = 640, Hdg = 60, Sats = 11, GPS = { lat = 52.2297, lon = 21.0122 } },
      fieldids = { ch3 = 1001, ["tx-voltage"] = 1002, RxBt = 1003, s1 = 1004, s2 = 1005, ls = 1006, rs = 1007, ["6pos"] = 1008,
      rud = 1010, ele = 1011, thr = 1012, ail = 1013, ["trim-rud"] = 1020, ["trim-ele"] = 1021, ["trim-thr"] = 1022, ["trim-ail"] = 1023,
      ["trim-t5"] = 1024, ["trim-t6"] = 1025, RQly = 1030, sa = 1040, sb = 1041, sc = 1042, sd = 1043, se = 1044, sf = 1045, sg = 1046, sh = 1047, gv9 = 1050 },
      sw = { 0, 1, 2, 0, 1, 2, 0, 0 }, outputs = {},
      timers = { { value = 0, start = 0, name = "", mode = 1, switch = 0 }, { value = 300, start = 300, name = "", mode = 1, switch = 0 }, { value = 0 } },
      sensors = { { name = "RxBt", unit = 1, prec = 1 }, { name = "RQly", unit = 13, prec = 0 }, { name = "Tmp1", unit = 11, prec = 1 }, { name = "1RSS", unit = 29, prec = 0 },
        { name = "Alt", unit = 9, prec = 0 }, { name = "VSpd", unit = 5, prec = 1 }, { name = "GSpd", unit = 7, prec = 0 }, { name = "Curr", unit = 2, prec = 1 },
        { name = "Capa", unit = 14, prec = 0 }, { name = "GPS", unit = 0, prec = 0 }, { name = "Hdg", unit = 20, prec = 0 }, { name = "Sats", unit = 0, prec = 0 } } }
local REV = {}
for k, v in pairs(D.fieldids) do REV[v] = k end
function getValue(src)
  if type(src) == "number" then return D.ids[src] or 0 end
  local v = D.values[src]
  if v == nil and D.fieldids[src] then return D.ids[D.fieldids[src]] or 0 end
  return v or 0
end
function getFieldInfo(n) local id = D.fieldids[n]; if id then return { id = id, name = n, desc = n } end end
function getTime() return N.time() end
function getVersion() return "2.12.6", "tx16s", 2, 12, 6, "EdgeTX" end
function getRSSI() return 98, 45, 42 end
function getFlightMode() return 0, "Normal" end
function getGeneralSettings() return { battMin = 6.6, battMax = 8.4, battWarn = 6.8, imperial = 0 } end
function getOutputValue(i) return D.outputs[i] or 0 end
function getChargingState() return 0 end
local LSV = {}
function getLogicalSwitchValue(i) return LSV[i] or false end
function setStickySwitch(i, v) LSV[i] = v; return true end
function getSwitchValue(i)
  if type(i) ~= "number" or i == 0 then return false end
  local neg = i < 0; i = math.abs(i)
  if i <= 24 then local k = (i - 1) // 3 + 1; local p = (i - 1) % 3; local r = D.sw[k] == p; if neg then return not r end; return r end
  return false
end
function getSourceName(i) return REV[i] and string.upper(REV[i]) or ("Src" .. tostring(i)) end
function getTrainerStatus() return 0 end
function playHaptic() N.haptic() end
function playTone(f, d) N.tone(math.floor(f or 1000), math.floor(d or 100)) end
function playFile(f) N.play(tostring(f)) end
function playDuration(s) N.say(tostring(math.floor(s or 0)) .. " s") end
function playNumber(v) N.say(tostring(v)) end
function getAvailableMemory() return 50000 end
function getUsage() return 30 end
function getTouchEnabled() return true end
function getDateTime() return N.date() end
model = {}
function model.getInfo() return { name = "TX16S01", bitmap = "", filename = "model01.yml" } end
function model.getTimer(i) return D.timers[i + 1] end
function model.setTimer(i, t) for k, v in pairs(t) do D.timers[i + 1][k] = v end end
function model.resetTimer(i) D.timers[i + 1].value = D.timers[i + 1].start or 0 end
function model.getModule(i) if i == 0 then return { Type = 6, protocol = 0, rxNumber = 1 } end; return { Type = 0 } end
function model.getOutput(i) return { name = "", min = -1000, max = 1000 } end
function model.getSensor(i) return D.sensors[i + 1] end
function model.getFlightMode(i) return { name = "" } end
MOCK_CFGDIR = ""
function MOCK_LISTDIR(p) return N.list(p) end
'''

RUNTIME = r'''
-- ===== preview runtime: 4 home screens like the TX16S with the PL18 template =====
RT = { cur = 2, s = {} }
function __init()
  local defs = { { "/WIDGETS/PL18Left/main.lua", {} },
    { "/WIDGETS/PL18Main/main.lua", { PlaneArt = 1, ThrCut = 0, IdleUp = 0, Sensor1 = 0, Sensor2 = 0 } },
    { "/WIDGETS/PL18Gauge/main.lua", { Source1 = 0, Source2 = 0, Source3 = 0, Source4 = 0 } },
    { "/WIDGETS/PL18Timer/main.lua", {} } }
  for i, d in ipairs(defs) do
    local w = loadScript(d[1])()
    RT.s[i] = { w = w, inst = w.create({ x = 0, y = 0, w = 480, h = 272 }, d[2]) }
  end
end
function __frame(ev, x, y, sx, sy, dx, dy, swipe)
  local ts = nil
  if ev >= 0x3001 and ev <= 0x3004 then
    ts = { x = x, y = y, startX = sx, startY = sy, slideX = dx, slideY = dy, tapCount = (ev == 0x3004) and 1 or 0 }
    if swipe < 0 then ts.swipeLeft = 1 elseif swipe > 0 then ts.swipeRight = 1 end
  end
  for i, o in ipairs(RT.s) do if i ~= RT.cur and o.w.background then o.w.background(o.inst) end end
  local o = RT.s[RT.cur]
  o.w.refresh(o.inst, ev, ts)
end
function __busy() local o = RT.s[RT.cur]; return o.inst.app ~= nil end
function __screen(i) RT.cur = i end
function __sticks(rud, ele, thr, ail, s1, s2)
  local v = { [1010] = rud, [1011] = ele, [1012] = thr, [1013] = ail, [33] = rud, [34] = ele, [35] = thr, [36] = ail, [1004] = s1, [1005] = s2, [37] = s1, [39] = s2 }
  for k, val in pairs(v) do D.ids[k] = val end
  D.outputs[0], D.outputs[1], D.outputs[2], D.outputs[3] = ail, ele, thr, rud
end
function __extra(ls, rs, six, t1, t2, t3, t4, t5, t6)
  D.ids[1006], D.ids[1007], D.ids[1008] = ls, rs, six
  D.ids[40], D.ids[41], D.ids[38] = ls, rs, six
  D.ids[1023], D.ids[1021], D.ids[1022], D.ids[1020], D.ids[1024], D.ids[1025] = t1, t2, t3, t4, t5, t6
end
function __switch(k, p)
  D.sw[k] = p
  local val = (p == 0) and -1024 or ((p == 1) and 0 or 1024)
  D.ids[1039 + k] = val; D.ids[60 + k] = val
end
function __tele(t)
  D.values.Alt = 87 + 25 * math.sin(t / 900); D.values.VSpd = 1.6 * math.cos(t / 900)
  D.values.RxBt = 7.4 - (t % 60000) / 600000; D.values.Curr = 12.4 + 3 * math.sin(t / 300)
  D.ids[1003] = D.values.RxBt; D.ids[1002] = 7.9; D.ids[1030] = 100
end
'''

html = r'''<!DOCTYPE html>
<html lang="pl"><head><meta charset="UTF-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>PL18 Ultra OS — podgląd TX16S MK2</title>
<meta name="claude:search" content="Interaktywny symulator aparatury RC RadioMaster TX16S MK2 z interfejsem PL18 Ultra OS dla EdgeTX. Można dotykać ekranu, naciskać przyciski boczne, kręcić kółkiem, przełączać przełączniki i ruszać drążkami. Ciemna obudowa aparatury z kolorowym ekranem dotykowym, jak emulator lub podgląd firmware.">
<style>
@font-face{font-family:Rob;src:url(data:font/ttf;base64,__FR__) format("truetype");font-weight:400}
@font-face{font-family:Rob;src:url(data:font/ttf;base64,__FB__) format("truetype");font-weight:700}
:root{--mint:#1de9b6}
*{box-sizing:border-box}
body{margin:0;min-height:100vh;background:radial-gradient(120% 90% at 50% 0%,#1d2a27 0%,#0a100e 70%);color:#dfeee9;font-family:"Segoe UI",system-ui,Arial,sans-serif;display:flex;flex-direction:column;align-items:center}
h1{font-size:18px;font-weight:600;margin:14px 0 2px;letter-spacing:.3px}h1 b{color:var(--mint)}
.sub{font-size:12.5px;color:#8fa9a2;margin-bottom:10px;text-align:center;padding:0 10px}
.radio{position:relative;width:min(98vw,calc(92vh * 420 / 460),980px);aspect-ratio:420/460;margin:4px auto 0;user-select:none;-webkit-user-select:none;touch-action:none}
.radio svg.shell{position:absolute;inset:0;width:100%;height:100%;overflow:visible;filter:drop-shadow(0 22px 30px rgba(0,0,0,.6))}
.ctl{position:absolute;transform:translate(-50%,-50%)}
.bezel{position:absolute;border-radius:6px;background:#020303;padding:.35%;box-shadow:inset 0 0 0 1px #2c3236,0 0 0 2px #0b0d0e}
canvas{width:100%;height:100%;display:block;border-radius:3px;cursor:pointer}
.key{border-radius:3px;background:linear-gradient(#41484d,#272c30);border:1px solid #0a0c0d;box-shadow:inset 0 1px 0 #ffffff26,0 2px 3px #000a;color:#cfd9d5;font-size:clamp(7px,1vw,12px);font-weight:700;display:flex;align-items:center;justify-content:center;cursor:pointer;letter-spacing:.3px}
.key:active,.on{background:linear-gradient(#1a7f66,#0e5a48)!important;color:#fff}
.roller{border-radius:6px;background:repeating-linear-gradient(#5b636a 0 2px,#2a2f33 2px 5px);box-shadow:inset 0 0 0 1px #0a0c0d,inset 3px 0 6px #000a,inset -3px 0 6px #000a,0 2px 4px #000a;cursor:ns-resize}
.roller:active{filter:brightness(1.3)}
.gim{border-radius:50%;background:radial-gradient(circle,#24292c 0 42%,#16191b 43% 62%,#2c3235 63% 66%,#121416 67%);box-shadow:inset 0 2px 6px #000}
.knob{position:absolute;left:50%;top:50%;width:26%;aspect-ratio:1;margin:-13% 0 0 -13%;border-radius:50%;background:radial-gradient(circle at 35% 30%,#d8dee2,#7d878e 45%,#3b4247 75%,#22272a);box-shadow:0 5px 9px #000b,0 0 0 2px #15181a;cursor:grab;touch-action:none}
.knob:after{content:"";position:absolute;inset:22%;border-radius:50%;background:repeating-conic-gradient(#8b959b 0 8deg,#5c656b 8deg 16deg);opacity:.7}
.sw{display:flex;flex-direction:column-reverse;align-items:center;cursor:pointer}
.sw .lab{font-size:clamp(6px,.85vw,10px);font-weight:700;color:#a7b8b2;margin-top:2px}
.sw .base{position:relative;width:100%;aspect-ratio:1;border-radius:50%;background:radial-gradient(circle,#555d62,#1d2124 70%);box-shadow:0 2px 3px #000a}
.sw .lever{position:absolute;left:30%;width:40%;height:120%;border-radius:40% 40% 20% 20%;background:linear-gradient(90deg,#8c969c,#e4e9ec 45%,#7a838a);box-shadow:0 2px 3px #0009;transition:top .12s,height .12s}
.pot{border-radius:50%;background:repeating-conic-gradient(#646d73 0 6deg,#30363a 6deg 12deg);box-shadow:0 3px 5px #000b,inset 0 0 0 2px #1a1d1f;cursor:ns-resize}
.pot i{position:absolute;left:47%;top:6%;width:6%;height:30%;background:#e9eef0;border-radius:2px}
.six{border-radius:3px;background:linear-gradient(#3b4247,#24292d);box-shadow:inset 0 1px 0 #fff2,0 1px 2px #000a;cursor:pointer}
.six.on{background:linear-gradient(#22d3a4,#0e8f70)!important;box-shadow:0 0 8px #1de9b6}
.trim{border-radius:4px;background:linear-gradient(#3b4247,#202427);box-shadow:inset 0 1px 0 #fff2,0 1px 2px #000a;cursor:pointer}
.slide{border-radius:4px;background:#0b0d0e;box-shadow:inset 0 0 0 1px #30373b}
.slide b{position:absolute;left:-40%;width:180%;height:18%;border-radius:3px;background:linear-gradient(#cfd6da,#6f787e);box-shadow:0 2px 3px #000a;cursor:ns-resize}
.pwr{border-radius:50%;background:radial-gradient(circle at 40% 35%,#4a5258,#1c2023);box-shadow:0 2px 4px #000a,inset 0 0 0 1px #0a0c0d;display:flex;align-items:center;justify-content:center;color:#1de9b6;font-size:clamp(8px,1.2vw,14px);cursor:pointer}
#toast{position:fixed;left:50%;bottom:20px;transform:translateX(-50%);background:#0e2a22;border:1px solid var(--mint);color:#eafff8;padding:8px 16px;border-radius:20px;font-size:14px;opacity:0;transition:opacity .25s;pointer-events:none;max-width:90vw;text-align:center}
#toast.show{opacity:1}
.bar{display:flex;gap:10px;flex-wrap:wrap;justify-content:center;align-items:center;margin:12px 0 4px;font-size:13px}
.bar select,.bar button{background:#14201c;color:#dfeee9;border:1px solid #2d4a41;border-radius:8px;padding:5px 10px;font:inherit;cursor:pointer}
.help{max-width:900px;font-size:12.5px;color:#8fa9a2;line-height:1.55;padding:0 14px 22px;text-align:center}
.help b{color:#cfe9e1}
#err{position:fixed;top:10px;left:50%;transform:translateX(-50%);background:#3a0d10;border:1px solid #ff5c5c;color:#ffd6d6;padding:8px 14px;border-radius:10px;font:12px monospace;display:none;max-width:92vw;white-space:pre-wrap;z-index:9}
.shake{animation:sh .18s}@keyframes sh{25%{transform:translateX(-2px)}75%{transform:translateX(2px)}}
</style></head><body>
<h1>PL18 <b>Ultra OS</b> — podgląd RadioMaster TX16S MK2</h1>
<div class="sub">Działa prawdziwy kod PL18 (Lua) w przeglądarce: dotykaj ekranu, używaj przycisków, kółka, przełączników i drążków.</div>
<div class="radio" id="radio"><svg class="shell" id="shell" viewBox="300 60 420 460"></svg><div class="bezel" id="bezel"><canvas id="lcd" width="960" height="544"></canvas></div></div>
<div class="bar">
  <label>Język interfejsu <select id="lang"><option value="pl">Polski</option><option value="en">English</option><option value="de">Deutsch</option></select></label>
  <label>Ekran <select id="scr"><option value="1">1 Aparatura</option><option value="2" selected>2 Główny</option><option value="3">3 Wskaźniki</option><option value="4">4 Timery</option></select></label>
  <button id="reset">Wyczyść ustawienia podglądu</button>
</div>
<div class="help"><b>Ekran:</b> dotknij / przeciągnij myszką lub palcem. Przyciski jak w TX16S MKII: po lewej <b>SYS, RTN, PAGE&gt;, PAGE&lt;, TELE</b>, po prawej <b>MDL</b> i <b>kółko</b> (przeciągnij lub kręć kółkiem myszy, kliknięcie = ENTER, przytrzymanie = długi ENTER; klawiatura: strzałki, Enter, Esc, PageUp/PageDown). <b>SA–SH</b> – kliknij, aby przełączyć. <b>S1/S2, LS/RS</b> – przeciągnij. <b>6POS</b> i <b>trymery T1–T6</b> – klikaj. <b>Drążki</b> – przeciągnij (lewy: gaz/ster kierunku, prawy: lotki/wysokość). SYS / MDL / TELE otwierają menu EdgeTX, których podgląd nie zawiera. Komunikaty głosowe są pokazywane jako napisy. Ustawienia zapisują się w tej przeglądarce.</div>
<div id="toast"></div><div id="err"></div>
<script src="https://cdn.jsdelivr.net/npm/fengari-web@0.1.4/dist/fengari-web.js"></script>
<script>
const FILES = __FILES__;
const IMAGES = __IMAGES__;
const VOICE = __VOICE__;
const PRELUDE = __PRELUDE__;
const MOCK = __MOCK__;
const RUNTIME = __RUNTIME__;
</script>
<script>
(async function(){
const {lua, lauxlib, lualib, to_luastring, to_jsstring} = fengari;
const S = 2;                       // canvas super-sampling
const cv = document.getElementById('lcd'), g = cv.getContext('2d');
g.setTransform(S,0,0,S,0,0);
const errBox = document.getElementById('err');
function showErr(m){ errBox.textContent = m; errBox.style.display='block'; console.error(m); }
const toastEl = document.getElementById('toast'); let toastT=0;
function toast(m){ toastEl.textContent = m; toastEl.classList.add('show'); clearTimeout(toastT); toastT = setTimeout(()=>toastEl.classList.remove('show'), 2200); }
// ---------- fonts / images
await document.fonts.load('16px Rob'); await document.fonts.load('bold 16px Rob');
const FPX = [16,16,9,13,24,32,64], FBOLD = {1:1,5:1,6:1};
const imgs = {}; const bitmaps = [null];
await Promise.all(Object.keys(IMAGES).map(p => new Promise(res => { const im = new Image(); im.onload = () => { imgs[p] = im; res(); }; im.onerror = res; im.src = 'data:image/png;base64,' + IMAGES[p]; })));
// ---------- VFS (persisted)
let VFS = {}; try { VFS = JSON.parse(localStorage.getItem('pl18vfs') || '{}'); } catch(e) {}
let lang = (VFS['/SCRIPTS/PL18/cfg/_radio.txt'] || '').match(/lang=(\w+)/); lang = lang ? lang[1] : null;
if (!lang) { VFS['/SCRIPTS/PL18/cfg/_radio.txt'] = (VFS['/SCRIPTS/PL18/cfg/_radio.txt'] || '') + 'lang=pl\n'; lang = 'pl'; }
document.getElementById('lang').value = lang;
let saveT = 0; function persist(){ clearTimeout(saveT); saveT = setTimeout(()=>{ try { localStorage.setItem('pl18vfs', JSON.stringify(VFS)); } catch(e) {} }, 300); }
const handles = {}; let hid = 1;
// ---------- colour / text helpers
function col(f){ f = f >>> 0; if (f & 0x8000) { const c = (f >>> 16) & 0xFFFF; const r=(c>>11)&31, gg=(c>>5)&63, b=c&31; return 'rgb('+(r*255/31|0)+','+(gg*255/63|0)+','+(b*255/31|0)+')'; } return '#000'; }
function font(f){ const i = (f & 0x0F00) >> 8; const px = FPX[i] || 16; g.font = (FBOLD[i] ? 'bold ' : '') + px + 'px Rob'; return px; }
const js = s => to_jsstring(s, undefined, undefined, true);
const I = n => lauxlib.luaL_checkinteger(L, n);
function audio(){ if (!audio.c) try { audio.c = new (window.AudioContext||window.webkitAudioContext)(); } catch(e) {} return audio.c; }
let toneAt = 0;
function beep(f, d){ const c = audio(); if (!c) return; const t = Math.max(c.currentTime, toneAt); const o = c.createOscillator(), v = c.createGain(); o.type='square'; o.frequency.value=f; v.gain.setValueAtTime(0.06,t); v.gain.exponentialRampToValueAtTime(0.0005,t+d/1000); o.connect(v); v.connect(c.destination); o.start(t); o.stop(t+d/1000); toneAt = t + d/1000 + 0.02; }
// ---------- natives
const N = {
  fill(){ const x=I(1),y=I(2),w=I(3),h=I(4),f=I(5),op=I(6); if (w<=0||h<=0) return 0; g.globalAlpha = 1 - (op & 15) / 15 * 0.94; g.fillStyle = col(f); g.fillRect(x,y,w,h); g.globalAlpha = 1; return 0; },
  rect(){ const x=I(1),y=I(2),w=I(3),h=I(4),f=I(5),t=I(6); g.strokeStyle = col(f); g.lineWidth = 1; for (let i=0;i<t;i++) g.strokeRect(x+i+.5,y+i+.5,w-1-2*i,h-1-2*i); return 0; },
  line(){ const a=I(1),b=I(2),c=I(3),d=I(4),f=I(5); g.strokeStyle = col(f); g.lineWidth = 1; g.beginPath(); g.moveTo(a+.5,b+.5); g.lineTo(c+.5,d+.5); g.stroke(); return 0; },
  circle(){ const x=I(1),y=I(2),r=I(3),f=I(4),fill=I(5); g.beginPath(); g.arc(x+.5,y+.5,r,0,Math.PI*2); if (fill) { g.fillStyle=col(f); g.fill(); } else { g.strokeStyle=col(f); g.lineWidth=1; g.stroke(); } return 0; },
  tri(){ const p=[I(1),I(2),I(3),I(4),I(5),I(6)], f=I(7), fill=I(8); g.beginPath(); g.moveTo(p[0]+.5,p[1]+.5); g.lineTo(p[2]+.5,p[3]+.5); g.lineTo(p[4]+.5,p[5]+.5); g.closePath(); if (fill) { g.fillStyle=col(f); g.fill(); } else { g.strokeStyle=col(f); g.stroke(); } return 0; },
  arc(){ const x=I(1)+.5,y=I(2)+.5,r1=I(3),r2=I(4); let a0=I(5),a1=I(6); const f=I(7); if (a1===a0) a1++; const s=(a0-90)*Math.PI/180, e=(a1-90)*Math.PI/180;
    g.fillStyle=col(f); g.beginPath(); g.arc(x,y,r2,s,e); if (r1>0) g.arc(x,y,r1,e,s,true); else g.lineTo(x,y); g.closePath(); g.fill(); return 0; },
  text(){ let x=I(1),y=I(2); const s=js(lauxlib.luaL_checkstring(L,3)), f=I(4); const px=font(f); const w=g.measureText(s).width, h=Math.floor(px*1.18+.5);
    if (f & 4) x -= Math.floor(w/2); else if (f & 8) x -= w; if (f & 2) y -= Math.floor(h/2);
    g.textBaseline='top'; if (f & 0x80) { g.fillStyle='#000'; g.fillText(s,x+1,y+1+px*.08); } g.fillStyle=col(f); g.fillText(s,x,y+px*.08); return 0; },
  size(){ const s=js(lauxlib.luaL_checkstring(L,1)), f=I(2); const px=font(f); lua.lua_pushinteger(L, Math.floor(g.measureText(s).width)); lua.lua_pushinteger(L, Math.floor(px*1.18+.5)); return 2; },
  bopen(){ let p=js(lauxlib.luaL_checkstring(L,1)); const im = imgs[p]; if (!im) { lua.lua_pushnil(L); return 1; } bitmaps.push(im); lua.lua_pushinteger(L, bitmaps.length-1); return 1; },
  bsize(){ const im=bitmaps[I(1)]; lua.lua_pushinteger(L, im.width); lua.lua_pushinteger(L, im.height); return 2; },
  bresize(){ const im=bitmaps[I(1)], w=I(2), h=I(3); const c=document.createElement('canvas'); c.width=Math.max(1,w); c.height=Math.max(1,h); const x=c.getContext('2d'); x.imageSmoothingQuality='high'; x.drawImage(im,0,0,c.width,c.height); bitmaps.push(c); lua.lua_pushinteger(L, bitmaps.length-1); return 1; },
  bdraw(){ const im=bitmaps[I(1)], x=I(2), y=I(3), sc=I(4); if (!im) return 0; if (sc) g.drawImage(im,x,y,Math.max(1,im.width*sc/100|0),Math.max(1,im.height*sc/100|0)); else g.drawImage(im,x,y); return 0; },
  time(){ lua.lua_pushinteger(L, Math.floor(performance.now()/10)); return 1; },
  tone(){ beep(I(1), I(2)); return 0; },
  haptic(){ const r=document.getElementById('radio'); r.classList.remove('shake'); void r.offsetWidth; r.classList.add('shake'); return 0; },
  play(){ const f=js(lauxlib.luaL_checkstring(L,1)); const k=f.replace(/^.*\//,'').replace(/\.wav$/,''); if (VOICE[k]) toast('🔊 ' + VOICE[k]); else beep(1200, 30); return 0; },
  say(){ toast('🔊 ' + js(lauxlib.luaL_checkstring(L,1))); return 0; },
  date(){ const d=new Date(); lua.lua_createtable(L,0,6); for (const [k,v] of [['year',d.getFullYear()],['mon',d.getMonth()+1],['day',d.getDate()],['hour',d.getHours()],['min',d.getMinutes()],['sec',d.getSeconds()]]) { lua.lua_pushinteger(L,v); lua.lua_setfield(L,-2,to_luastring(k)); } return 1; },
  src(){ const p=js(lauxlib.luaL_checkstring(L,1)); const s=FILES[p]; if (s===undefined) lua.lua_pushnil(L); else lua.lua_pushstring(L, to_luastring(s)); return 1; },
  iopen(){ const p=js(lauxlib.luaL_checkstring(L,1)), m=js(lauxlib.luaL_checkstring(L,2)); const w=m.indexOf('w')>=0, a=m.indexOf('a')>=0;
    if (!w && !a && VFS[p]===undefined) { lua.lua_pushnil(L); return 1; } if (w) VFS[p]=''; if (a && VFS[p]===undefined) VFS[p]='';
    handles[hid]={p:p,pos:0,w:w||a}; lua.lua_pushinteger(L, hid++); return 1; },
  iread(){ const h=handles[I(1)], n=I(2); if (!h) { lua.lua_pushstring(L, to_luastring('')); return 1; } const d=VFS[h.p]||''; const s=d.substr(h.pos,n); h.pos+=s.length;
    const b=new Uint8Array(s.length); for (let i=0;i<s.length;i++) b[i]=s.charCodeAt(i)&255; lua.lua_pushstring(L,b); return 1; },
  iwrite(){ const h=handles[I(1)]; const b=lauxlib.luaL_checklstring(L,2); if (!h||!h.w) return 0; let s=''; for (let i=0;i<b.length;i++) s+=String.fromCharCode(b[i]); VFS[h.p]=(VFS[h.p]||'')+s; persist(); return 0; },
  iclose(){ delete handles[I(1)]; return 0; },
  list(){ const p=js(lauxlib.luaL_checkstring(L,1)); const pre = (p==='' ? '/SCRIPTS/PL18/cfg' : (p.charAt(0)==='/' ? p : '/SCRIPTS/PL18/cfg/' + p)).replace(/\/?$/,'/');
    const names = Object.keys(VFS).filter(k => k.indexOf(pre)===0 && k.slice(pre.length).indexOf('/')<0).map(k => k.slice(pre.length)).sort();
    lua.lua_createtable(L,names.length,0); names.forEach((n,i)=>{ lua.lua_pushstring(L,to_luastring(n)); lua.lua_rawseti(L,-2,i+1); }); return 1; },
};
// ---------- Lua state
const L = lauxlib.luaL_newstate(); lualib.luaL_openlibs(L);
lua.lua_createtable(L,0,0);
for (const k in N) { const fn = N[k]; lua.lua_pushjsfunction(L, function(LL){ return fn(); }); lua.lua_setfield(L,-2,to_luastring(k)); }
lua.lua_setglobal(L, to_luastring('__N'));
function run(code, name){ if (lauxlib.luaL_loadbuffer(L, to_luastring(code), null, to_luastring(name)) !== 0 || lua.lua_pcall(L,0,0,0) !== 0) { const m=js(lua.lua_tostring(L,-1)); lua.lua_pop(L,1); throw new Error(m); } }
let traceback = null;
function call(fn, nargs, nres){ // fn and args already on stack (fn below args)
  if (lua.lua_pcall(L, nargs, nres, 0) !== 0) { const m = js(lua.lua_tostring(L,-1)); lua.lua_pop(L,1); return m; } return null; }
function callG(name, args, nres){ lua.lua_getglobal(L, to_luastring(name)); for (const a of args) { if (typeof a === 'number') { if (Number.isInteger(a)) lua.lua_pushinteger(L,a); else lua.lua_pushnumber(L,a); } else lua.lua_pushnil(L); } return call(null, args.length, nres||0); }
try { run(PRELUDE,'=prelude'); run(MOCK,'=mock_model'); run(RUNTIME,'=runtime'); } catch(e) { showErr('Start: ' + e.message); return; }
let e0 = callG('__init', []); if (e0) { showErr('Lua: ' + e0); }
// ---------- input
const Q = []; let tp = null;
function lcdPos(ev){ const r=cv.getBoundingClientRect(); return [Math.max(0,Math.min(479,Math.round((ev.clientX-r.left)/r.width*480))), Math.max(0,Math.min(271,Math.round((ev.clientY-r.top)/r.height*272)))]; }
let screen = 2;
function setScreen(i){ screen = Math.max(1,Math.min(4,i)); callG('__screen',[screen]); document.getElementById('scr').value = String(screen); }
cv.addEventListener('pointerdown', ev => { cv.setPointerCapture(ev.pointerId); audio(); const [x,y]=lcdPos(ev); tp={sx:x,sy:y,lx:x,ly:y,t:performance.now(),moved:false}; Q.push([0x3001,x,y,x,y,0,0,0]); });
cv.addEventListener('pointermove', ev => { if (!tp) return; const [x,y]=lcdPos(ev); const dx=x-tp.lx, dy=y-tp.ly; if (!dx && !dy) return; if (Math.abs(x-tp.sx)+Math.abs(y-tp.sy)>6) tp.moved=true; tp.lx=x; tp.ly=y; Q.push([0x3003,x,y,tp.sx,tp.sy,dx,dy,0]); });
cv.addEventListener('pointerup', ev => { if (!tp) return; const [x,y]=lcdPos(ev); const dx=x-tp.sx, dy=y-tp.sy; let sw=0;
  if (Math.abs(dx)>60 && Math.abs(dx)>2*Math.abs(dy)) sw = dx<0 ? -1 : 1;
  if (!tp.moved && performance.now()-tp.t < 600) Q.push([0x3004,x,y,tp.sx,tp.sy,0,0,0]);
  Q.push([0x3002,x,y,tp.sx,tp.sy,0,0,sw]);
  if (sw && !busy()) setScreen(screen - sw);
  tp=null; });
function busy(){ lua.lua_getglobal(L, to_luastring('__busy')); if (lua.lua_pcall(L,0,1,0)!==0) { lua.lua_pop(L,1); return false; } const b=lua.lua_toboolean(L,-1); lua.lua_pop(L,1); return b; }
const KEYS = { rtn:0x1001, enter:0x1002, next:0x1003, prev:0x1004, pgr:0x1005, pgl:0x1006, long:0x1007 };
function key(k){ audio();
  if (k==='sys'||k==='mdl'||k==='tele') { toast(k.toUpperCase()+': menu EdgeTX – poza podglądem PL18'); return; }
  if ((k==='pgr'||k==='pgl') && !busy() ) { setScreen(screen + (k==='pgr'?1:-1)); return; }
  Q.push([KEYS[k],0,0,0,0,0,0,0]); }
// ---------- radio body (TX16S MKII layout, Quick Start Guide; units = radio 288 x 229)
const RAD = document.getElementById('radio'), SH = document.getElementById('shell');
SH.innerHTML = `<defs>
 <linearGradient id="gb" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#3b4247"/><stop offset=".45" stop-color="#262a2e"/><stop offset="1" stop-color="#16191b"/></linearGradient>
 <linearGradient id="gs" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#0f1112"/><stop offset=".5" stop-color="#2b3035"/><stop offset="1" stop-color="#0f1112"/></linearGradient>
 <pattern id="tx" width="3" height="3" patternUnits="userSpaceOnUse"><rect width="3" height="3" fill="#1a1d20"/><circle cx="1.5" cy="1.5" r=".7" fill="#2b3034"/></pattern>
 <radialGradient id="gw" cx=".5" cy=".45" r=".6"><stop offset="0" stop-color="#2a2f33"/><stop offset=".8" stop-color="#16191b"/><stop offset="1" stop-color="#0c0d0e"/></radialGradient></defs>
 <line x1="515" y1="62" x2="515" y2="120" stroke="#2f3539" stroke-width="9" stroke-linecap="round"/><line x1="513" y1="64" x2="513" y2="118" stroke="#4b5459" stroke-width="2" stroke-linecap="round"/>
 <rect x="507" y="112" width="16" height="30" rx="3" fill="#1d2023"/>
 <path d="M398 196 L398 140 Q398 124 414 124 L616 124 Q632 124 632 140 L632 196" fill="none" stroke="#24282b" stroke-width="13" stroke-linejoin="round"/>
 <path d="M398 196 L398 140 Q398 124 414 124 L616 124 Q632 124 632 140 L632 196" fill="none" stroke="#3f464b" stroke-width="3" stroke-linejoin="round" transform="translate(0,-4)"/>
 <path d="M340 186 Q332 186 328 194 L318 214 Q316 220 316 230 L316 480 Q316 506 342 506 L680 506 Q706 506 706 480 L706 230 Q706 220 704 214 L694 194 Q690 186 682 186 L600 186 Q596 186 594 180 L590 158 Q588 150 580 150 L450 150 Q442 150 440 158 L436 180 Q434 186 430 186 Z" fill="url(#gb)" stroke="#0b0c0d" stroke-width="1.4"/>
 <path d="M316 300 L316 480 Q316 506 342 506 L352 506 L340 470 L334 300 Z" fill="url(#tx)"/>
 <path d="M706 300 L706 480 Q706 506 680 506 L670 506 L682 470 L688 300 Z" fill="url(#tx)"/>
 <path d="M342 236 Q512 222 680 236" fill="none" stroke="#4a5257" stroke-width=".8" opacity=".6"/>
 <circle cx="398" cy="282" r="54" fill="url(#gw)" stroke="#0a0b0c" stroke-width="1.5"/>
 <circle cx="612" cy="282" r="54" fill="url(#gw)" stroke="#0a0b0c" stroke-width="1.5"/>
 <g stroke="#3a4146" stroke-width=".8" opacity=".8"><line x1="398" y1="234" x2="398" y2="330"/><line x1="350" y1="282" x2="446" y2="282"/><line x1="612" y1="234" x2="612" y2="330"/><line x1="564" y1="282" x2="660" y2="282"/></g>
 <rect x="480" y="236" width="60" height="24" rx="4" fill="url(#tx)" stroke="#0d0f10"/>
 <text x="510" y="253.5" text-anchor="middle" font-family="Arial" font-weight="900" font-style="italic" font-size="15" fill="#c5cfcb">TX16S</text>
 <rect x="478" y="276" width="64" height="20" rx="4" fill="#1b1e21" stroke="#0d0f10"/>
 <text x="510" y="310" text-anchor="middle" font-family="Arial" font-weight="700" font-size="6.5" fill="#8a9893" letter-spacing="1">POWER</text>
 <rect x="490" y="318" width="40" height="40" rx="8" fill="#1d2124" stroke="#0b0c0d"/><circle cx="510" cy="338" r="9" fill="#0d0f10" stroke="#3b4247" stroke-width="2"/>
 <circle cx="436" cy="320" r="2" fill="#1de9b6" opacity=".9"/>
 <rect x="394" y="374" width="232" height="132" rx="8" fill="#121416" stroke="#0a0b0c"/>
 <rect x="342" y="396" width="52" height="102" rx="6" fill="#121416" stroke="#0a0b0c" opacity=".8"/>
 <text x="512" y="517" text-anchor="middle" font-family="Arial" font-weight="700" font-size="7" fill="#5c6a65" letter-spacing="3">RADIOMASTER</text>`;
const X0 = 300, Y0 = 60, WW = 420, HH = 460;
const C = (x, y, w, h, el) => { el.style.left = ((x - X0) / WW * 100) + '%'; el.style.top = ((y - Y0) / HH * 100) + '%'; if (w) el.style.width = (w / WW * 100) + '%'; if (h) el.style.height = (h / HH * 100) + '%'; RAD.appendChild(el); return el; };
const mk = (cls, html) => { const d = document.createElement('div'); d.className = 'ctl ' + cls; if (html) d.innerHTML = html; return d; };
const bz = document.getElementById('bezel'); bz.style.left = ((400 - X0) / WW * 100) + '%'; bz.style.top = ((380 - Y0) / HH * 100) + '%'; bz.style.width = (218 / WW * 100) + '%'; bz.style.height = (122 / HH * 100) + '%';
// keys: SYS above the left column, RTN / PAGE> / PAGE< / TELE stacked, MDL top-right, roller beside the screen
{ const b = C(372, 378, 44, 15, mk('key', 'SYS')); b.dataset.k = 'sys'; b.addEventListener('pointerdown', () => key('sys')); }
[['RTN','rtn',409],['PAGE>','pgr',433],['PAGE<','pgl',457],['TELE','tele',481]].forEach(([t,k,y]) => { const b = C(368, y, 34, 15, mk('key', t)); b.dataset.k = k; b.addEventListener('pointerdown', () => key(k)); });
{ const b = C(650, 378, 44, 15, mk('key', 'MDL')); b.dataset.k = 'mdl'; b.addEventListener('pointerdown', () => key('mdl')); }
const roll = C(643, 441, 26, 74, mk('roller'));
let rAcc = 0, rDrag = null, rT = 0, rLong = false, rMoved = false, rOff = 0;
roll.addEventListener('wheel', ev => { ev.preventDefault(); rAcc += ev.deltaY; while (Math.abs(rAcc) >= 40) { const d = rAcc > 0 ? 1 : -1; key(d > 0 ? 'next' : 'prev'); rAcc -= d * 40; rOff += d * 2; roll.style.backgroundPositionY = rOff + 'px'; } }, {passive:false});
roll.addEventListener('pointerdown', ev => { roll.setPointerCapture(ev.pointerId); rDrag = ev.clientY; rMoved = false; rLong = false; rT = setTimeout(() => { if (!rMoved) { rLong = true; key('long'); } }, 700); });
roll.addEventListener('pointermove', ev => { if (rDrag === null) return; const d = ev.clientY - rDrag; if (Math.abs(d) >= 12) { rMoved = true; clearTimeout(rT); key(d > 0 ? 'next' : 'prev'); rDrag = ev.clientY; rOff += d > 0 ? 3 : -3; roll.style.backgroundPositionY = rOff + 'px'; } });
roll.addEventListener('pointerup', () => { clearTimeout(rT); if (!rMoved && !rLong) key('enter'); rDrag = null; });
roll.title = 'Kółko: przeciągnij / kręć, kliknij = ENTER, przytrzymaj = długi ENTER';
C(510, 286, 14, 14, mk('pwr', '⏻')).addEventListener('pointerdown', () => toast('Zasilanie – w podglądzie zawsze włączone'));
// switches (shoulders SF SE / SH SG, front SB SA / SC SD) and their positions
const SWL = [['SF',334,174,2],['SE',354,178,3],['SB',402,198,3],['SA',372,206,3],['SH',688,174,2],['SG',668,178,3],['SC',612,198,3],['SD',644,206,3]];
const swIdx = {SA:1,SB:2,SC:3,SD:4,SE:5,SF:6,SG:7,SH:8};
const swPos = {SA:0,SB:1,SC:2,SD:0,SE:1,SF:2,SG:0,SH:0};
SWL.forEach(([n,x,y,np]) => { const d = C(x, y, 15, 0, mk('sw', '<div class="lab">'+n+'</div><div class="base"><div class="lever"></div></div>')); const lv = d.querySelector('.lever');
  const show = () => { const p = swPos[n]; const t = np === 2 ? (p ? 1 : -1) : p - 1; lv.style.top = (t < 0 ? -95 : (t > 0 ? -25 : -60)) + '%'; lv.style.height = (t === 0 ? 110 : 125) + '%'; };
  d.addEventListener('pointerdown', () => { if (n === 'SH') swPos[n] = 2; else swPos[n] = np === 2 ? (swPos[n] ? 0 : 2) : (swPos[n] + 1) % 3; show(); callG('__switch', [swIdx[n], swPos[n]]); });
  if (n === 'SH') { const up = () => { swPos[n] = 0; show(); callG('__switch', [swIdx[n], 0]); }; d.addEventListener('pointerup', up); d.addEventListener('pointerleave', () => { if (swPos[n]) up(); }); }
  show(); callG('__switch', [swIdx[n], swPos[n]]); });
// S1 / S2 dials
const pots = {S1:0, S2:0}, sl = {LS:0, RS:0}, trims = [0,0,0,0,0,0];
[['S1',466,178],['S2',549,178]].forEach(([n,x,y]) => { const p = C(x, y, 28, 0, mk('pot', '<i></i>')); p.style.aspectRatio = '1';
  let st = null; const draw = () => p.style.transform = 'translate(-50%,-50%) rotate(' + (pots[n] / 1024 * 145) + 'deg)';
  p.addEventListener('pointerdown', ev => { p.setPointerCapture(ev.pointerId); st = {y:ev.clientY, v:pots[n]}; });
  p.addEventListener('pointermove', ev => { if (!st) return; pots[n] = Math.max(-1024, Math.min(1024, st.v + (st.y - ev.clientY) * 12)); draw(); sticks(); });
  p.addEventListener('pointerup', () => st = null); p.title = n + ': przeciągnij w górę / w dół'; draw(); });
// 6-position buttons
const six = []; let sixSel = 2;
for (let i = 0; i < 6; i++) { const b = C(i < 3 ? 456 + i * 19 : 526 + (i - 3) * 19, 216, 14, 7, mk('six')); six.push(b); b.title = '6POS ' + (i + 1);
  b.addEventListener('pointerdown', () => { sixSel = i; six.forEach((e, j) => e.classList.toggle('on', j === i)); sticks(); }); }
six[sixSel].classList.add('on');
// side sliders LS / RS
[['LS',314,232],['RS',708,232]].forEach(([n,x,y]) => { const s = C(x, y, 6, 40, mk('slide', '<b></b>')); const k = s.querySelector('b'); let st = null;
  const draw = () => k.style.top = (41 - sl[n] / 1024 * 41) + '%';
  k.addEventListener('pointerdown', ev => { k.setPointerCapture(ev.pointerId); st = {y:ev.clientY, v:sl[n]}; });
  k.addEventListener('pointermove', ev => { if (!st) return; sl[n] = Math.max(-1024, Math.min(1024, st.v - (ev.clientY - st.y) * 20)); draw(); sticks(); });
  k.addEventListener('pointerup', () => st = null); draw(); });
// trims T1..T6 (rockers; click the end to move)
[[420,352,'h',3],[468,322,'v',1],[598,352,'h',0],[552,322,'v',2],[468,255,'v',4],[552,255,'v',5]].forEach(([x,y,o,ti]) => {
  const t = C(x, y, o === 'h' ? 30 : 7, o === 'h' ? 9 : 26, mk('trim')); t.title = 'T' + (ti + 1) + ': kliknij koniec, aby trymować';
  t.addEventListener('pointerdown', ev => { const r = t.getBoundingClientRect(); const d = o === 'h' ? (ev.clientX > r.left + r.width / 2 ? 1 : -1) : (ev.clientY < r.top + r.height / 2 ? 1 : -1);
    trims[ti] = Math.max(-1000, Math.min(1000, trims[ti] + d * 16)); beep(trims[ti] === 0 ? 1600 : 900, 25); sticks(); }); });
// gimbals (mode 2: left = throttle (no spring) + rudder, right = aileron + elevator)
const stk = {L:{x:0,y:1024}, R:{x:0,y:0}};
function sticks(){ callG('__sticks',[stk.L.x|0, -stk.R.y|0, -stk.L.y|0, stk.R.x|0, pots.S1|0, pots.S2|0]);
  callG('__extra',[sl.LS|0, sl.RS|0, (sixSel * 2048 / 5 - 1024)|0, trims[0], trims[1], trims[2], trims[3], trims[4], trims[5]]); }
[['L',398,282],['R',612,282]].forEach(([s,x,y]) => { const g = C(x, y, 96, 96, mk('gim', '<div class="knob"></div>')); const k = g.querySelector('.knob'); let drag = false;
  const place = () => k.style.transform = 'translate(' + (stk[s].x / 1024 * 120) + '%,' + (stk[s].y / 1024 * 120) + '%)';
  k.addEventListener('pointerdown', ev => { drag = true; k.setPointerCapture(ev.pointerId); });
  k.addEventListener('pointermove', ev => { if (!drag) return; const r = g.getBoundingClientRect(); const nx = (ev.clientX - (r.left + r.width / 2)) / (r.width * .32), ny = (ev.clientY - (r.top + r.height / 2)) / (r.height * .32);
    stk[s].x = Math.max(-1, Math.min(1, nx)) * 1024; stk[s].y = Math.max(-1, Math.min(1, ny)) * 1024; place(); sticks(); });
  k.addEventListener('pointerup', () => { drag = false; if (s === 'R') { stk.R.x = 0; stk.R.y = 0; } else { stk.L.x = 0; } place(); sticks(); });
  k.title = s === 'L' ? 'Lewy drążek: gaz (bez sprężyny) / ster kierunku' : 'Prawy drążek: lotki / wysokość'; place(); });
sticks();
// ---------- controls under the radio
document.getElementById('lang').addEventListener('change', ev => { let t = VFS['/SCRIPTS/PL18/cfg/_radio.txt'] || ''; t = t.replace(/lang=\w+\n?/,''); VFS['/SCRIPTS/PL18/cfg/_radio.txt'] = t + 'lang=' + ev.target.value + '\n'; try { localStorage.setItem('pl18vfs', JSON.stringify(VFS)); } catch(e) {} location.reload(); });
document.getElementById('scr').addEventListener('change', ev => setScreen(+ev.target.value));
const rb = document.getElementById('reset'); let armed = 0;
rb.addEventListener('click', () => { if (!armed) { rb.textContent = 'Kliknij ponownie, aby wyczyścić'; armed = setTimeout(() => { armed = 0; rb.textContent = 'Wyczyść ustawienia podglądu'; }, 3000); return; } try { localStorage.removeItem('pl18vfs'); } catch(e) {} location.reload(); });
// ---------- main loop (~25 fps, like the radio refresh)
let last = 0, errShown = false;
function frame(t){
  requestAnimationFrame(frame);
  if (t - last < 38) return; last = t;
  callG('__tele',[Math.floor(t)]);
  const evs = Q.splice(0, Q.length); if (!evs.length) evs.push([0,0,0,0,0,0,0,0]);
  for (const e of evs) { g.setTransform(S,0,0,S,0,0); const m = callG('__frame', e); if (m && !errShown) { errShown = true; showErr('Błąd skryptu: ' + m); } }
}
requestAnimationFrame(frame);
})();
</script></body></html>'''

def jsq(s): return json.dumps(s, ensure_ascii=False).replace("</", "<\\/")
html = (html.replace("__FR__", font_r).replace("__FB__", font_b)
        .replace("__FILES__", jsq(files)).replace("__IMAGES__", json.dumps(images))
        .replace("__VOICE__", jsq(voices)).replace("__PRELUDE__", jsq(PRELUDE))
        .replace("__MOCK__", jsq(mock)).replace("__RUNTIME__", jsq(RUNTIME)))
os.makedirs(os.path.dirname(OUT), exist_ok=True)
open(OUT, "w", encoding="utf-8").write(html)
print(OUT, round(len(html) / 1024), "kB,", len(files), "lua files,", len(images), "images")
