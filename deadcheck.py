"""Dead-control finder: records every button / value box / pill / checkbox a
page draws, taps the centre of each one on a fresh page and reports the
controls where nothing happens (no screen change, no model change, no sound,
no new page or dialog).  Usage: deadcheck.py <sd> [module ...]"""
import os, sys, hashlib
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
SD = sys.argv[1]
ONLY = sys.argv[2:]
src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "test_v4.py")).read().split("for (w, h) in")[0]
sys.argv = [sys.argv[0], SD, "/tmp/dead"]
exec(src)
EXTRA = ["telemetry", "radar", "vario", "logview", "report", "wizard", "voice"]
PAGES = [m for m in MODULES + EXTRA]
PAGES = list(dict.fromkeys(PAGES))
if ONLY:
    PAGES = [p for p in PAGES if p in ONLY]

HOOK = r"""
local U = PL18_U
if U and not U._hooked then
  U._hooked = true
  PL18_RECTS = {}
  local function wrap(name, fx)
    local f = U[name]
    U[name] = function(...)
      local a = { ... }
      local x, y, w, h, label = fx(a)
      if x then PL18_RECTS[#PL18_RECTS + 1] = { x = x, y = y, w = w, h = h, kind = name, label = tostring(label or "") } end
      return f(...)
    end
  end
  wrap("button", function(a) return a[1], a[2], a[3], a[4], a[5] end)
  wrap("box", function(a) return a[1], a[2], a[3], a[4], a[5] end)
  wrap("pill", function(a) return a[1], a[2], a[3], a[4], a[5] end)
  wrap("checkbox", function(a) return a[1] - 10, a[2] - 10, 20, 20, "checkbox" end)
end
"""


def state(d):
    img = hashlib.md5(d.sim.img.tobytes()).hexdigest()
    db = d.L.eval("""(function()
      local out = {}
      local function ser(t, depth)
        if depth > 6 then return "" end
        if type(t) ~= "table" then return tostring(t) end
        local keys = {}
        for k in pairs(t) do keys[#keys + 1] = tostring(k) end
        table.sort(keys)
        local s = {}
        for _, k in ipairs(keys) do
          local v = t[k]; if v == nil then v = t[tonumber(k)] end
          s[#s + 1] = k .. "=" .. ser(v, depth + 1)
        end
        return "{" .. table.concat(s, ",") .. "}"
      end
      return ser(MOCKDB, 0)
    end)()""")
    return img, hashlib.md5(db.encode()).hexdigest()


def fresh(page):
    d = Driver(480, 272)
    d.L.execute('PL18CFG = PL18CFG or loadScript("/SCRIPTS/PL18/cfg.lua")(); PL18CFG.gset("anim", "0"); PL18LIB._anim = nil')
    d.L.globals().PL18_U = d.A["U"]
    d.start(page)
    return d


SUBS = []
SEEN = set()


def check_controls(label, open_fn):
    d = open_fn()
    d.L.execute(HOOK); d.L.execute("PL18_RECTS = {}"); d.frame()
    rects = d.L.eval("PL18_RECTS")
    items = list(dict.fromkeys((rects[i]["kind"], rects[i]["label"], rects[i]["x"], rects[i]["y"], rects[i]["w"], rects[i]["h"]) for i in range(1, len(rects) + 1)))
    n = 0
    for kind, lab, x, y, w, h in items:
        if w < 6 or h < 6: continue
        d = open_fn()
        if d is None: continue
        for _ in range(3): d.frame()
        before = state(d); np_ = len(d.sim.data.get("played", [])); dep = len(d.R["stack"])
        r = d.tap(x + w / 2, y + h / 2)
        for _ in range(3): d.frame()
        if not (before != state(d) or len(d.sim.data.get("played", [])) > np_ or len(d.R["stack"]) != dep or d.R["modal"] is not None or r == "exit"):
            dead.append((label, kind, lab, int(x + w / 2), int(y + h / 2)))
        n += 1
    return n


# find the U table: apps exposes ui via A.U? fall back to loading ui into a global
dead = []
for page in PAGES:
    d = fresh(page)
    d.L.execute(HOOK)
    d.L.execute("PL18_RECTS = {}")
    d.frame();
    rects = d.L.eval("PL18_RECTS")
    items = []
    for i in range(1, len(rects) + 1):
        r = rects[i]
        items.append((r["kind"], r["label"], r["x"], r["y"], r["w"], r["h"]))
    items = list(dict.fromkeys(items))
    for kind, label, x, y, w, h in items:
        if w < 6 or h < 6:
            continue
        cx, cy = x + w / 2, y + h / 2
        d = fresh(page)
        d.L.execute(HOOK)
        for _ in range(3): d.frame()
        before = state(d)
        n_played = len(d.sim.data.get("played", []))
        depth0 = len(d.R["stack"])
        r = d.tap(cx, cy)
        for _ in range(3): d.frame()
        after = state(d)
        played = len(d.sim.data.get("played", [])) > n_played
        changed = before != after or played or len(d.R["stack"]) != depth0 or d.R["modal"] is not None or r == "exit"
        if not changed:
            dead.append((page, kind, label, int(cx), int(cy)))
        if len(d.R["stack"]) > depth0 and d.R["modal"] is None:
            st = d.R["stack"]; t = str(st[len(st)]["app"]["title"] or "?")
            if (page, t) not in SEEN:
                SEEN.add((page, t)); SUBS.append((page, cx, cy, t))
    print(f"{page:12s} controls: {len(items):3d}   dead so far: {len(dead)}", flush=True)

# second level: every sub page reached from a control
for page, cx, cy, t in SUBS:
    def opener(page=page, cx=cx, cy=cy):
        d = fresh(page)
        for _ in range(2): d.frame()
        d.tap(cx, cy)
        for _ in range(30): d.frame()
        return d
    n = check_controls(f"{page}>{t}", opener)
    print(f"  {page}>{t:20s} controls: {n:3d}   dead so far: {len(dead)}", flush=True)

print("\n==== CONTROLS WITH NO REACTION ====")
for p in dead:
    print("  %-12s %-8s %-28s at (%d,%d)" % p)
print(len(dead), "dead controls")
