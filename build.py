"""Build the PL18 Ultra UI SD-card packages for TX16S MK2 (480x272) and
TX16S MK3 (800x480)."""
import os, shutil, subprocess, sys, zipfile
from PIL import Image
import assets, geom

ROOT = os.path.dirname(os.path.abspath(__file__))
PKG = os.path.join(ROOT, "pkg")          # resolution independent sources
DIST = os.path.join(ROOT, "dist")
VERSION = "6.0.0"

THEME_YML = """---
summary:
  name: PL18 Ultra
  author: PL18 Ultra UI
  info: FlySky PL18 Ultra style - black-green, slate and mint
colors:
  PRIMARY1:   0xFFFFFF
  PRIMARY2:   0x0B1513
  PRIMARY3:   0x1DE9B6
  SECONDARY1: 0x1DE9B6
  SECONDARY2: 0x2C3A3F
  SECONDARY3: 0x001008
  FOCUS:      0x16B58D
  EDIT:       0x10D650
  ACTIVE:     0x0F9E7A
  WARNING:    0xE82424
  DISABLED:   0x56666A
  QM_BG:      0x212D31
  QM_FG:      0xFFFFFF
"""


def layout(widget):
    return f"""      LayoutId: "Layout1x1"
      layoutData:
         zones:
            0:
               widgetName: "{widget}"
               widgetData: ~
         options:
            0:
               type: Bool
               value:
                  boolValue: 0
            1:
               type: Bool
               value:
                  boolValue: 0
            2:
               type: Bool
               value:
                  boolValue: 0
            3:
               type: Bool
               value:
                  boolValue: 0
            4:
               type: Bool
               value:
                  boolValue: 0
"""


def template_yml(name):
    sticks = [("Ail", "AILE"), ("Ele", "ELEV"), ("Thr", "THRO"), ("Rud", "RUDD")]
    out = ["semver: 2.10.0", "header:", f'   name: "{name}"', '   bitmap: ""', '   labels: ""', "timers:"]
    for i, (ls, start) in enumerate((("L63", 0), ("L64", 300))):
        out += [f"   {i}:", f"      swtch: {ls}", "      mode: ON", '      name: ""', "      minuteBeep: 0",
                f"      countdownBeep: {1 if start else 0}", f"      start: {start}", "      persistent: 0",
                "      countdownStart: -1", "      value: 0", "      showElapsed: 0", "      extraHaptic: 0"]
    out += ["telemetryProtocol: 0", "thrTrim: 0", "noGlobalFunctions: 0", "displayTrims: 0", "ignoreSensorIds: 0",
            "trimInc: 0", "disableThrottleWarning: 0", "displayChecklist: 0", "extendedLimits: 0", "extendedTrims: 0",
            "throttleReversed: 0", "enableCustomThrottleWarning: 0", "disableTelemetryWarning: 0", "showInstanceIds: 0",
            "checklistInteractive: 0", "customThrottleWarningPosition: 0", "beepANACenter: 0", "rssiSource: none",
            "thrTrimSw: 0", "potsWarnMode: WARN_OFF", "jitterFilter: GLOBAL", "potsWarnEnabled: 0"]
    out.append("expoData:")
    for i, (src, _) in enumerate(sticks):
        out += [f"   - srcRaw: {src}", "     scale: 0", "     mode: 3", f"     chn: {i}", "     swtch: NONE",
                "     flightModes: 000000000", "     weight: 100", "     offset: 0", "     curve:", "        type: 0",
                "        value: 0", "     trimSource: 0", f"     name: {src}"]
    out.append("mixData:")
    for i, (src, _) in enumerate(sticks):
        out += [f"   - destCh: {i}", f"     srcRaw: I{i}", "     weight: 100", "     swtch: NONE", "     curve:",
                "        type: 0", "        value: 0", "     delayPrec: 0", "     delayUp: 0", "     delayDown: 0",
                "     speedPrec: 0", "     speedUp: 0", "     speedDown: 0", "     carryTrim: 0", "     mltpx: ADD",
                "     mixWarn: 0", "     flightModes: 000000000", "     offset: 0", f"     name: {src}"]
    out.append("limitData:")
    for i, (_, nm) in enumerate(sticks):
        out += [f"   {i}:", "      min: 0", "      max: 0", "      revert: 0", "      offset: 0", "      ppmCenter: 0",
                "      symetrical: 0", f"      name: {nm}", "      curve: 0"]
    out.append("logicalSw:")
    for idx in (62, 63):
        out += [f"   {idx}:", "      func: FUNC_STICKY", "      def: NONE,NONE", "      delay: 0", "      duration: 0",
                "      andsw: NONE", "      lsPersist: 0", "      lsState: 0"]
    out.append("screenData:")
    for i, wname in enumerate(("PL18Left", "PL18Main", "PL18Gauge", "PL18Timer")):
        out.append(f"   {i}:")
        out.append(layout(wname).rstrip("\n"))
    out.append("view: 1")
    return "\n".join(out) + "\n"


