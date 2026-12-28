"""Screenshots of key pages in a given language: langshots.py <sd> <out> <w>x<h>"""
import os, sys
SD, OUTD, RES = sys.argv[1], sys.argv[2], sys.argv[3]
W, H = map(int, RES.split("x"))
src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "test_v4.py")).read().split("for (w, h) in")[0]
sys.argv = [sys.argv[0], SD, OUTD]
exec(src)
d = Driver(W, H)
for c in ("pro", "system"):
    d.start("menu", c); d.shot("L_menu_" + c)
for m in ("msw", "drive", "sail", "pack", "race", "check", "audit", "assist", "servos", "mixes", "lang", "timer", "safety", "gv"):
    try:
        d.start(m); d.shot("L_" + m)
    except Exception as e:
        print(m, e)
print("ok")
