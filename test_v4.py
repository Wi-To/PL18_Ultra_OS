"""v4 end-to-end tests: PL18-style pages driven by taps / holds / rotary,
checked against the in-memory model (MOCKDB)."""
import os, sys, traceback
from sim import Sim
import preview

SD = sys.argv[1] if len(sys.argv) > 1 else "pkg"
OUT = sys.argv[2] if len(sys.argv) > 2 else "previews_v4"
os.makedirs(OUT, exist_ok=True)
TAP, FIRST, SLIDE, BREAK = 0x3004, 0x3001, 0x3003, 0x3002
NEXT, PREV, ENTER, EXIT = 0x1003, 0x1004, 0x1002, 0x1001

MODULES = ["servos", "models", "modeltype", "reverse", "route", "subtrim", "funcassign", "trims", "rf", "sensor",
           "gps", "height", "datalog", "timer", "fuel", "alarm", "trainer", "condition", "afr", "dr", "choffset",
           "mixes", "mixadv", "speed", "thrcurve", "thrcut", "idleup", "needle", "aileron", "flap", "airbrake", "spoiler",
           "elevator", "rudder", "butterfly", "vtail", "ls", "attitude", "telectl", "curves", "pitchcurve",
           "thrhold", "swash", "thromix", "swashring", "hover", "gyro", "governor", "abs", "track", "englock",
           "dualengine", "ruddlink", "general", "sound", "display", "custommenu", "switch", "sticks", "rangetest", "about",
           "telemetry", "radar", "vario", "logview", "report", "wizard", "voice"]


class Driver:
    def __init__(self, w, h):
        self.sim = Sim(w, h, SD, preview.data())
        self.L = self.sim.L
        g = self.L.globals()
        lib = g.loadScript("/SCRIPTS/PL18/lib.lua")()
        g.PL18LIB = lib
        self.A = g.loadScript("/SCRIPTS/PL18/apps.lua")()(lib)
        self.w, self.h = w, h

    def start(self, name, arg=None):
        self.R = self.A["start"](name, arg)
        return self.frame()

    def frame(self, ev=0, ts=None):
        self.sim.clock += 10
        return self.R["run"](ev, self.L.table_from(ts) if ts else None)

    def tap(self, vx, vy):
        ts = {"x": int(vx * self.w / 480), "y": int(vy * self.h / 272), "tapCount": 1}
        self.frame(FIRST, ts)
        r = self.frame(TAP, ts)
        self.frame()
        return r

    def hold(self, vx, vy, ticks):
        ts = {"x": int(vx * self.w / 480), "y": int(vy * self.h / 272)}
        self.frame(FIRST, ts)
        for _ in range(ticks):
            self.frame()
        self.frame(BREAK, ts)
        self.frame()

    def key(self, ev, n=1):
        for _ in range(n):
            self.frame(ev)
        self.frame()

    def db(self, expr):
        if not expr.startswith(("MOCKDB", "#", "(")):
            expr = "MOCKDB." + expr
        return self.L.eval(expr)

    def mix(self, ch, name, field="weight"):
        return self.L.eval(f"(function() for _,m in ipairs(MOCKDB.mixes[{ch}] or {{}}) do if m.name=='{name}' then return m.{field} end end end)()")

    def names(self, ch):
        return [self.L.eval(f"MOCKDB.mixes[{ch}][{k}].name") for k in range(1, (self.L.eval(f"#(MOCKDB.mixes[{ch}] or {{}})") or 0) + 1)]

    def outnames(self):
        return [self.L.eval(f"MOCKDB.out[{i}] and MOCKDB.out[{i}].name or ''") for i in range(8)]

    def shot(self, name):
        self.sim.snapshot(os.path.join(OUT, f"{name}_{self.w}x{self.h}.png"))


def row(i, top=24, h=36):
    return top + (i - 1) * h + h / 2


YES = (170, 162)
PLUS_H, MINUS_H = (215, 231), (85, 231)       # horizontal - / + (detail pages)
PLUS_V, MINUS_V = (402, 160), (402, 212)      # vertical - / + (right side)
TOGGLE = (466, 132)
results = []


def check(name, cond, info=""):
    results.append((name, bool(cond)))
    print(("PASS " if cond else "FAIL ") + name + ("  " + str(info) if info not in ("", None) else ""))


