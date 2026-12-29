**English** | [Polski](README.pl.md)

# PL18 Ultra OS for RadioMaster TX16S (EdgeTX)

**PL18 Ultra OS is a touch interface for the RadioMaster TX16S running EdgeTX 2.10–2.12.** Its look is inspired by the FlySky PL18 Paladin Ultra. It adds PRO tools for boats, scale models and NS/NSS competitions. The interface is available in English, Polish and German, and the Polish voice prompts come in a female or male voice.

📖 **User manual (Polish):** https://wi-to.github.io/PL18_Ultra_OS/ (`docs/index.html`)
🎮 **Live preview (TX16S MK2 in the browser):** https://wi-to.github.io/PL18_Ultra_OS/preview/

<p align="center"><a href="https://wi-to.github.io/PL18_Ultra_OS/preview/"><img src="docs/img/preview3d.png" width="560" alt="3D preview of the TX16S MK2 running PL18 Ultra OS — click to open"></a></p>

⬇️ **Download:** [Releases](../../releases). There are two packages: MK2 (480×272) and MK3 (800×480).

| Home screen | PRO menu |
|---|---|
| ![Home](docs/img/home_v6.png) | ![PRO](docs/img/menu_pro.png) |
| **MultiSwitch** | **Cruise control** |
| ![MultiSwitch](docs/img/msw.png) | ![Cruise control](docs/img/drive_cruise.png) |

The home screen shows a model picture that matches the model type: airplane, glider, helicopter, multirotor, car, boat or robot.

![Model types](docs/img/models.png)

## Features
- **4 home pages:** live radio silhouette, main screen, gauges and timers.
- **6 menu categories:** Custom, Flight, **PRO**, Model, Basic and System. Settings are written directly into the EdgeTX model, so the model still works without the scripts.
- **7 model types**, plus a step-by-step wizard with 12 templates.
- **PRO tools:**
  - MultiSwitch 8–16 (scenes, cascade, COLREG/SOS signals)
  - Drive PRO (scale-speed limit, **cruise control**, 2×ESC balance, bow thruster, zero-turn)
  - Sail winch with 4 courses
  - NS/NSS race timer, GPS scale speed, battery pack with ETA
  - Checklist and engine hours
  - Mixer assistant and model auditor
- **Telemetry:** graphs, GPS radar, vario, flight log and a spoken flight report.
- **Safety and tools:** SAFETY check at power-up, PIN lock, single-file settings backup, GV/DIGI knobs, special-function editor, sequencer and MultiPos.

## Installation
1. Back up your SD card.
2. Unzip the package for your TX16S version. Copy the contents of its `SD` folder to the root of the card.
3. Turn on the theme: SYS › Themes › **PL18 Ultra**.
4. Create a new model from the template: MDL › New › template **PL18 Ultra**.
5. Choose the language: PL18 Menu › System › **Language** (English / Polski / Deutsch).

## Building from source
```bash
pip install pillow numpy lupa cairocffi       # Python 3.10+
python3 build.py                              # -> dist/*.zip (graphics, sounds from sndcache, preview tests)
python3 test_v4.py && python3 test_v5.py && python3 test_v6.py && python3 wiztest.py
python3 crawl.py pkg 480x272                  # "new user" robot taps every screen
MOCK_RADIO="lang=de" python3 crawl.py pkg 800x480
python3 i18n/gen.py                           # pkg/SCRIPTS/PL18/lang/{pl,de}.lua
python3 docshots.py shots && python3 docs_src/build_manual.py shots docs/index.html
```
Making new voice prompts needs Piper (`pip install piper-tts`) and the `pl_PL-gosia-medium.onnx` voice (+ `.onnx.json`) in `voice/` (or set `PL18_VOICE=...`). Existing prompts are cached in `sndcache/`.

## Repository layout
| Path | Contents |
|---|---|
| `pkg/` | SD-card sources: `WIDGETS/PL18*`, `SCRIPTS/PL18` (lib, ui, apps, app/*.lua, lang/), `SOUNDS` |
| `build.py`, `assets.py`, `model3d.py`, `geom.py`, `snd.py` | packaging, icons, 3D model artwork, sounds |
| `sim.py`, `mock_model.lua`, `test_*.py`, `crawl.py` | EdgeTX Lua simulator (lupa + Pillow) and tests |
| `i18n/` | PL/DE translations and dictionary generator |
| `docs/`, `docs_src/` | HTML manual (GitHub Pages) and its generator |

## Status
Version **6.0.0**. All automated tests pass in the simulator:
- 232 + 94 + 122 scenarios
- 12 wizard templates
- the "new user" robot in 3 languages and 2 resolutions

**This version has not yet been tested on real hardware.** Test drive features on the bench first, with the propeller removed.

Licenses and credits: [NOTICE.md](NOTICE.md). Unofficial project, not affiliated with FlySky, RadioMaster or EdgeTX.
