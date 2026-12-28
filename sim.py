"""Minimal EdgeTX colour-LCD Lua mock for previewing / testing widgets.

Implements the subset of the EdgeTX Lua API used by the PL18 package with
the same argument rules as the firmware (luaL_checkinteger: floats with a
fractional part raise "number has no integer representation")."""
import math, os, sys, json
from PIL import Image, ImageDraw, ImageFont
from lupa import lua53

FONT_DIR = "/home/claude/ext/edgetx/radio/src/fonts/Roboto"
# font px per index: STD, BOLD, XXS, XS, L, XL, XXL
FONT_PX = {
    480: [16, 16, 9, 13, 24, 32, 64],
    800: [22, 22, 12, 18, 33, 44, 88],
}
FONT_BOLD = {1, 5, 6}


class LuaArgError(Exception):
    pass


def chk_int(v, name="arg"):
    if isinstance(v, bool) or v is None:
        raise LuaArgError(f"bad argument {name} (number expected, got {type(v).__name__})")
    if isinstance(v, float):
        if v != math.floor(v):
            raise LuaArgError(f"bad argument {name} (number has no integer representation: {v})")
        return int(v)
    if isinstance(v, int):
        return v
    raise LuaArgError(f"bad argument {name} (number expected, got {type(v).__name__})")


def opt_int(v, d, name="arg"):
    return d if v is None else chk_int(v, name)