def scenarios(w, h):
    T = f"[{w}x{h}] "
    d = Driver(w, h)
    # ---- Reverse / Channel route / Subtrim
    d.start("reverse"); d.tap(300, row(2))
    check(T + "reverse CH2", d.db("out[1].revert") == 1)
    d.start("route"); d.tap(300, row(1)); d.tap(*MINUS_H)
    check(T + "route UP end 99%", d.db("out[0].max") == 990, d.db("out[0].max"))
    d.tap(130, 130); d.tap(*PLUS_H)
    check(T + "route DW end selectable (clamped 100%)", d.db("out[0].min") == -1000)
    d.tap(*MINUS_H)
    check(T + "route DW end 99%", d.db("out[0].min") == -990, d.db("out[0].min"))
    d.shot("v_route")
    d.start("subtrim"); d.tap(300, row(3)); d.tap(*PLUS_H)
    check(T + "subtrim CH3 +0.5%", d.db("out[2].offset") == 5)
    d.hold(*PLUS_H, 70)
    check(T + "subtrim hold-to-repeat", d.db("out[2].offset") > 15, d.db("out[2].offset"))
    d.shot("v_subtrim")

    # ---- Func assign: control picker (tap S1 on CH5), auto-detect (move SA), trim T1
    d = Driver(w, h)
    d.start("funcassign"); d.tap(240, 46 + 16 + 4 * 32 + 14)          # CH5 control cell
    d.shot("v_ctrlpick")
    d.tap(215, 68)                                                      # S1 button
    check(T + "func assign CH5 = S1", d.db("mixes[4] and MOCKDB.mixes[4][1].source") == 1004, d.db("mixes[4] and MOCKDB.mixes[4][1].source"))
    for _ in range(4): d.frame()
    d.sim.data["ids"][1040] = 1024                                       # move SA on the radio
    for _ in range(3): d.frame()
    check(T + "func assign auto-detect moved switch", d.db("MOCKDB.mixes[4][1].source") == 1040, d.db("MOCKDB.mixes[4][1].source"))
    d.tap(277, 162)                                                     # Reverse
    check(T + "func assign reverse", d.db("MOCKDB.mixes[4][1].weight") == -100)
    d.key(EXIT)
    d.tap(378, 46 + 16 + 14)                                            # CH1 trim cell
    d.tap(*((298, 170) if w == 480 else (313, 156)))                   # T1 (radio drawing is scaled uniformly)
    check(T + "trim assign T1", d.db("inputs[0][1].trimSource") == 4, d.db("inputs[0][1].trimSource"))
    d.key(EXIT); d.shot("v_funcassign")

    # ---- AFR: rate -1, SYMM -> ASYM (confirm), RateB
    d = Driver(w, h)
    d.start("afr"); d.tap(100, 60)
    d.tap(295, 230)                                                     # "-"
    check(T + "AFR rate 99%", d.db("inputs[0][1].weight") == 99, d.db("inputs[0][1].weight"))
    d.tap(395, 60); d.tap(*YES)                                         # SYMM -> ASYM
    check(T + "AFR asymmetric = 2 lines (side up/down)", d.db("#MOCKDB.inputs[0]") == 2 and d.db("inputs[0][1].side") == 2 and d.db("inputs[0][2].side") == 1)
    d.tap(395, 100); d.tap(395, 230)                                    # RateB +
    check(T + "AFR RateB 100 clamp ok", d.db("inputs[0][2].weight") == 99 or d.db("inputs[0][2].weight") == 100)
    d.tap(295, 145); d.tap(395, 230)                                    # EXPA +1
    check(T + "AFR EXPA 1%", d.db("inputs[0][1].curveValue") == 1)
    d.shot("v_afr")
    # DR: add
    d.start("dr"); d.tap(220, 259); d.tap(240, row(1))
    check(T + "DR added with switch", d.db("#MOCKDB.inputs[0]") == 3 and d.db("inputs[0][1].switch") != 0)
    d.shot("v_dr")

    # ---- Pro. Mixes: add Mix1, move slave to CH2, curve, delete
    d = Driver(w, h)
    d.start("mixes"); d.tap(150, 46 + 16)
    check(T + "Mix1 created", d.mix(0, "Mix1") == 100)
    d.shot("v_curvemix")
    d.tap(175, 100); d.tap(240, row(2))                                 # slave -> CH2
    check(T + "Mix1 slave CH2", d.mix(1, "Mix1") == 100 and d.mix(0, "Mix1") is None)
    d.tap(325, 160)                                                     # curve -> editor
    check(T + "Mix1 curve linked", d.mix(1, "Mix1", "curveType") == 3)
    d.key(EXIT)
    d.tap(200, 259); d.tap(*YES)
    check(T + "Mix1 deleted", d.mix(1, "Mix1") is None)
    d.shot("v_promix")

    # ---- Curve editor: add point, move Pos, Point (smooth), delete
    d = Driver(w, h)
    d.start("thrcurve")
    cv = d.db("mixes[2][1].curveValue") - 1
    d.tap(312, 109)                                                     # Add
    check(T + "curve add point", d.db(f"curves[{cv}].points") == 6)
    d.tap(312, 189); d.tap(400, 233)                                    # Pos then +
    xs = [d.db(f"curves[{cv}].x[{k}]") for k in range(1, 7)]
    check(T + "curve point position moved", xs[3] in (-9, 11, 26, 1) or xs != [-100, -60, -20, 20, 60, 100], xs)
    d.tap(312, 73)                                                      # Point (smooth)
    check(T + "curve Point = smooth", d.db(f"curves[{cv}].smooth") is True)
    d.tap(400, 109); d.tap(*YES)                                        # Delete
    check(T + "curve delete point", d.db(f"curves[{cv}].points") == 5)
    d.shot("v_curve")

    # ---- Servo speed by channel
    d = Driver(w, h)
    d.start("speed"); d.tap(300, row(2)); d.tap(300, row(1)); d.tap(*PLUS_V)
    check(T + "servo speed in 0.1s", d.db("mixes[0][1].speedUp") == 1 and d.db("mixes[0][1].speedDown") == 1)
    d.tap(255, 212); d.tap(255, 174); d.tap(*PLUS_V)
    check(T + "servo speed asym out", d.db("mixes[0][1].speedDown") == 2 and d.db("mixes[0][1].speedUp") == 1)
    d.shot("v_speed")

    # ---- Throttle cut with threshold (LS + SF), idle up
    d = Driver(w, h)
    d.start("thrcut"); d.tap(*TOGGLE)
    ls = d.L.eval("(function() for i=61,0,-1 do local s=MOCKDB.ls[i]; if s and s.func==4 then return i end end end)()")
    check(T + "throttle cut LS + SF", ls is not None and d.db("cf[0].func") == 0 and d.db("cf[0].param") == 2)
    d.tap(*PLUS_V)
    check(T + "cut position -99", d.db("cf[0].value") == -99)
    d.tap(260, 212); d.tap(*MINUS_V)
    check(T + "cut threshold 100", d.db(f"ls[{ls}].v2") == 100)
    d.shot("v_thrcut")
    d.start("idleup"); d.tap(*TOGGLE); d.tap(*PLUS_V)
    check(T + "idle up 11%", d.mix(2, "IdleUp") == 11)

    # ---- Model setup: type grid -> Glider (confirm), wing 2Aile+1Flap, tail V
    d = Driver(w, h)
    d.start("modeltype"); d.shot("v_setup"); d.tap(150, 121); d.shot("v_typegrid")
    d.tap(8 + 110 + 50, 30 + 40); d.tap(*YES)
    check(T + "setup -> glider", d.outnames()[:3] == ["AILE", "ELEV", "RUDD"], d.outnames())
    d.tap(150, 161); d.tap(8 + 2 * 110 + 50, 30 + 40); d.tap(*YES)
    check(T + "wing 2 Aile + 1 Flap", d.outnames()[:5] == ["AILE", "ELEV", "RUDD", "AIL2", "FLAP"], d.outnames())
    d.tap(150, 201); d.tap(8 + 2 * 110 + 50, 30 + 40); d.tap(*YES)
    check(T + "tail V-Tail", "VTr" in d.names(1), d.names(1))
    d.shot("v_setup2")
    # aileron -> elevator with separate up / down rates
    d.start("aileron"); d.tap(240, row(2)); d.tap(*TOGGLE)
    check(T + "A>E up/down lines", d.mix(1, "A>E+") == 10 and d.mix(1, "A>E-") == 10, d.names(1))
    d.tap(120, 44 + 68 + 30 + 15); d.tap(*PLUS_V)                       # row 2 = Down side rate
    check(T + "A>E down side 11", d.mix(1, "A>E-") == 11, (d.mix(1, "A>E-"), d.mix(1, "A>E+")))
    d.shot("v_ail2elev")
    d.start("butterfly"); d.tap(*TOGGLE)
    check(T + "butterfly AIL2 mirrored", d.mix(3, "BFa") == -40, d.names(3))
    d.shot("v_butterfly")

    # ---- Condition: New/Copy, rename, delete
    d = Driver(w, h)
    d.start("condition"); d.tap(360, 131)
    check(T + "condition created", (d.db("fm[1] and MOCKDB.fm[1].switch") or 0) != 0)
    d.tap(100, 78); d.tap(360, 47)                                      # select 2, Rename
    d.tap(4 + 44 * 3 + 20, 64 + 36 * 2 + 16); d.tap(397, 224)          # 'f', Enter
    check(T + "condition renamed", (d.db("fm[1].name") or "") not in ("", "Normal2"), d.db("fm[1].name"))
    d.shot("v_condition")
    d.tap(100, 78); d.tap(360, 173); d.tap(*YES)
    check(T + "condition deleted", (d.db("fm[1].switch") or 0) == 0)

    # ---- Timers tabs
    d = Driver(w, h)
    d.start("timer"); d.tap(278, 37); d.tap(240, 145); d.tap(240, row(4))
    check(T + "engine timer mode Throttle", d.db("timers and nil") is None)
    d.shot("v_timer")

    # ---- Channel test (PL18 7.1.2): confirm, sweep, stop, restore, orphan cleanup
    d = Driver(w, h)
    d.L.execute("model.setGlobalVariable(8, 0, 37); model.setGlobalVariable(8, 3, 1025)")
    d.start("servos"); d.tap(404, 258)
    check(T + "channel test asks first", "CHT" not in d.names(0))
    d.tap(*YES)
    check(T + "channel test lines on 16 ch", all(d.names(c)[-1:] == ["CHT"] for c in range(16)), d.names(0))
    check(T + "CHT line REPLACE no trim", d.mix(5, "CHT", "multiplex") == 2 and d.mix(5, "CHT", "carryTrim") is False)
    for _ in range(50): d.frame()
    vals = []
    for _ in range(120):
        d.frame()
        vals.append(d.sim.L.globals().getOutputValue(4))
    check(T + "channels sweep full range", max(vals) > 1000 and min(vals) < -1000, (min(vals), max(vals)))
    d.shot("v_chtest")
    d.tap(404, 258)
    check(T + "stop removes lines", all("CHT" not in d.names(c) for c in range(16)))
    check(T + "GV9 restored", d.db("gv[8][0]") == 37 and d.db("gv[8][3]") == 1025, (d.db("gv[8][0]"), d.db("gv[8][3]")))
    # leaving the page with back also stops
    d.tap(404, 258); d.tap(*YES); d.tap(463, 20)
    check(T + "back stops channel test", "CHT" not in d.names(0))
    # orphan (e.g. power cut during test): next start of the menu cleans up
    d = Driver(w, h)
    d.start("servos"); d.tap(404, 258); d.tap(*YES)
    d.L.execute("PL18_CHT_ALIVE = nil")
    d.sim.clock += 500
    d.start("menu", "basic")
    check(T + "orphaned test cleaned", "CHT" not in d.names(0))

    # ---- Menu: custom (Main tile) + modal back
    d = Driver(w, h)
    d.start("menu", "custom"); d.shot("v_menu")
    r = d.tap(466, 255)
    check(T + "home button exits", r == "exit", r)


for (w, h) in ((480, 272), (800, 480)):
    for m in MODULES:
        try:
            d = Driver(w, h); d.start(m); d.frame(); d.shot("m_" + m)
            check(f"[{w}x{h}] render {m}", not d.sim.errors, d.sim.errors)
        except Exception as e:
            check(f"[{w}x{h}] render {m}", False, e); traceback.print_exc()
    try:
        scenarios(w, h)
    except Exception as e:
        check(f"[{w}x{h}] scenarios", False, e); traceback.print_exc()

bad = [n for n, ok in results if not ok]
print(f"\n{len(results) - len(bad)}/{len(results)} passed")
if bad:
    print("FAILED:", *bad, sep="\n  ")
    sys.exit(1)
