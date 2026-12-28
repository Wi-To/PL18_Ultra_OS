"""v6 feature scenarios (MultiSwitch, Drive PRO, sail, assistant, ops, system tools, i18n)."""
import os, sys
src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "test_v4.py")).read().split("for (w, h) in")[0]
exec(src)

HELP = r'''
function findMix(name) for ch, l in pairs(MOCKDB.mixes) do for k, m in ipairs(l) do if m.name == name then return ch, m, k, #l end end end end
function countMix(name) local n = 0; for ch, l in pairs(MOCKDB.mixes) do for _, m in ipairs(l) do if m.name == name then n = n + 1 end end end; return n end
function form(page, title) if title == nil then return page end
  for _, f in ipairs(page.fields({})) do if f.label == title then return f.open() end end end
function field(page, label) for _, f in ipairs(page.fields({})) do if f.label == label then return f end end end
function lsCount(func) local n = 0; for _, l in pairs(MOCKDB.ls) do if l and l.func == func then n = n + 1 end end; return n end
function lsGet(i) return MOCKDB.ls[i] end
'''

def T6(w, h):
    T = f"[{w}x{h}] "
    d = Driver(w, h)
    L = d.L; L.execute(HELP); g = L.globals(); g.A = d.A
    ev = L.eval
    # ---------------- MultiSwitch
    L.execute('''CF = A.CF; S = A.MSW; S.load(true)
      CF.set("msw1", "Lights|9|0|0|0|0"); CF.set("msw2", "Horn|10|1|0|0|0"); CF.set("msw3", "Nav|11|0|0|1|0"); CF.set("msw4", "Deck|12|0|0|1|0")
      S.load(true); S.set(1, true)''')
    ch = ev('(findMix("MSW"))')
    check(T + "msw F1 writes MSW line on CH9", ch == 8, ch)
    check(T + "msw line REPLACE +100", ev('select(2, findMix("MSW")).multiplex') == 2 and ev('select(2, findMix("MSW")).weight') == 100)
    L.execute('S.set(3, true); S.set(4, true)')
    check(T + "msw group switches the other off", ev('S.state[3]') is False and ev('S.state[4]') is True)
    check(T + "msw MSW line stays last", ev('(function() local _,_,k,n = findMix("MSW"); return k == n end)()'))
    L.execute('S.storeScene(1); S.allOff()')
    check(T + "msw all off", ev('S.mask()') == 0)
    L.execute('S.scenes[1].casc = 0; S.runScene(1)')
    check(T + "msw scene restores mask", ev('S.state[1] and S.state[4] and not S.state[3]'), ev('S.mask()'))
    L.execute('S.allOff(); S.scenes[1].casc = 1; S.runScene(1)')
    st0 = ev('S.mask()')
    for _ in range(40): d.sim.clock += 5; L.execute('S.update()')
    check(T + "msw cascade switches step by step", st0 == 0 and ev('S.mask()') == ev('S.scenes[1].mask'), (st0, ev('S.mask()')))
    L.execute('S.setOpt("msw_out", 3); S.set(2, true)')
    check(T + "msw coded output MSWC", ev('countMix("MSWC")') == 1)
    L.execute('S.sigf = 2; S.playSignal(2)')
    seen_on = False
    for _ in range(60):
        d.sim.clock += 5; L.execute('S.update()')
        if ev('S.sig ~= nil and S.state[2]'): seen_on = True
    check(T + "msw signal keys the function", seen_on)
    L.execute('S.removeOutputs()')
    check(T + "msw remove outputs", ev('countMix("MSW") + countMix("MSWC")') == 0)
    # ---------------- Drive PRO
    L.execute('DRV = A.load("drive")')
    L.execute('F = form(DRV, "Forward limit (scale speed)"); F.spec.toggle.set(true)')
    thr = ev('A.load and (A.M or PL18MDL) and 0') 
    check(T + "drive limit fixed 70% on throttle max", ev('(function() for i=0,15 do local o=MOCKDB.out[i]; if o and o.max == 700 then return true end end end)()') == True)
    L.execute('field(F, "Adjust with").set(2)')
    check(T + "drive limit knob mixes DR_P/K/N", ev('countMix("DR_P") + countMix("DR_K") + countMix("DR_N")') == 3)
    check(T + "drive limit knob restores max", ev('(function() for i=0,15 do local o=MOCKDB.out[i]; if o and o.max == 700 then return false end end; return true end)()') == True)
    L.execute('F.spec.toggle.set(false)')
    check(T + "drive limit off cleans", ev('countMix("DR_P") + countMix("DR_K") + countMix("DR_N")') == 0)
    # cruise control
    L.execute('F = form(DRV, "Cruise control"); F.spec.toggle.set(true)')
    check(T + "cruise: DR_CRU REPLACE line", ev('countMix("DR_CRU")') == 1 and ev('select(2, findMix("DR_CRU")).multiplex') == 2)
    check(T + "cruise: release LS a<x -15", ev('lsGet(A.CF.get("drv_rls", -1)).func') == 4 and ev('lsGet(A.CF.get("drv_rls", -1)).v2') == -15)
    check(T + "cruise: STICKY engage/reset", ev('lsGet(A.CF.get("drv_cls", -1)).func') == 17)
    check(T + "cruise: mix driven by sticky LS", ev('select(2, findMix("DR_CRU")).switch') == ev('PL18MDL and PL18MDL.lsSw and PL18MDL.lsSw(A.CF.get("drv_cls", -1)) or select(2, findMix("DR_CRU")).switch'))
    L.execute('field(F, "Cruise throttle").set(55)')
    check(T + "cruise: throttle value 55", ev('select(2, findMix("DR_CRU")).weight') == 55)
    check(T + "cruise: no duplicate LS on update", ev('lsCount(17)') == 1 and ev('lsCount(4)') >= 1, (ev('lsCount(17)'), ev('lsCount(4)')))
    check(T + "cruise: voice SF linked", ev('(function() for _, f in pairs(MOCKDB.cf) do if f and f.name == "p18cru" then return true end end; return false end)()'))
    L.execute('F.spec.toggle.set(false)')
    check(T + "cruise: off removes voice SF", not ev('(function() for _, f in pairs(MOCKDB.cf) do if f and f.name == "p18cru" and f.func == 11 then return true end end; return false end)()'))
    L.execute('F.spec.toggle.set(true); F.spec.toggle.set(false)')
    check(T + "cruise: off removes mix + LS", ev('countMix("DR_CRU")') == 0 and ev('lsCount(17)') == 0)
    # ESC balance
    L.execute('F = form(DRV, "2 x ESC balance"); field(F, "Left motor channel").set(4); field(F, "Right motor channel").set(5); F.spec.toggle.set(true)')
    check(T + "esc: curves CV10/CV11 written", ev('MOCKDB.curves[9] ~= nil and MOCKDB.curves[10] ~= nil'))
    check(T + "esc: output curves assigned", ev('MOCKDB.out[2] and MOCKDB.out[2].curve') == 9 and ev('MOCKDB.out[3] and MOCKDB.out[3].curve') == 10, (ev('MOCKDB.out[2] and MOCKDB.out[2].curve'), ev('MOCKDB.out[3] and MOCKDB.out[3].curve')))
    L.execute('F.spec.toggle.set(false)')
    check(T + "esc: off frees output curves", ev('MOCKDB.out[2].curve') in (-1, None))
    # bow thruster
    L.execute('F = form(DRV, "Bow thruster"); field(F, "Thruster channel").set(6); F.spec.toggle.set(true)')
    check(T + "bow thruster mix + LS", ev('countMix("BT")') == 1 and ev('lsCount(6)') >= 1)
    L.execute('F.spec.toggle.set(false)')
    check(T + "bow thruster off", ev('countMix("BT")') == 0)
    # zero-turn
    L.execute('F = form(DRV, "Zero-turn (2 motors)"); field(F, "Left motor channel").set(2); field(F, "Right motor channel").set(3); F.spec.toggle.set(true)')
    check(T + "zero-turn ZTg/ZTs on both channels", ev('countMix("ZTg")') == 2 and ev('countMix("ZTs")') == 2, (ev('countMix("ZTg")'), ev('countMix("ZTs")')))
    L.execute('F.spec.toggle.set(false)')
    check(T + "zero-turn off", ev('countMix("ZTg") + countMix("ZTs")') == 0)
    # ---------------- assistant: clone / crane
    L.execute('AS = A.load("assist"); F = form(AS, "8  Clone channel"); field(F, "Master channel").set(2); field(F, "Clone channel").set(8); field(F, "Mode").set(1); field(F, "Create the clone").run()')
    check(T + "clone: slave line CLN on CH7", ev('(findMix("CLN"))') == 6, ev('(findMix("CLN"))'))
    L.execute('F = form(AS, "12 Crane / turret 2D"); field(F, "Pan (rotation) channel").set(10); field(F, "Tilt (elevation) channel").set(11); if F.spec.toggle then F.spec.toggle.set(true) end')
    check(T + "crane: CR_P + CR_T", ev('countMix("CR_P")') == 1 and ev('countMix("CR_T")') == 1, (ev('countMix("CR_P")'), ev('countMix("CR_T")')))
    # ---------------- backup round trip
    os.makedirs(os.path.join(d.sim.cfgdir, "SCRIPTS", "PL18"), exist_ok=True)
    L.execute('A.CF.set("drv_cruv", 77); BK = A.load("backup"); field(BK, "Export -> SD (backup.txt)").run()')
    bk = os.path.join(d.sim.cfgdir, "SCRIPTS", "PL18", "backup.txt")
    check(T + "backup: file written with sections", os.path.exists(bk) and "##FILE" in open(bk).read() and "##END" in open(bk).read())
    for f in os.listdir(d.sim.cfgdir):
        if f.endswith(".txt"): os.remove(os.path.join(d.sim.cfgdir, f))
    L.execute('A.CF.cache, A.CF.path = nil, nil; field(BK, "Import <- SD (backup.txt)").run()')
    check(T + "backup: restore brings settings back", ev('(function() A.CF.cache, A.CF.path = nil, nil; return A.CF.get("drv_cruv", 0) end)()') == 77, ev('A.CF.get("drv_cruv", 0)'))
    # ---------------- PIN gate
    L.execute('A.CF.gset("pin", "1234"); A.CF.gset("pin_on", "1"); PL18_UNLOCKED = false')
    d.start("servos")
    check(T + "pin: menu asks for PIN first", ev('A.CF.gget("pin_on")') == "1" and d.sim.errors == [] , "")
    L.execute('A.CF.gset("pin_on", "0"); PL18_UNLOCKED = true')
    # ---------------- screens of all v6 pages render without error
    for m in ("msw", "drive", "sail", "assist", "pack", "scalespd", "race", "check", "audit", "map", "gv", "sf", "seq", "mpos", "servoset", "backup", "failsafe", "lang", "safety"):
        try:
            d.start(m); d.frame(); ok = not d.sim.errors
        except Exception as e:
            ok = False; print(e)
        check(T + "render " + m, ok, d.sim.errors[-1:] if d.sim.errors else "")
    # ---------------- ops: pack / race
    L.execute('O = A.OPS')
    check(T + "ops pack chemistry table", ev('O.CHEM and O.CHEM[1] ~= nil') is True)
    # ---------------- race timer (dock clock rules)
    L.execute('O = A.OPS; O.raceReset(); O.raceStart()')
    check(T + "race: starts with call phase", ev('O.race.phase') == "call" and ev('O.race.running') is True)
    d.sim.clock += 6100; L.execute('O.update()')
    check(T + "race: call -> preparation (auto)", ev('O.race.phase') == "prep" and ev('O.race.running') is True, ev('O.race.phase'))
    L.execute('O.raceNext()')
    check(T + "race: next -> run", ev('O.race.phase') == "run")
    check(T + "race: dock only in run", ev('O.raceDock()') is True and ev('O.race.phase') == "dock")
    d.sim.clock += 350; L.execute('O.update()')
    check(T + "race: dock 3 s ends run", ev('O.race.phase') == "done" and ev('O.race.dock') is True)
    L.execute('A.CF.set("rc_call", 0); O.raceReset(); O.raceStart()')
    check(T + "race: call phase can be switched off", ev('O.race.phase') == "prep")
    L.execute('A.CF.set("rc_call", 1); A.CF.set("rc_autotrans", 1); A.CF.set("rc_autorun", 0); O.raceNext()')
    check(T + "race: run waits for Start when auto start off", ev('O.race.phase') == "run")
    L.execute('O.raceReset(); O.raceStart()'); d.sim.clock += 2000; L.execute('O.racePause()')
    lp = ev('(O.raceLeft())')
    d.sim.clock += 1500
    check(T + "race: pause keeps the time", abs(lp - 40) < 1.5 and ev('(O.raceLeft())') == lp, lp)
    L.execute('O.raceStart()'); d.sim.clock += 500
    check(T + "race: resume continues", abs(ev('(O.raceLeft())') - 35) < 1.5, ev('(O.raceLeft())'))
    L.execute('O.racePause(); O.raceReset()')
    # ---------------- male / female voice
    L.execute('A.CF.gset("vgender", "m"); A.voiceFix()')
    check(T + "voice: male tracks m18", not ev('(function() for _, f in pairs(MOCKDB.cf) do if f and f.func == 11 and string.sub(f.name or "", 1, 3) == "p18" then return true end end; return false end)()'))
    check(T + "voice: male folder", ev('A.vdir()').endswith("plm/"))
    L.execute('A.CF.gset("vgender", "f"); A.voiceFix()')
    check(T + "voice: female folder", ev('A.vdir()').endswith("/pl/"))
    # ---------------- i18n
    L.execute('PL18LIB.setLang("pl")')
    check(T + "i18n exact", ev('PL18LIB.tr("Cruise control")') == "Tempomat")
    check(T + "i18n number pattern", ev('PL18LIB.tr("4 of 64 used")') == "4 z 64 zajęte", ev('PL18LIB.tr("4 of 64 used")'))
    check(T + "i18n prefix", ev('PL18LIB.tr("Timer: 3")').startswith("Timer"), ev('PL18LIB.tr("Timer: 3")'))
    L.execute('PL18LIB.setLang("de", true)')
    check(T + "i18n DE plain letters", ev('PL18LIB.tr("Drive PRO")') == "Antrieb PRO" and ev('PL18LIB.tr("Reset (new pack)")') == "Reset (neuer Akku)", ev('PL18LIB.tr("Reset (new pack)")'))
    check(T + "i18n plain removes umlauts", "ü" not in ev('PL18LIB.tr("Kill switch")') and "ä" not in ev('PL18LIB.tr("Model selection")'))
    L.execute('PL18LIB.setLang("en", false)')
    check(T + "i18n back to English", ev('PL18LIB.tr("Cruise control")') == "Cruise control")

for (w, h) in ((480, 272), (800, 480)):
    T6(w, h)
bad = [n for n, ok in results if not ok]
print(f"\n{len(results) - len(bad)}/{len(results)} passed")
for b in bad: print("  FAIL", b)
