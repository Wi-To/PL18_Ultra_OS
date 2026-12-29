[English](README.md) | **Polski**

# PL18 Ultra OS dla RadioMaster TX16S (EdgeTX)

**PL18 Ultra OS to dotykowy interfejs dla RadioMaster TX16S z EdgeTX 2.10–2.12.** Wyglądem nawiązuje do FlySky PL18 Paladin Ultra. Dodaje funkcje PRO dla łodzi, makiet i zawodów NS/NSS. Interfejs jest dostępny po polsku, angielsku i niemiecku, a polskie komunikaty głosowe są do wyboru: damski lub męski głos.

📖 **Instrukcja obsługi:** https://wi-to.github.io/PL18_Ultra_OS/ (`docs/index.html`)
🎮 **Podgląd na żywo (TX16S MK2 w przeglądarce):** https://wi-to.github.io/PL18_Ultra_OS/preview/

<p align="center"><a href="https://wi-to.github.io/PL18_Ultra_OS/preview/"><img src="docs/img/preview3d_pl.png" width="560" alt="Podgląd 3D TX16S MK2 z PL18 Ultra OS — kliknij, aby otworzyć"></a></p>

⬇️ **Pobierz:** [Releases](../../releases). Są dwie paczki: MK2 (480×272) i MK3 (800×480).

| Ekran główny | Menu PRO |
|---|---|
| ![Ekran główny](docs/img/home_v6.png) | ![PRO](docs/img/menu_pro.png) |
| **MultiSwitch** | **Tempomat** |
| ![MultiSwitch](docs/img/msw.png) | ![Tempomat](docs/img/drive_cruise.png) |

Na ekranie głównym widać obrazek modelu dobrany do jego typu: samolot, szybowiec, helikopter, multikopter, auto, łódź lub robot.

![Typy modeli](docs/img/models.png)

## Funkcje
- **4 strony główne:** sylwetka aparatury na żywo, ekran główny, wskaźniki i timery.
- **Menu w 6 kategoriach:** Własne, Lot, **PRO**, Model, Podstawowe i System. Ustawienia zapisują się bezpośrednio w modelu EdgeTX, więc model działa także bez skryptów.
- **7 typów modeli** i kreator krok po kroku z 12 szablonami.
- **PRO:**
  - MultiSwitch 8–16 (sceny, kaskada, sygnały COLREG/SOS)
  - Napęd PRO (limit makietowy, **tempomat**, balans 2×ESC, ster strumieniowy, zero-turn)
  - winda żaglowa z 4 kursami
  - stoper NS/NSS, prędkość makietowa z GPS, pakiet z czasem pozostałym (ETA)
  - checklista i motogodziny
  - asystent mikserów i audytor modelu
- **Telemetria:** wykresy, radar GPS, wario, log lotu i raport po locie czytany głosem.
- **Bezpieczeństwo i narzędzia:** kontrola SAFETY przy starcie, PIN, kopia zapasowa ustawień w jednym pliku, GV/DIGI, edytor funkcji specjalnych, sekwencer i MultiPos.

## Instalacja
1. Zrób kopię karty SD.
2. Rozpakuj paczkę dla swojej wersji TX16S. Skopiuj zawartość folderu `SD` do katalogu głównego karty.
3. Włącz motyw: SYS › Motywy › **PL18 Ultra**.
4. Utwórz nowy model z szablonu: MDL › Nowy › szablon **PL18 Ultra**.
5. Wybierz język: Menu PL18 › System › **Język** (English / Polski / Deutsch).

## Budowanie ze źródeł
```bash
pip install pillow numpy lupa cairocffi       # Python 3.10+
python3 build.py                              # -> dist/*.zip
python3 test_v4.py && python3 test_v5.py && python3 test_v6.py && python3 wiztest.py
python3 crawl.py pkg 480x272                  # robot „nowej osoby” klika każdy ekran
python3 i18n/gen.py                           # słowniki pkg/SCRIPTS/PL18/lang/{pl,de}.lua
python3 docshots.py shots && python3 docs_src/build_manual.py shots docs/index.html
```
Nowe komunikaty głosowe wymagają Piper (`pip install piper-tts`) i głosu `pl_PL-gosia-medium.onnx` (+ `.onnx.json`) w folderze `voice/`. Istniejące nagrania są w `sndcache/`.

## Struktura repozytorium
| Ścieżka | Zawartość |
|---|---|
| `pkg/` | źródła karty SD: `WIDGETS/PL18*`, `SCRIPTS/PL18`, `SOUNDS` |
| `build.py`, `assets.py`, `model3d.py`, `geom.py`, `snd.py` | paczki, ikony, grafika 3D modeli, dźwięki |
| `sim.py`, `mock_model.lua`, `test_*.py`, `crawl.py` | symulator EdgeTX Lua i testy |
| `i18n/` | tłumaczenia PL/DE |
| `docs/`, `docs_src/` | instrukcja HTML (GitHub Pages) i jej generator |

## Status
Wersja **6.0.0**. Wszystkie testy automatyczne w symulatorze przechodzą:
- 232 + 94 + 122 scenariusze
- 12 szablonów kreatora
- robot „nowej osoby” w 3 językach i 2 rozdzielczościach

**Wersja nie była jeszcze testowana na fizycznej aparaturze.** Funkcje napędu sprawdź najpierw na stole, bez śmigła.

Licencje: [NOTICE.md](NOTICE.md). Projekt nieoficjalny, niezwiązany z FlySky, RadioMaster ani EdgeTX.