def flag_color(flags):
    if flags & 0x8000:
        c = (flags >> 16) & 0xFFFF
        r = (c >> 11) & 0x1F; g = (c >> 5) & 0x3F; b = c & 0x1F
        return (r * 255 // 31, g * 255 // 63, b * 255 // 31)
    return (0, 0, 0)  # indexed theme colour: unsupported -> black (flags as error)


class Sim:
    def __init__(self, w, h, sdroot, data=None):
        self.W, self.H = w, h
        self.res = 800 if w >= 800 else 480
        self.sd = sdroot
        self.img = Image.new("RGB", (w, h), (255, 0, 255))
        self.dr = ImageDraw.Draw(self.img, "RGBA")
        self.data = data or {}
        self.clock = 0
        self.fonts = {}
        self.L = lua53.LuaRuntime(unpack_returned_tuples=True)
        self.errors = []
        self.bmp_mem = 0
        self._install()
        import tempfile
        self.cfgdir = tempfile.mkdtemp(prefix='pl18cfg')
        self.L.globals().MOCK_CFGDIR = self.cfgdir
        # EdgeTX: no string metatable, so  s:sub()  fails on the radio -> fail here too
        if not os.environ.get("MOCK_STRMETA"):
            self.L.execute('debug.setmetatable("", nil)')
        if os.environ.get("MOCK_RADIO"):   # e.g. MOCK_RADIO="lang=pl"
            open(os.path.join(self.cfgdir, "_radio.txt"), "w").write(os.environ["MOCK_RADIO"].replace(";", "\n") + "\n")
        self.L.globals().MOCK_LISTDIR = lambda p: self.L.table_from(sorted(os.listdir(p)) if os.path.isdir(p) else [])
        self.L.execute(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'mock_model.lua')).read())

    # ------------------------------------------------------------- helpers
    def font(self, flags):
        idx = (flags & 0x0F00) >> 8
        if idx > 6:
            raise LuaArgError(f"invalid font index {idx} (did you OR BOLD with a size?)")
        px = FONT_PX[self.res][idx]
        key = (px, idx in FONT_BOLD)
        if key not in self.fonts:
            f = "Roboto-Bold.ttf" if key[1] else "Roboto-Regular.ttf"
            self.fonts[key] = ImageFont.truetype(os.path.join(FONT_DIR, f), px)
        return self.fonts[key], px

    def path(self, p):
        return os.path.join(self.sd, p.lstrip("/"))

    # ------------------------------------------------------------- install
    def _install(self):
        L = self.L
        g = L.globals()
        S = self
        lcd = L.table()

        def drawFilledRectangle(x, y, w, h, flags=0, op=0):
            x, y, w, h = chk_int(x), chk_int(y), chk_int(w), chk_int(h)
            if w <= 0 or h <= 0:
                return
            c = flag_color(opt_int(flags, 0))
            a = 255 - (opt_int(op, 0) & 15) * 17
            S.dr.rectangle([x, y, x + w - 1, y + h - 1], fill=c + (a,))

        def drawRectangle(x, y, w, h, flags=0, t=1, op=0):
            x, y, w, h = chk_int(x), chk_int(y), chk_int(w), chk_int(h)
            t = opt_int(t, 1)
            c = flag_color(opt_int(flags, 0))
            for i in range(t):
                S.dr.rectangle([x + i, y + i, x + w - 1 - i, y + h - 1 - i], outline=c)

        def drawLine(x1, y1, x2, y2, pat, flags=0):
            x1, y1, x2, y2 = chk_int(x1), chk_int(y1), chk_int(x2), chk_int(y2)
            chk_int(pat, "pattern")
            S.dr.line([x1, y1, x2, y2], fill=flag_color(opt_int(flags, 0)))

        def drawPoint(x, y, flags=0):
            S.dr.point([chk_int(x), chk_int(y)], fill=flag_color(opt_int(flags, 0)))

        def drawCircle(x, y, r, flags=0):
            x, y, r = chk_int(x), chk_int(y), chk_int(r)
            S.dr.ellipse([x - r, y - r, x + r, y + r], outline=flag_color(opt_int(flags, 0)))

        def drawFilledCircle(x, y, r, flags=0):
            x, y, r = chk_int(x), chk_int(y), chk_int(r)
            S.dr.ellipse([x - r, y - r, x + r, y + r], fill=flag_color(opt_int(flags, 0)))

        def drawTriangle(x1, y1, x2, y2, x3, y3, flags=0):
            pts = [chk_int(v) for v in (x1, y1, x2, y2, x3, y3)]
            S.dr.polygon(pts, outline=flag_color(opt_int(flags, 0)))

        def drawFilledTriangle(x1, y1, x2, y2, x3, y3, flags=0):
            pts = [chk_int(v) for v in (x1, y1, x2, y2, x3, y3)]
            S.dr.polygon(pts, fill=flag_color(opt_int(flags, 0)))

        def annulus(x, y, r1, r2, a0, a1, flags):
            c = flag_color(flags)
            # EdgeTX: 0 deg = 12 o'clock, clockwise
            if a1 == a0:
                a1 += 1
            s0, s1 = a0 - 90, a1 - 90
            S.dr.arc([x - r2, y - r2, x + r2, y + r2], s0, s1, fill=c, width=max(1, r2 - r1))

        def drawArc(x, y, r, a0, a1, flags=0):
            annulus(chk_int(x), chk_int(y), chk_int(r) - 1, chk_int(r), chk_int(a0), chk_int(a1), opt_int(flags, 0))

        def drawAnnulus(x, y, r1, r2, a0, a1, flags=0):
            annulus(chk_int(x), chk_int(y), chk_int(r1), chk_int(r2), chk_int(a0), chk_int(a1), opt_int(flags, 0))

        def drawPie(x, y, r, a0, a1, flags=0):
            x, y, r = chk_int(x), chk_int(y), chk_int(r)
            a0, a1 = chk_int(a0), chk_int(a1)
            S.dr.pieslice([x - r, y - r, x + r, y + r], a0 - 90, a1 - 90, fill=flag_color(opt_int(flags, 0)))

        def textsize(s, flags):
            f, px = S.font(flags)
            bb = f.getbbox(s) if s else (0, 0, 0, 0)
            w = int(f.getlength(s))
            h = int(px * 1.18 + 0.5)
            return w, h, f, px

        def drawText(x, y, s, flags=0):
            x, y = chk_int(x), chk_int(y)
            flags = opt_int(flags, 0)
            s = str(s)
            w, h, f, px = textsize(s, flags)
            if flags & 0x04:
                x -= w // 2
            elif flags & 0x08:
                x -= w
            if flags & 0x02:
                y -= h // 2
            col = flag_color(flags)
            if flags & 0x80:
                S.dr.text((x + 1, y + 1 + int(px * 0.05)), s, font=f, fill=(0, 0, 0))
            S.dr.text((x, y + int(px * 0.05)), s, font=f, fill=col)

        def sizeText(s, flags=0):
            w, h, _, _ = textsize(str(s), opt_int(flags, 0))
            return w, h

        def RGB(r, gg=None, b=None):
            if gg is None:
                v = chk_int(r); r, gg, b = (v >> 16) & 255, (v >> 8) & 255, v & 255
            r, gg, b = chk_int(r), chk_int(gg), chk_int(b)
            c = ((r >> 3) << 11) | ((gg >> 2) << 5) | (b >> 3)
            return (c << 16) | 0x8000

        def drawBitmap(bmp, x, y, scale=0):
            if bmp is None:
                return
            im = S.bitmaps.get(bmp["_id"])
            x, y = chk_int(x), chk_int(y)
            scale = opt_int(scale, 0)
            if scale:
                im = im.resize((max(1, im.width * scale // 100), max(1, im.height * scale // 100)))
            if im.mode == "RGBA":
                # emulate ARGB4444 quantisation
                S.img.paste(im, (x, y), im)
            else:
                S.img.paste(im, (x, y))

        def exitFullScreen():
            S.exited = True

        for k, v in dict(drawFilledRectangle=drawFilledRectangle, drawRectangle=drawRectangle, drawLine=drawLine,
                         drawPoint=drawPoint, drawCircle=drawCircle, drawFilledCircle=drawFilledCircle,
                         drawTriangle=drawTriangle, drawFilledTriangle=drawFilledTriangle, drawArc=drawArc,
                         drawAnnulus=drawAnnulus, drawPie=drawPie, drawText=drawText, sizeText=sizeText,
                         RGB=RGB, drawBitmap=drawBitmap, exitFullScreen=exitFullScreen,
                         clear=lambda f=0: S.dr.rectangle([0, 0, S.W, S.H], fill=flag_color(f or 0)),
                         resetBacklightTimeout=lambda: None).items():
            lcd[k] = v
        g.lcd = lcd

        # Bitmaps
        S.bitmaps = {}
        Bitmap = L.table()

        def bopen(p):
            fp = S.path(p)
            if not os.path.exists(fp):
                S.errors.append("Bitmap.open: missing " + p)
                return None
            im = Image.open(fp)
            im = im.convert("RGBA" if im.mode in ("RGBA", "LA", "P") and "A" in im.getbands() or im.mode == "RGBA" else "RGB")
            bid = len(S.bitmaps) + 1
            S.bitmaps[bid] = im
            S.bmp_mem += im.width * im.height * 2
            return make_bmp(bid)

        def make_bmp(bid):
            # opaque handle: any field access / method call raises like real userdata
            return S.L.eval("function(id) return setmetatable({}, {__index=function(t,k) if k=='_id' then return id end error('attempt to index a userdata value', 2) end, __newindex=function() error('attempt to index a userdata value', 2) end}) end")(bid)

        def getSize(b):
            im = S.bitmaps[b["_id"]]
            return im.width, im.height

        def resize(b, w, h):
            im = S.bitmaps[b["_id"]].resize((chk_int(w), chk_int(h)), Image.LANCZOS)
            nid = len(S.bitmaps) + 1
            S.bitmaps[nid] = im
            S.bmp_mem += im.width * im.height * 2
            return make_bmp(nid)
        Bitmap["getSize"] = getSize
        Bitmap["resize"] = resize
        Bitmap["open"] = bopen
        g.Bitmap = Bitmap

        # constants
        consts = dict(LCD_W=S.W, LCD_H=S.H, SOLID=0, DOTTED=0x55, CENTER=4, RIGHT=8, LEFT=0, VCENTER=2,
                      SHADOWED=0x80, INVERS=1, BLINK=0x1000, BOLD=0x100, TINSIZE=0x200, SMLSIZE=0x300,
                      MIDSIZE=0x400, DBLSIZE=0x500, XXLSIZE=0x600, PREC1=0x10, PREC2=0x20,
                      EVT_TOUCH_FIRST=0x3001, EVT_TOUCH_BREAK=0x3002, EVT_TOUCH_SLIDE=0x3003, EVT_TOUCH_TAP=0x3004,
                      EVT_VIRTUAL_EXIT=0x1001, EVT_VIRTUAL_ENTER=0x1002, EVT_VIRTUAL_NEXT=0x1003,
                      EVT_VIRTUAL_PREV=0x1004, EVT_VIRTUAL_NEXT_PAGE=0x1005, EVT_VIRTUAL_PREV_PAGE=0x1006,
                      EVT_VIRTUAL_ENTER_LONG=0x1007, EVT_VIRTUAL_MENU=0x1008, EVT_EXIT_BREAK=0x1001, EVT_ENTER_BREAK=0x1002,
                      VALUE=0, SOURCE=1, BOOL=4, STRING=5, COLOR=3, SWITCH=9, TIMER=6, CHOICE=11,
                      COLOR_THEME_PRIMARY1=0, COLOR_THEME_SECONDARY1=0)
        for k, v in consts.items():
            g[k] = v

        D = S.data

        def getValue(src):
            if isinstance(src, (int, float)) and not isinstance(src, bool):
                return D.get("ids", {}).get(int(src), 0)
            v = D.get("values", {}).get(src, 0)
            if isinstance(v, dict):
                return L.table_from(v)
            return v

        def getFieldInfo(name):
            ids = D.get("fieldids", {})
            if name in ids:
                return L.table_from({"id": ids[name], "name": name, "desc": name})
            return None

        def getTime():
            return S.clock

        g.getValue = getValue
        g.getFieldInfo = getFieldInfo
        g.getTime = getTime
        g.getVersion = lambda: ("2.12.6", "tx16s", 2, 12, 6, "EdgeTX")
        g.getRSSI = lambda: (D.get("rssi", 0), 45, 42)
        g.getFlightMode = lambda i=None: (D.get("fm", 0), D.get("fmname", "Normal"))
        g.getGeneralSettings = lambda: L.table_from({"battMin": 6.6, "battMax": 8.4, "battWarn": 6.8, "imperial": 0})
        def getOutputValue(i):
            i = int(i)
            # firmware-like: a last REPLACE line sourced from GV9 drives the channel (GV 100 = 100%)
            v = L.eval(f"(function() local l=MOCKDB.mixes[{i}]; if l and #l>0 and l[#l].name=='CHT' and l[#l].multiplex==2 then return (MOCKDB.gv[8] or {{}})[0] or 0 end end)()")
            if v is not None:
                return max(-1024, min(1024, int(v * 1024 / 100)))
            return D.get("outputs", [0] * 32)[i]
        g.getOutputValue = getOutputValue
        g.getChargingState = lambda: D.get("charging", 0)
        g.getLogicalSwitchValue = lambda i: D.get("ls", {}).get(int(i), False)
        g.setStickySwitch = lambda i, v: D.setdefault("ls", {}).__setitem__(int(i), bool(v)) or True
        g.getSwitchIndex = lambda n: D.get("swidx", {}).get(n)
        g.getSwitchValue = lambda i: D.get("swval", {}).get(i, False)
        _rev = {v: k for k, v in D.get("fieldids", {}).items()}
        g.getSourceName = lambda i: D.get("srcnames", {}).get(int(i), _rev.get(int(i), "Src" + str(i)).upper() if int(i) in _rev else "Src" + str(i))
        g.getTrainerStatus = lambda: 0
        g.playHaptic = lambda *a: None
        g.playTone = lambda *a: None
        D.setdefault("played", [])
        def playFile(f):
            D["played"].append(str(f))
            p = os.path.join(S.sd, str(f).lstrip("/"))
            if not os.path.exists(p):
                S.errors.append("playFile missing: " + str(f))
        g.playFile = playFile
        g.playDuration = lambda *a: D["played"].append("dur:" + ",".join(str(x) for x in a))
        g.playNumber = lambda *a: D["played"].append("num:" + ",".join(str(x) for x in a))
        g.getAvailableMemory = lambda: 50000
        g.getUsage = lambda: 30
        g.getTouchEnabled = lambda: True
        g.getDateTime = lambda: L.table_from({"year": 2026, "mon": 12, "day": 13, "hour": 21, "min": 59, "sec": 3})

        model = L.table()
        model["getInfo"] = lambda: L.table_from({"name": D.get("modelname", "TX16S01"), "bitmap": D.get("bitmap", ""), "filename": "model01.yml"})
        model["getTimer"] = lambda i: L.table_from(D.get("timers", [{}, {}, {}])[int(i)])
        model["setTimer"] = lambda i, t: D["timers"][int(i)].update(dict(t.items()))
        model["resetTimer"] = lambda i: D["timers"][int(i)].__setitem__("value", D["timers"][int(i)].get("start", 0))
        model["getModule"] = lambda i: L.table_from(D.get("modules", [{"Type": 6, "protocol": 0, "rxNumber": 1}, {"Type": 0}])[int(i)])
        model["getOutput"] = lambda i: L.table_from({"name": D.get("outnames", {}).get(int(i), ""), "min": -1000, "max": 1000})
        model["getSensor"] = lambda i: (L.table_from(D["sensors"][int(i)]) if int(i) < len(D.get("sensors", [])) else None)
        model["getFlightMode"] = lambda i: L.table_from({"name": D.get("fmname", "")})
        g.model = model

        def loadScript(p, mode=None, env=None):
            fp = S.path(p)
            if not os.path.exists(fp):
                return None
            src = open(fp, encoding="utf-8").read()
            fn = L.eval("function(s, n) return load(s, n) end")
            r = fn(src, "@" + p)
            if isinstance(r, tuple):
                if r[0] is None:
                    raise RuntimeError("Lua compile error: " + str(r[1]))
                return r[0]
            return r
        g.loadScript = loadScript
        L.execute("unpack = table.unpack or unpack")

    def load_widget(self, path):
        chunk = self.L.globals().loadScript(path)
        return chunk()

    def snapshot(self, out):
        self.img.save(out)
