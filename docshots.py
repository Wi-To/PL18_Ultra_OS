"""Polish screenshots for the HTML manual: docshots.py <out> [w h]"""
import os, sys
OUTD = sys.argv[1]; W = int(sys.argv[2]) if len(sys.argv) > 2 else 800; H = int(sys.argv[3]) if len(sys.argv) > 3 else 480
os.environ.setdefault("MOCK_RADIO", "lang=pl")
src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "test_v4.py")).read().split("for (w, h) in")[0]
sys.argv = [sys.argv[0], "pkg", OUTD]
exec(src)
import preview
os.makedirs(OUTD, exist_ok=True)
def snap(d, n): d.sim.snapshot(os.path.join(OUTD, n + ".png"))
# home screen widget
sim = Sim(W, H, "pkg", preview.data()); Lw = sim.L
wd = sim.load_widget("/WIDGETS/PL18Main/main.lua")
inst = wd["create"](Lw.table_from({"x": 0, "y": 0, "w": W, "h": H}), Lw.table_from({"PlaneArt": 1, "ThrCut": 0, "IdleUp": 0, "Sensor1": 0, "Sensor2": 0}))
for _ in range(30): sim.clock += 10; wd["refresh"](inst, 0, None)
sim.snapshot(os.path.join(OUTD, "home.png"))
d = Driver(W, H); g = d.L.globals(); g.A = d.A
d.L.execute('''local S = A.MSW; local CF = A.CF; S.load(true)
 local n = {"Światła nawig.|9|0|0|0|0","Syrena|10|1|0|0|0","Reflektor|11|0|0|0|0","Pompa|12|0|0|0|0","Radar|13|0|0|0|0","Kotwica|14|0|0|0|0","Dym|15|0|0|0|0","Flagi|16|0|0|0|0"}
 for i, v in ipairs(n) do CF.set("msw" .. i, v) end
 CF.set("msws1", "Port|5|0|0"); CF.set("msws2", "Noc|13|2|0"); CF.set("msws3", "Rejs|1|0|0")
 S.load(true); S.set(1, true); S.set(3, true); S.set(5, true)''')
def page(name, shot, arg=None, frames=6):
    if arg is None: d.start(name)
    else: d.start(name, arg)
    for _ in range(frames): d.frame()
    snap(d, shot)
for c in ("custom", "flight", "pro", "model", "basic", "system"):
    page("menu", "menu_" + c, c, 20)
for m in ("msw", "drive", "sail", "pack", "race", "check", "audit", "scalespd", "assist", "map", "gv", "seq", "mpos",
          "servoset", "backup", "lang", "safety", "pin", "servos", "mixes", "dr", "curves", "timer", "telemetry", "radar",
          "vario", "report", "wizard", "voice", "sf", "failsafe", "condition"):
    try: page(m, m)
    except Exception as e: print("skip", m, e)
d.start("msw"); d.frame(); d.tap(169, 39); d.frame(); snap(d, "msw_scenes")
d.start("msw"); d.frame(); d.tap(280, 39); d.frame(); snap(d, "msw_signals")
d.start("drive"); d.frame(); d.tap(200, 78); [d.frame() for _ in range(6)]; snap(d, "drive_cruise")
d.start("drive"); d.frame(); d.tap(200, 114); [d.frame() for _ in range(6)]; snap(d, "drive_esc")
print("errors", d.sim.errors[:5])
