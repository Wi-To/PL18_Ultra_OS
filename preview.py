"""Render previews of every page / app at 480x272 and 800x480 through the
Lua mock, and fail loudly on any Lua error."""
import os, sys, shutil, traceback
from sim import Sim

SD = sys.argv[1] if len(sys.argv) > 1 else "pkg"
OUT = sys.argv[2] if len(sys.argv) > 2 else "previews"
os.makedirs(OUT, exist_ok=True)


def data(linked=True):
    fid = {"ch3": 1001, "tx-voltage": 1002, "RxBt": 1003, "s1": 1004, "s2": 1005, "ls": 1006, "rs": 1007,
           "6pos": 1008, "rud": 1010, "ele": 1011, "thr": 1012, "ail": 1013,
           "trim-rud": 1020, "trim-ele": 1021, "trim-thr": 1022, "trim-ail": 1023, "trim-t5": 1024, "trim-t6": 1025,
           "RQly": 1030, "sa": 1040, "sb": 1041, "sc": 1042, "sd": 1043, "se": 1044, "sf": 1045, "sg": 1046, "sh": 1047, "gv9": 1050}
    ids = {1001: -1004, 1002: 7.9, 1003: 7.4 if linked else 0, 1004: -983, 1005: 360, 1006: 0, 1007: -400, 1008: -400,
           1010: 0, 1011: -1024, 1012: 210, 1013: 520, 1020: 0, 1021: 120, 1022: -60, 1023: 245, 1024: 0, 1025: 0,
           1030: 100 if linked else 0,
           1040: -1024, 1041: 0, 1042: 1024, 1043: -1024, 1044: 0, 1045: 1024, 1046: -1024, 1047: -1024}
    if not linked:
        fid = {k: v for k, v in fid.items() if k not in ("RxBt", "RQly")}
    return {
        "fieldids": fid, "ids": ids,
        "values": {"tx-voltage": 7.9, "RxBt": 7.4, "RQly": 100, "Tmp1": 26.7, "Alt": 87.0, "VSpd": 1.6, "GSpd": 54.0,
                   "Curr": 12.4, "Capa": 640, "Hdg": 60, "Sats": 11, "GPS": {"lat": 52.2297, "lon": 21.0122}},
        "rssi": 98 if linked else 0, "fm": 0, "fmname": "Normal", "modelname": "TX16S01",
        "timers": [{"value": 0, "start": 0, "name": "", "mode": 1, "switch": 0},
                   {"value": 300, "start": 300, "name": "", "mode": 1, "switch": 0},
                   {"value": 0}],
        "outputs": [0, 0, -1024, 12] + [0] * 28,
        "sensors": [{"name": "RxBt", "unit": 1, "prec": 1}, {"name": "RQly", "unit": 13, "prec": 0},
                    {"name": "Tmp1", "unit": 11, "prec": 1}, {"name": "1RSS", "unit": 29, "prec": 0},
                    {"name": "Alt", "unit": 9, "prec": 0}, {"name": "VSpd", "unit": 5, "prec": 1}, {"name": "GSpd", "unit": 7, "prec": 0},
                    {"name": "Curr", "unit": 2, "prec": 1}, {"name": "Capa", "unit": 14, "prec": 0}, {"name": "GPS", "unit": 0, "prec": 0},
                    {"name": "Hdg", "unit": 20, "prec": 0}, {"name": "Sats", "unit": 0, "prec": 0}],
        "charging": 0,
    }


def run_widget(w, h, path, opts, events=(None,), tag="", d=None, app=None):
    sim = Sim(w, h, SD, d or data())
    L = sim.L
    try:
        wd = sim.load_widget(path)
        zone = L.table_from({"x": 0, "y": 0, "w": w, "h": h})
        o = L.table_from(opts)
        inst = wd["create"](zone, o)
        if app:
            apps = L.globals().loadScript("/SCRIPTS/PL18/apps.lua")()(L.globals().loadScript("/SCRIPTS/PL18/lib.lua")())
            r = apps["start"](app)
            for ev in events:
                sim.clock += 10
                r["run"](ev[0] if ev else 0, L.table_from(ev[1]) if ev and len(ev) > 1 else None)
        else:
            for ev in events:
                sim.clock += 10
                if ev is None:
                    wd["refresh"](inst)
                else:
                    wd["refresh"](inst, ev[0], L.table_from(ev[1]) if len(ev) > 1 else None)
        out = os.path.join(OUT, f"{tag}_{w}x{h}.png")
        sim.snapshot(out)
        msg = f"ok   {tag:24s} {w}x{h}  bitmaps={sim.bmp_mem // 1024} kB"
        if sim.errors:
            msg += "  WARN " + "; ".join(sim.errors)
        print(msg)
        return True
    except Exception as e:
        print(f"FAIL {tag} {w}x{h}: {e}")
        traceback.print_exc()
        return False


