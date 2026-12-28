"""Exploratory 'new user' crawler: opens every page, taps a grid over the
whole screen, follows into sub-pages / dialogs one level deep, turns the
rotary and presses keys, and reports every Lua error, mock violation or
page that cannot be left.  Usage: crawl.py <sd> <w>x<h> [module ...]"""
import os, sys, time, traceback
SD = sys.argv[1]
W, H = map(int, sys.argv[2].split("x"))
ONLY = sys.argv[3:]
src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "test_v4.py")).read().split("for (w, h) in")[0]
sys.argv = [sys.argv[0], SD, "/tmp/crawl"]
exec(src)
if os.environ.get("EMPTY"):
    # brand new model: no inputs / mixes, no receiver, no telemetry sensors
    _data = preview.data
    def _empty(linked=False):
        d = _data(False)
        d["sensors"] = []
        for k in ("RxBt", "RQly", "Tmp1", "Alt", "VSpd", "GSpd", "Curr", "Capa", "Hdg", "Sats", "GPS"):
            d["values"].pop(k, None)
        return d
    preview.data = _empty
    _Drv = Driver
    class Driver(_Drv):
        def __init__(self, w, h):
            _Drv.__init__(self, w, h)
            self.L.execute("for k in pairs(MOCKDB.mixes) do MOCKDB.mixes[k] = nil end; for k in pairs(MOCKDB.inputs) do MOCKDB.inputs[k] = nil end")

EXTRA = ["telemetry", "radar", "vario", "logview", "report", "wizard", "voice", "tgraph"]
PAGES = [("menu", c) for c in ("custom", "flight", "model", "basic", "system")] + [(m, None) for m in MODULES + EXTRA if m not in MODULES or True]
seen = set()
PAGES = [p for p in PAGES if not (p in seen or seen.add(p))]
if ONLY:
    PAGES = [p for p in PAGES if p[0] in ONLY]

problems = []
VISITED = set()


def depth(d):
    return len(d.R["stack"])


def title(d):
    st = d.R["stack"]
    if len(st) == 0:
        return "<exit>"
    a = st[len(st)]["app"]
    return str(a["title"] or "?") if a else "?"


def reset(d, target):
    """leave dialogs and sub pages until we are back at depth target"""
    for _ in range(8):
        if d.R["modal"] is not None:
            d.key(EXIT)
            continue
        if depth(d) > target:
            d.key(EXIT)
            continue
        break
    return depth(d) == target and d.R["modal"] is None


def errs(d):
    e = [x for x in d.sim.errors if "missing" in x or "integer" in x or "error" in x.lower()]
    d.sim.errors.clear()
    return e


def act(d, fn, where):
    try:
        fn()
    except Exception as ex:
        msg = str(ex).split("\n")[0][:200]
        problems.append((where, "LUA ERROR", msg))
        return False
    e = errs(d)
    if e:
        problems.append((where, "MOCK", "; ".join(e)[:200]))
    return True


def crawl_page(name, arg, deep=True):
    d = Driver(W, H)
    where0 = f"{name}" + (f"({arg})" if arg else "")
    if not act(d, lambda: d.start(name, arg), where0 + " open"):
        return 0
    for _ in range(3):
        act(d, d.frame, where0 + " frame")
    base = depth(d)
    reached = 0
    step = 24
    for vy in range(30, 272, step):
        for vx in range(10, 480, step):
            where = f"{where0} tap({vx},{vy})"
            if depth(d) == 0:
                d = Driver(W, H); d.start(name, arg); d.frame(); base = depth(d)
            ok = act(d, lambda: d.tap(vx, vy), where)
            if not ok:
                d = Driver(W, H); d.start(name, arg); d.frame(); base = depth(d)
                continue
            for _ in range(2):
                act(d, d.frame, where + " +frame")
            if depth(d) == 0:          # home / exit is fine
                continue
            if depth(d) > base or d.R["modal"] is not None:
                reached += 1
                sub = title(d) if d.R["modal"] is None else "modal"
                if deep and name != "menu" and d.R["modal"] is None and (name, sub) not in VISITED:
                    VISITED.add((name, sub))
                    # poke the sub page lightly: a coarse grid, rotary, enter
                    sd = depth(d)
                    for sy in range(40, 272, 48):
                        for sx in range(30, 480, 60):
                            if depth(d) < sd:
                                break
                            act(d, lambda: d.tap(sx, sy), f"{where} > {sub} tap({sx},{sy})")
                            act(d, d.frame, f"{where} > {sub} frame")
                            if depth(d) > sd or d.R["modal"] is not None:
                                if not reset(d, sd):
                                    problems.append((f"{where} > {sub}", "STUCK", "cannot return with EXIT"))
                                    break
                    for k in (NEXT, NEXT, PREV, ENTER):
                        act(d, lambda: d.key(k), f"{where} > {sub} key")
                if depth(d) > 0 and not reset(d, base):
                    problems.append((where, "STUCK", f"cannot return to {where0} (depth {depth(d)})"))
                    d = Driver(W, H); d.start(name, arg); d.frame(); base = depth(d)
    # rotary / keys on the page itself
    for k in (NEXT, NEXT, NEXT, PREV, ENTER, EXIT):
        if depth(d) == 0:
            break
        act(d, lambda: d.key(k), where0 + " key")
    return reached


t0 = time.time()
for name, arg in PAGES:
    n = crawl_page(name, arg)
    print(f"{name:12s} {str(arg or ''):8s} sub-pages/dialogs reached: {n:3d}   problems so far: {len(problems)}   {time.time() - t0:5.0f}s", flush=True)

print("\n==== PROBLEMS ====")
uniq = {}
for where, kind, msg in problems:
    key = (kind, msg)
    uniq.setdefault(key, []).append(where)
for (kind, msg), wh in sorted(uniq.items(), key=lambda x: -len(x[1])):
    print(f"[{kind}] x{len(wh)}  {msg}\n      e.g. {wh[0]}")
print(f"\n{len(uniq)} distinct problems")
