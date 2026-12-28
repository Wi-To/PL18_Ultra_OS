import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "test_v4.py")).read().split("for (w, h) in")[0]
sys.argv = [sys.argv[0], sys.argv[1] if len(sys.argv) > 1 else "pkg", "/tmp/wiz"]
exec(src)
os.makedirs("/tmp/wiz", exist_ok=True)
NAMES = ["Trainer", "Aerobatic 3D", "Flying wing", "V-tail plane", "Thermal glider", "Glider DLG/F3K", "Helicopter",
         "Boat NS / NSS", "Boat 2 motors", "Car / crawler", "Multicopter", "Tracked robot"]
bad = 0
for (w, h) in ((480, 272), (800, 480)):
    for k in range(12):
        d = Driver(w, h)
        try:
            d.start("wizard"); d.frame()
            col, row_ = k % 4, k // 4
            d.tap(6 + col * 111 + 52, 54 + row_ * 61 + 28)
            assert d.R["stack"][1]["st"]["tpl"] == k + 1, "template select"
            d.tap(392, 256); d.tap(392, 256); d.tap(392, 256); d.tap(*YES)
            st = d.R["stack"][1]["st"]
            assert st["step"] == 4, f"build step {st['step']}"
            names = [n for n in d.outnames() if n]
            steps = 0
            for _ in range(8):
                if st["step"] != 4: break
                d.frame(); d.shot(f"dir_{k}_{steps}")
                d.tap(171, 256) if st["chs"] is not None and len(st["chs"]) else d.tap(392, 256)
                steps += 1
            assert st["step"] == 5, f"stuck in directions ({st['step']})"
            d.tap(392, 256)        # rates
            d.tap(392, 256)        # timer/alarm
            assert st["step"] == 7, f"end step {st['step']}"
            errs = [e for e in d.sim.errors if "missing" in e or "integer" in e]
            assert not errs, errs[:2]
            print(f"ok  {w}x{h} {NAMES[k]:16s} channels={names}  checks={steps}")
        except Exception as e:
            bad += 1
            print(f"FAIL {w}x{h} {NAMES[k]}: {str(e)[:300]}")
print("bad", bad)