TEMPLATE_TXT = ("PL18 Ultra style airplane: 4 main pages (Left / Main / Right 1 / Right 2) like the "
                "FlySky PL18 Ultra, AETR channels, Timer1 count-up, Timer2 5:00 countdown. Tap the "
                "timers (full screen) to start / pause, hold to reset.")


def run(cmd):
    print("+", " ".join(cmd))
    subprocess.check_call(cmd, cwd=ROOT)


def build():
    # 1. assets + geometry
    imgdir = os.path.join(PKG, "SCRIPTS", "PL18", "img")
    shutil.rmtree(imgdir, ignore_errors=True)
    assets.render_all(imgdir)
    geom.emit_lua(os.path.join(PKG, "SCRIPTS", "PL18", "geom.lua"))

    # sounds (cached: only new / changed phrases are synthesised)
    run([sys.executable, "snd.py", PKG])

    # 2. previews through the Lua mock (also a regression test)
    prev = os.path.join(ROOT, "previews")
    run([sys.executable, "preview.py", PKG, prev])

    shutil.rmtree(DIST, ignore_errors=True)
    variants = {"TX16S_MK2_480x272": (480, 272, "480"), "TX16S_MK3_800x480": (800, 480, "800")}
    zips = []
    for vname, (w, h, res) in variants.items():
        sd = os.path.join(DIST, vname, "SD")
        # Lua + only this resolution's images
        shutil.copytree(os.path.join(PKG, "WIDGETS"), os.path.join(sd, "WIDGETS"))
        shutil.copytree(os.path.join(PKG, "SCRIPTS"), os.path.join(sd, "SCRIPTS"),
                        ignore=shutil.ignore_patterns("480" if res == "800" else "800"))
        # voice prompts for special functions (Play track)
        shutil.copytree(os.path.join(PKG, "SOUNDS"), os.path.join(sd, "SOUNDS"))
        # theme
        th = os.path.join(sd, "THEMES", "PL18Ultra")
        os.makedirs(th)
        open(os.path.join(th, "theme.yml"), "w", newline="\r\n").write(THEME_YML)
        assets.render_screen(os.path.join(th, f"background_{w}x{h}.png"), w, h, assets.draw_background)
        for i, n in enumerate(("main", "left", "gauge", "timer")):
            im = Image.open(os.path.join(prev, f"{n}_{w}x{h}.png")).convert("RGB").resize((225, 128), Image.LANCZOS)
            im.save(os.path.join(th, "logo.png" if i == 0 else f"screenshot{i}.png"))
        # splash
        imgs = os.path.join(sd, "IMAGES")
        os.makedirs(imgs)
        assets.render_screen(os.path.join(imgs, "splash.png"), w, h, assets.draw_splash)
        assets.render_screen(os.path.join(imgs, "shutdown.png"), w, h, assets.draw_splash, shutdown=True)
        # template
        tp = os.path.join(sd, "TEMPLATES", "PL18 Ultra")
        os.makedirs(tp)
        open(os.path.join(tp, "1.PL18 Plane.yml"), "w").write(template_yml("PL18 Plane"))
        open(os.path.join(tp, "1.PL18 Plane.txt"), "w").write(TEMPLATE_TXT)
        open(os.path.join(tp, "about.txt"), "w").write("PL18 Ultra UI templates - FlySky PL18 Ultra style screens for EdgeTX.")
        # readme
        shutil.copy(os.path.join(ROOT, "README.txt"), os.path.join(DIST, vname, "README.txt"))
        man = os.path.join(ROOT, "docs", "index.html")
        if os.path.exists(man):
            shutil.copy(man, os.path.join(DIST, vname, "INSTRUKCJA_PL18_Ultra_OS.html"))
        # zip
        zp = os.path.join(DIST, f"PL18_Ultra_OS_{vname}_v{VERSION}.zip")
        with zipfile.ZipFile(zp, "w", zipfile.ZIP_DEFLATED) as z:
            base = os.path.join(DIST, vname)
            for dp, dn, fn in os.walk(base):
                for f in sorted(fn):
                    full = os.path.join(dp, f)
                    z.write(full, os.path.relpath(full, base))
        zips.append(zp)
    print("\n".join(zips))


if __name__ == "__main__":
    build()