if __name__ == "__main__":
    ok = True
    for (w, h) in ((480, 272), (800, 480)):
        ok &= run_widget(w, h, "/WIDGETS/PL18Main/main.lua", {"ThrCut": 0, "IdleUp": 0, "Sensor1": 0, "Sensor2": 0, "PlaneArt": 1}, tag="main")
        ok &= run_widget(w, h, "/WIDGETS/PL18Main/main.lua", {"ThrCut": 0, "IdleUp": 0, "Sensor1": 0, "Sensor2": 0, "PlaneArt": 1}, tag="main_nolink", d=data(False))
        ok &= run_widget(w, h, "/WIDGETS/PL18Left/main.lua", {}, tag="left")
        ok &= run_widget(w, h, "/WIDGETS/PL18Gauge/main.lua", {"Source1": 0, "Source2": 0, "Source3": 0, "Source4": 0}, tag="gauge")
        ok &= run_widget(w, h, "/WIDGETS/PL18Timer/main.lua", {}, tag="timer")
        for app in ("menu", "servos", "sensor", "timer", "trims", "switch", "rf", "model", "about"):
            ok &= run_widget(w, h, "/WIDGETS/PL18Left/main.lua", {}, tag="app_" + app, app=app)
    # tool script + interaction sequences
    for (w, h) in ((480, 272), (800, 480)):
        sim = Sim(w, h, SD, data())
        try:
            t = sim.L.globals().loadScript("/SCRIPTS/TOOLS/PL18 Menu.lua")()
            t["init"]()
            for ev in (0, 0x1003, 0x1003, 0x1002, 0):   # next, next, enter -> Timer app
                sim.clock += 10
                r = t["run"](ev, None)
            sim.snapshot(os.path.join(OUT, f"tool_{w}x{h}.png"))
            print("ok   tool", w, h, "ret", r)
        except Exception as e:
            ok = False; print("FAIL tool", e); traceback.print_exc()
        # home: touch Menu tile in full screen, then tap Disp servos
        d = data(); sim = Sim(w, h, SD, d); L = sim.L
        try:
            wd = sim.load_widget("/WIDGETS/PL18Main/main.lua")
            inst = wd["create"](L.table_from({"x": 0, "y": 0, "w": w, "h": h}), L.table_from({"PlaneArt": 1, "ThrCut": 0, "IdleUp": 0, "Sensor1": 0, "Sensor2": 0}))
            sx, sy = w / 480, h / 272
            seq = [(0x3001, {"x": int(175*sx), "y": int(216*sy)}), (0x3004, {"x": int(175*sx), "y": int(216*sy), "tapCount": 1}),
                   (0, None), (0x3004, {"x": int(48*sx), "y": int(54*sy), "tapCount": 1}), (0, None)]
            for ev, ts in seq:
                sim.clock += 10
                wd["refresh"](inst, ev, L.table_from(ts) if ts else None)
            sim.snapshot(os.path.join(OUT, f"touch_servos_{w}x{h}.png"))
            # back with EXIT twice -> home
            for ev in (0x1001, 0x1001, 0):
                sim.clock += 10; wd["refresh"](inst, ev, None)
            sim.snapshot(os.path.join(OUT, f"touch_back_{w}x{h}.png"))
            # timer widget: tap -> start (mode toggle), long press -> reset
            tw = sim.load_widget("/WIDGETS/PL18Timer/main.lua")
            ti = tw["create"](L.table_from({"x": 0, "y": 0, "w": w, "h": h}), L.table_from({}))
            tp = {"x": int(300*sx), "y": int(80*sy), "tapCount": 1}
            tw["refresh"](ti, 0x3001, L.table_from(tp)); tw["refresh"](ti, 0x3004, L.table_from(tp))
            print("ok   touch", w, h, "timer0 mode after tap:", d["timers"][0].get("mode"))
        except Exception as e:
            ok = False; print("FAIL touch", e); traceback.print_exc()
    print("ALL OK" if ok else "ERRORS")
