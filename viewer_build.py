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
.radio{position:relative;width:min(1100px,98vw);aspect-ratio:1040/700;margin:6px auto 0;user-select:none;-webkit-user-select:none;touch-action:none}
.body{position:absolute;inset:5% 2% 0 2%;border-radius:46% 46% 18% 18%/32% 32% 20% 20%;background:linear-gradient(170deg,#3a4045 0%,#202427 45%,#121416 100%);box-shadow:0 30px 60px rgba(0,0,0,.6),inset 0 2px 0 #ffffff18,inset 0 -6px 18px #00000080}
.handle{position:absolute;left:30%;right:30%;top:0;height:9%;border:10px solid #2a2f33;border-bottom:none;border-radius:60px 60px 0 0}
.bezel{position:absolute;left:24.5%;top:21%;width:51%;aspect-ratio:480/272;padding:1.1%;border-radius:12px;background:#050607;box-shadow:inset 0 0 0 2px #2b3135,0 0 0 3px #15181a}
canvas{width:100%;height:100%;display:block;border-radius:4px;cursor:pointer;image-rendering:auto}
.btn{position:absolute;width:6.4%;height:5.2%;border-radius:8px;background:linear-gradient(#3b4247,#24292d);border:1px solid #0b0d0e;box-shadow:inset 0 1px 0 #ffffff22,0 3px 6px #0008;color:#c9d6d2;font-size:clamp(8px,1.1vw,12px);font-weight:700;display:flex;align-items:center;justify-content:center;cursor:pointer;letter-spacing:.5px}
.btn:active,.btn.on{background:linear-gradient(#1a7f66,#0e5a48);color:#fff}
.wheel{position:absolute;left:80.2%;top:49%;width:8.6%;aspect-ratio:1;border-radius:50%;background:conic-gradient(from 0deg,#2d3236,#4a5156,#2d3236,#4a5156,#2d3236,#4a5156,#2d3236,#4a5156,#2d3236);box-shadow:0 4px 10px #000a,inset 0 0 0 3px #15181a;cursor:grab}
.wheel .enter{position:absolute;inset:30%;border-radius:50%;background:linear-gradient(#3b4247,#202427);box-shadow:inset 0 1px 0 #fff3;display:flex;align-items:center;justify-content:center;font-size:clamp(7px,.9vw,10px);font-weight:700;color:#c9d6d2;cursor:pointer}
.wheel .enter:active{background:#0e5a48}
.stick{position:absolute;top:63%;width:16%;aspect-ratio:1;border-radius:50%;background:radial-gradient(circle,#2b3034 0%,#17191b 62%,#0c0d0e 64%,#24292c 70%,#16181a 100%);box-shadow:inset 0 3px 8px #000c}
.stick .knob{position:absolute;left:50%;top:50%;width:30%;aspect-ratio:1;margin:-15% 0 0 -15%;border-radius:50%;background:radial-gradient(circle at 35% 30%,#7d878e,#3a4146 60%,#1d2124);box-shadow:0 4px 8px #000a;cursor:grab;touch-action:none}
.sw{position:absolute;top:8%;width:3.2%;height:10%;cursor:pointer;display:flex;flex-direction:column;align-items:center}
.sw .lab{font-size:clamp(7px,.9vw,11px);font-weight:700;color:#9fb5ae}
.sw .slot{position:relative;width:46%;flex:1;margin-top:2px;border-radius:6px;background:#0b0c0d;box-shadow:inset 0 0 0 1px #30373b}
.sw .lever{position:absolute;left:-30%;width:160%;height:30%;border-radius:4px;background:linear-gradient(#c9d2d6,#7c868c);transition:top .12s}
.pot{position:absolute;top:9%;width:4.2%;aspect-ratio:1;border-radius:50%;background:conic-gradient(#888 0 2%,#2a2f33 2% 100%);box-shadow:0 2px 6px #000a,inset 0 0 0 2px #15181a;cursor:ns-resize}
.potlab{position:absolute;top:15.5%;font-size:clamp(7px,.9vw,11px);font-weight:700;color:#9fb5ae;width:4.2%;text-align:center}
.brand{position:absolute;left:0;right:0;top:16.5%;text-align:center;font-size:clamp(9px,1.2vw,14px);letter-spacing:4px;color:#7e918b;font-weight:700}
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
<div class="radio" id="radio">
  <div class="handle"></div><div class="body"></div>
  <div class="brand">RADIOMASTER · TX16S MK II</div>
  <div class="bezel"><canvas id="lcd" width="960" height="544"></canvas></div>
  <div class="btn" style="left:15.5%;top:25%" data-k="sys">SYS</div>
  <div class="btn" style="left:15.5%;top:34%" data-k="mdl">MDL</div>
  <div class="btn" style="left:15.5%;top:43%" data-k="tele">TELE</div>
  <div class="btn" style="left:78%;top:25%" data-k="pgl">PAGE&lt;</div>
  <div class="btn" style="left:78%;top:34%" data-k="pgr">PAGE&gt;</div>
  <div class="btn" style="left:85%;top:29.5%" data-k="rtn">RTN</div>
  <div class="wheel" id="wheel"><div class="enter" id="enter">ENTER</div></div>
  <div class="stick" style="left:12%"><div class="knob" data-s="L"></div></div>
  <div class="stick" style="left:72%"><div class="knob" data-s="R"></div></div>
  <div id="sws"></div>
</div>
<div class="bar">
  <label>Język interfejsu <select id="lang"><option value="pl">Polski</option><option value="en">English</option><option value="de">Deutsch</option></select></label>
  <label>Ekran <select id="scr"><option value="1">1 Aparatura</option><option value="2" selected>2 Główny</option><option value="3">3 Wskaźniki</option><option value="4">4 Timery</option></select></label>
  <button id="reset">Wyczyść ustawienia podglądu</button>
</div>
<div class="help"><b>Ekran:</b> dotknij / przeciągnij myszką lub palcem. <b>RTN</b> – wstecz, <b>kółko</b> – przewiń (kółko myszy nad nim lub strzałki ← →), <b>ENTER</b> – środek kółka (Enter), <b>PAGE&lt; / PAGE&gt;</b> – strony (PageUp/PageDown). <b>SA–SH</b> – kliknij, aby przełączyć pozycję. <b>Drążki</b> – przeciągnij (lewy: gaz/ster kierunku, prawy: lotki/wysokość). SYS / MDL / TELE otwierają menu EdgeTX, których podgląd nie zawiera. Komunikaty głosowe są pokazywane jako napisy. Ustawienia zapisują się w tej przeglądarce.</div>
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
document.querySelectorAll('.btn').forEach(b => b.addEventListener('pointerdown', () => key(b.dataset.k)));
const enterEl = document.getElementById('enter'); let enterT=0, longFired=false;
enterEl.addEventListener('pointerdown', ev => { ev.stopPropagation(); longFired=false; enterT=setTimeout(()=>{ longFired=true; key('long'); }, 700); });
enterEl.addEventListener('pointerup', ev => { ev.stopPropagation(); clearTimeout(enterT); if (!longFired) key('enter'); });
const wheel = document.getElementById('wheel'); let wAcc=0, wRot=0;
wheel.addEventListener('wheel', ev => { ev.preventDefault(); wAcc += ev.deltaY; while (Math.abs(wAcc)>=40) { const d = wAcc>0?1:-1; key(d>0?'next':'prev'); wAcc -= d*40; wRot+=d*15; wheel.style.transform='rotate('+wRot+'deg)'; } }, {passive:false});
let wDrag=null;
wheel.addEventListener('pointerdown', ev => { if (ev.target===enterEl) return; wheel.setPointerCapture(ev.pointerId); const r=wheel.getBoundingClientRect(); wDrag={cx:r.left+r.width/2, cy:r.top+r.height/2, a:Math.atan2(ev.clientY-(r.top+r.height/2), ev.clientX-(r.left+r.width/2))}; });
wheel.addEventListener('pointermove', ev => { if (!wDrag) return; const a=Math.atan2(ev.clientY-wDrag.cy, ev.clientX-wDrag.cx); let d=(a-wDrag.a)*180/Math.PI; if (d>180) d-=360; if (d<-180) d+=360; if (Math.abs(d)>=18) { key(d>0?'next':'prev'); wDrag.a=a; wRot+=d; wheel.style.transform='rotate('+wRot+'deg)'; } });
wheel.addEventListener('pointerup', () => wDrag=null);
document.addEventListener('keydown', ev => { const m = {Escape:'rtn',Backspace:'rtn',Enter:'enter',ArrowRight:'next',ArrowDown:'next',ArrowLeft:'prev',ArrowUp:'prev',PageDown:'pgr',PageUp:'pgl'}[ev.key]; if (m && ev.target.tagName!=='SELECT') { ev.preventDefault(); key(m); } });
// switches SA..SH (SA,SB,SE,SF left; SC,SD,SG,SH right like the TX16S top)
const swDefs = [['SA',3],['SB',3],['SE',3],['SF',2],['SC',3],['SD',3],['SG',3],['SH',2]];
const swIdx = {SA:1,SB:2,SC:3,SD:4,SE:5,SF:6,SG:7,SH:8};
const swLeft = [12,17,22,27, 69,74,79,84];
const swPos = {SA:0,SB:1,SC:2,SD:0,SE:1,SF:2,SG:0,SH:0};
const swBox = document.getElementById('sws');
swDefs.forEach(([n,np],i) => { const d=document.createElement('div'); d.className='sw'; d.style.left=swLeft[i]+'%'; d.innerHTML='<div class="lab">'+n+'</div><div class="slot"><div class="lever"></div></div>'; swBox.appendChild(d);
  const lever=d.querySelector('.lever');
  function show(){ const p=swPos[n]; lever.style.top = (np===2 ? (p?70:0) : [0,35,70][p]) + '%'; }
  if (np===2 && swPos[n]===1) swPos[n]=0;
  d.addEventListener('pointerdown', ()=>{ if (n==='SH') { swPos[n]=2; show(); callG('__switch',[swIdx[n],2]); } else { swPos[n] = np===2 ? (swPos[n]?0:2) : (swPos[n]+1)%3; show(); callG('__switch',[swIdx[n],swPos[n]]); } });
  if (n==='SH') d.addEventListener('pointerup', ()=>{ swPos[n]=0; show(); callG('__switch',[swIdx[n],0]); });
  show(); callG('__switch',[swIdx[n],swPos[n]]); });
// pots S1 / S2
const pots = {S1:0, S2:0};
[['S1',40],['S2',55.8]].forEach(([n,l]) => { const p=document.createElement('div'); p.className='pot'; p.style.left=l+'%'; swBox.appendChild(p); const lb=document.createElement('div'); lb.className='potlab'; lb.style.left=l+'%'; lb.textContent=n; swBox.appendChild(lb);
  let st=null; const draw=()=>p.style.transform='rotate('+(pots[n]/1024*140)+'deg)';
  p.addEventListener('pointerdown', ev=>{ p.setPointerCapture(ev.pointerId); st={y:ev.clientY,v:pots[n]}; });
  p.addEventListener('pointermove', ev=>{ if (!st) return; pots[n]=Math.max(-1024,Math.min(1024, st.v + (st.y-ev.clientY)*12)); draw(); sticks(); });
  p.addEventListener('pointerup', ()=>st=null); draw(); });
// sticks (mode 2: left = throttle (no spring) + rudder, right = aileron + elevator)
const stk = {L:{x:0,y:1024}, R:{x:0,y:0}};
function sticks(){ callG('__sticks',[stk.L.x|0, stk.R.y|0, -stk.L.y|0, stk.R.x|0, pots.S1|0, pots.S2|0]); }
document.querySelectorAll('.knob').forEach(k => { const s=k.dataset.s; const base=k.parentElement; let drag=false;
  function place(){ k.style.transform='translate('+(stk[s].x/1024*110)+'%,'+(stk[s].y/1024*110)+'%)'; }
  k.addEventListener('pointerdown', ev=>{ drag=true; k.setPointerCapture(ev.pointerId); });
  k.addEventListener('pointermove', ev=>{ if (!drag) return; const r=base.getBoundingClientRect(); const nx=(ev.clientX-(r.left+r.width/2))/(r.width*0.33), ny=(ev.clientY-(r.top+r.height/2))/(r.height*0.33);
    stk[s].x=Math.max(-1,Math.min(1,nx))*1024; stk[s].y=Math.max(-1,Math.min(1,ny))*1024; place(); sticks(); });
  k.addEventListener('pointerup', ()=>{ drag=false; if (s==='R') { stk.R.x=0; stk.R.y=0; } else { stk.L.x=0; } place(); sticks(); });
  place(); });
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
