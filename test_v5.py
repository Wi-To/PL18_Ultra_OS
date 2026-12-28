"""v5 scenario tests: animations, sounds/voice, telemetry recorder, radar,
vario, flight log viewer, flight report, voice alerts, model wizard."""
import os, sys, traceback
SD = sys.argv[1] if len(sys.argv) > 1 else "pkg"
OUT = sys.argv[2] if len(sys.argv) > 2 else "previews_v5"
RES = [tuple(map(int, r.split("x"))) for r in (sys.argv[3].split(",") if len(sys.argv) > 3 else ["480x272", "800x480"])]
src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "test_v4.py")).read().split("for (w, h) in")[0]
sys.argv = [sys.argv[0], SD, OUT]
exec(src)

SLIDE_EV = 0x3003


def top_st(d):
    st = d.R["stack"]
    return st[len(st)]["st"]


def played(d):
    return list(d.sim.data.get("played", []))


def v5(w, h):
    T = f"[{w}x{h}] "
    # ---------------------------------------------------------------- animations
    d = Driver(w, h)
    d.start("menu", "basic")
    d.tap(44 + 41 + 81, 62)                       # second tile (Disp servos)
    check(T + "page push animates", d.R["anim"] is not None and d.R["anim"]["dir"] == 1)
    check(T + "tap ripple", d.R["rip"] is not None)
    d.shot("a_transition")
    for _ in range(30): d.frame()
    check(T + "animation ends", d.R["anim"] is None)
    d.tap(463, 20)                                # back
    check(T + "back animates (reverse)", d.R["anim"] is not None and d.R["anim"]["dir"] == -1)
    for _ in range(30): d.frame()
    # fling scroll on a long list
    d = Driver(w, h)
    d.start("funcassign")
    ts = {"x": int(200 * w / 480), "y": int(150 * h / 272)}
    d.frame(FIRST, ts)
    for _ in range(4):
        d.frame(SLIDE_EV, dict(ts, slideY=-int(30 * h / 272)))
    top0 = top_st(d)["top"]
    d.frame(BREAK, ts)
    for _ in range(25): d.frame()
    check(T + "kinetic scroll continues after release", top_st(d)["top"] > top0, (top0, top_st(d)["top"]))
    # animations can be switched off
    d = Driver(w, h)
    d.start("display"); d.tap(300, 24 + 36 * 2 + 18) if False else None
    d.L.execute('PL18CFG.gset("anim", "0"); PL18LIB._anim = nil')
    d.start("menu", "basic"); d.tap(44 + 41 + 81, 62)
    check(T + "animations off = instant", d.R["anim"] is None)
    d.L.execute('PL18CFG.gset("anim", "1"); PL18LIB._anim = nil')

    # ---------------------------------------------------------------- sounds
    d = Driver(w, h)
    d.start("menu", "basic"); d.tap(44 + 41 + 81, 62)
    check(T + "touch click sound file", any(p.endswith("fx_click.wav") for p in played(d)), played(d)[-3:])
    check(T + "all played sound files exist", not any("missing" in e for e in d.sim.errors), d.sim.errors[-2:])
    d.start("servos"); d.tap(404, 258); d.tap(*YES)
    check(T + "voice: channel test on", any(p.endswith("pl/cht_on.wav") for p in played(d)))
    d.tap(404, 258)
    check(T + "voice: channel test off", any(p.endswith("pl/cht_off.wav") for p in played(d)))

    # ---------------------------------------------------------------- telemetry recorder
    d = Driver(w, h)
    V = d.sim.data["values"]
    d.start("telemetry")
    for _ in range(60): d.frame()
    tl = d.L.globals().PL18TEL
    check(T + "sensor roles discovered", tl["src"]["alt"] == "Alt" and tl["src"]["rxbt"] == "RxBt" and tl["src"]["vspd"] == "VSpd")
    check(T + "recorder samples", tl["count"] >= 10, tl["count"])
    d.shot("t_centre")
    # climb + move north-east 400 m, rx battery sags
    for k in range(40):
        V["Alt"] = 87 + k * 3; V["RxBt"] = 7.4 - k * 0.01
        V["GPS"] = {"lat": 52.2297 + k * 0.0001, "lon": 21.0122 + k * 0.0001}
        for _ in range(5): d.frame()
    check(T + "GPS home + trail", tl["home"] is not None and len(tl["trail"]) > 20)
    dist = d.L.eval("(function() local T=PL18TEL; return (T.distBrg(T.home, T.pos)) end)()")
    check(T + "GPS distance ~ 515 m", 480 < dist < 560, dist)
    d.tap(80, 80)                                   # first tile -> graph
    d.shot("t_graph")
    d.tap(400, 120)
    check(T + "graph cursor", top_st(d)["cur"] is not None)
    # radar + find
    d.start("radar")
    for _ in range(3): d.frame()
    d.shot("t_radar")
    d.tap(396, 221)
    check(T + "find model mode", top_st(d)["find"] is True)
    for _ in range(3): d.frame()
    d.shot("t_find")
    check(T + "find speaks distance", any(p.startswith("num:") for p in played(d)))
    d.tap(290, 221); d.tap(*YES)
    check(T + "set home", d.L.eval("PL18TEL.home.lat") == d.L.eval("PL18TEL.pos.lat"))
    # vario
    d.start("vario"); d.frame(); d.shot("t_vario")
    d.tap(*TOGGLE)
    check(T + "audio vario SF", any(d.db(f"cf[{i}] and MOCKDB.cf[{i}].func") == 16 for i in range(64)))
    # flight: link lost for >15 s ends it, report saved + spoken
    for _ in range(150): d.frame()
    V["RQly"] = 0
    d.sim.data["rssi"] = 0
    for _ in range(25):
        for _ in range(8): d.frame()
    check(T + "flight finished -> report", tl["report"] is not None and tl["report"]["dur"] >= 30, tl["report"] and tl["report"]["dur"])
    hist = d.L.eval("#PL18TEL.history()")
    check(T + "flight history saved", hist == 1, hist)
    rep = tl["report"]
    check(T + "report stats (alt max / rx min)", rep["alt"] >= 200 and rep["rx"] <= 7.05, (rep["alt"], rep["rx"]))
    d.start("report"); d.frame(); d.shot("t_report")
    d.tap(335, 257)
    check(T + "report spoken", any(p.endswith("pl/report.wav") for p in played(d)) and any(p.startswith("dur:") for p in played(d)))

    # ---------------------------------------------------------------- automatic report in the main widget
    d2 = Driver(w, h)
    wd = d2.sim.load_widget("/WIDGETS/PL18Main/main.lua")
    inst = wd["create"](d2.L.table_from({"x": 0, "y": 0, "w": w, "h": h}), d2.L.table_from({}))
    d2.L.execute("PL18TEL = nil")
    for _ in range(60):
        d2.sim.clock += 50; wd["refresh"](inst)
    d2.sim.data["values"]["RQly"] = 0; d2.sim.data["rssi"] = 0
    for _ in range(40):
        d2.sim.clock += 50; wd["refresh"](inst)
    check(T + "widget opens flight report after landing", inst["app"] is not None)
    check(T + "widget speaks report", any(p.endswith("pl/report.wav") for p in played(d2)))
    d2.sim.clock += 10; wd["refresh"](inst); d2.shot("t_autoreport")

    # ---------------------------------------------------------------- flight log viewer
    d = Driver(w, h)
    logs = os.path.join(d.sim.cfgdir, "LOGS"); os.makedirs(logs, exist_ok=True)
    with open(os.path.join(logs, "TX16S01-2026-12-27.csv"), "w") as f:
        f.write("Date,Time,1RSS(dB),RQly(%),RxBt(V),Alt(m),GPS,Rud,Ele\n")
        for k in range(3000):
            s = k * 0.1
            f.write("2026-12-27,12:%02d:%06.3f,-60,100,%.2f,%d,52.1 21.0,%d,0\n" % (int(s // 60), s % 60, 7.4 - k * 0.0002, int(100 * abs(((k % 600) - 300)) / 300), k % 200 - 100))
    d.start("logview")
    for _ in range(400):
        d.frame()
        if not top_st(d)["loading"] and top_st(d)["col"]: break
    st = top_st(d)
    check(T + "log header parsed", st["header"] is not None and st["header"][6] == "Alt(m)")
    check(T + "log loaded + decimated", st["lines"] == 3000 and 300 <= len(st["vals"]) <= 1000, (st["lines"], len(st["vals"])))
    check(T + "log default column = Alt", st["col"] == 6)
    d.tap(200, 120)
    check(T + "log cursor", st["cur"] is not None)
    d.shot("t_log")
    d.tap(168, 257); d.key(PREV); d.key(ENTER)      # Column picker: one up from Alt = RxBt
    for _ in range(400):
        d.frame()
        if not top_st(d)["loading"]: break
    st = top_st(d)
    check(T + "log column switch", st["header"][st["col"]] == "RxBt(V)" and abs(st["vals"][1] - 7.4) < 0.01, st["col"])
    d.tap(278, 257)
    check(T + "log replay", st["play"] is True)
    for _ in range(20): d.frame()
    check(T + "replay cursor moves", (st["cur"] or 0) > 1)

    # ---------------------------------------------------------------- voice alerts + alarms
    d = Driver(w, h)
    d.start("voice"); d.tap(225, 259)
    sf = d.L.eval("(function() for i=0,63 do local c=MOCKDB.cf[i]; if c and c.func==11 then return i end end end)()")
    check(T + "voice alert SF (Play track)", sf is not None and len(d.db(f"cf[{sf}].name")) <= 6, sf)
    d.shot("t_voicealert")
    d.key(EXIT)
    d.start("alarm"); d.tap(240, row(1)); d.tap(400, row(1))
    rx = d.L.eval("(function() for i=0,63 do local c=MOCKDB.cf[i]; if c and c.func==11 and c.name=='p18rxl' then return i end end end)()")
    check(T + "RX battery alarm speaks Polish", rx is not None)
    d.start("thrcut"); d.tap(*TOGGLE)
    cut = d.L.eval("(function() for i=0,63 do local c=MOCKDB.cf[i]; if c and c.func==11 and c.name=='p18cut' then return i end end end)()")
    check(T + "throttle cut gets voice alert", cut is not None)
    d.tap(*TOGGLE); d.tap(*YES)
    cut = d.L.eval("(function() for i=0,63 do local c=MOCKDB.cf[i]; if c and c.func==11 and c.name=='p18cut' then return i end end end)()")
    check(T + "voice removed with throttle cut", cut is None)

    # ---------------------------------------------------------------- model wizard
    d = Driver(w, h)
    d.start("wizard"); d.frame(); d.shot("w_tpl")
    check(T + "wizard voice intro", any(p.endswith("wiz_start.wav") for p in played(d)))
    d.tap(58, 81)                                   # Trainer
    d.tap(392, 256); d.tap(392, 256)               # -> name -> build
    d.shot("w_build")
    d.tap(392, 256); d.tap(*YES)
    check(T + "wizard built trainer", d.outnames()[:4] == ["AILE", "ELEV", "THRO", "RUDD"], d.outnames())
    d.frame(); d.shot("w_dir")
    d.tap(387, 111)                                 # reverse first listed channel (AILE)
    check(T + "wizard reverse channel", d.db("out[0].revert") == 1)
    check(T + "wizard says reversed", any(p.endswith("wiz_rev.wav") for p in played(d)))
    for _ in range(4): d.tap(171, 256)              # Correct x4
    check(T + "wizard to rates", top_st(d)["step"] == 5, top_st(d)["step"])
    d.tap(200, 50 + 23)                             # Beginner
    d.shot("w_rates"); d.tap(392, 256)
    check(T + "rates: low + high lines", d.db("#MOCKDB.inputs[0]") == 2 and d.db("inputs[0][1].weight") == 50
          and d.db("inputs[0][2].weight") == 70 and d.db("inputs[0][2].curveValue") == 35, (d.db("#MOCKDB.inputs[0]")))
    d.tap(8 + 3 * 62 + 29, 92); d.tap(8 + 3 * 110 + 52, 163)      # 6 min, 2S LiPo
    d.shot("w_timer"); d.tap(392, 256)
    check(T + "timer 6 min", d.db("timers and nil") is None and d.sim.data["timers"][0].get("start") == 360, d.sim.data["timers"][0])
    ls = d.L.eval("PL18CFG.get('rxlow_ls', -1)")
    check(T + "RX alarm 7.0 V", ls >= 0 and d.db(f"ls[{ls}].v2") == 70, ls)
    d.shot("w_done")
    check(T + "wizard done", top_st(d)["step"] == 7 and any(p.endswith("wiz_done.wav") for p in played(d)))
    r = d.tap(392, 256)
    check(T + "wizard finish closes", r == "exit", r)
    # boat template
    d = Driver(w, h)
    d.start("wizard"); d.tap(58, 52 + 62 + 62 + 29) if False else None
    d.tap(6 + 3 * 111 + 52, 52 + 62 + 29)          # Boat NS / NSS (8th)
    d.tap(392, 256); d.tap(392, 256); d.tap(392, 256); d.tap(*YES)
    check(T + "wizard boat NS", d.outnames()[:2] == ["RUDD", "THRO"], d.outnames())


for (w, h) in RES:
    try:
        v5(w, h)
    except Exception as e:
        check(f"[{w}x{h}] v5 scenarios", False, e); traceback.print_exc()

bad = [n for n, ok in results if not ok]
print(f"\n{len(results) - len(bad)}/{len(results)} passed")
if bad:
    print("FAILED:", *bad, sep="\n  ")
    sys.exit(1)
