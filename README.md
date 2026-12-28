# PL18 Ultra OS — RadioMaster TX16S (EdgeTX)

**Dotykowy „system” dla RadioMaster TX16S z EdgeTX 2.10–2.12**, w stylu FlySky PL18 Paladin Ultra. Ma funkcje PRO dla łodzi, makiet i zawodów NS/NSS. Interfejs jest dostępny po polsku, niemiecku i angielsku, a komunikaty głosowe są polskie.

📖 **Instrukcja obsługi:** https://wi-to.github.io/PL18_Ultra_OS/ (plik `docs/index.html`)
⬇️ **Pobierz:** zakładka [Releases](../../releases). Paczki są dwie: MK2 (480×272) i MK3 (800×480).

![Ekran główny](docs/img/home.png)

## Najważniejsze funkcje
- 4 strony główne: sylwetka aparatury na żywo, ekran główny, wskaźniki, timery.
- Menu w 6 kategoriach (Własne, Lot, **PRO**, Model, Podstawowe, System). Ustawienia zapisują się bezpośrednio do modelu EdgeTX.
- 7 typów modeli i kreator z 12 szablonami.
- **PRO:**
  - MultiSwitch 8–16 (sceny, kaskada, sygnały COLREG/SOS),
  - Napęd PRO (limit makietowy, **tempomat**, balans 2×ESC, ster strumieniowy, zero-turn),
  - winda żaglowa z 4 kursami,
  - stoper NS/NSS, prędkość makietowa, pakiet z ETA,
  - checklista i motogodziny,
  - asystent mikserów, audytor.
- Telemetria: wykresy, radar GPS, wario, log lotu, raport po locie czytany głosem.
- Kontrola SAFETY przy starcie, PIN, kopia zapasowa ustawień, GV/DIGI, edytor SF, sekwencer, MultiPos.

## Instalacja (skrót)
1. Zrób kopię karty SD.
2. Rozpakuj paczkę dla swojej wersji TX16S. Skopiuj zawartość folderu `SD` do katalogu głównego karty.
3. Włącz motyw: SYS › Motywy › **PL18 Ultra**.
4. Utwórz nowy model z szablonu: MDL › Nowy › szablon **PL18 Ultra**.

Szczegóły znajdziesz w instrukcji.

## Budowanie ze źródeł
```bash
pip install pillow numpy lupa cairocffi   # Python 3.10+
python3 build.py                          # -> dist/*.zip (grafika, dźwięki z sndcache, testy podglądu)
python3 test_v4.py && python3 test_v5.py && python3 test_v6.py && python3 wiztest.py
python3 crawl.py pkg 480x272              # robot „nowej osoby” klika każdy ekran
MOCK_RADIO="lang=de" python3 crawl.py pkg 800x480
python3 i18n/gen.py                       # słowniki pkg/SCRIPTS/PL18/lang/{pl,de}.lua
python3 docshots.py shots && python3 docs_src/build_manual.py shots docs/index.html
```
Nowe komunikaty głosowe wymagają Piper (`pip install piper-tts`) i modelu `pl-mls_6892-low.onnx` w `voice/` (albo `PL18_VOICE=...`). Istniejące nagrania są w `sndcache/`.

## Struktura
| Ścieżka | Zawartość |
|---|---|
| `pkg/` | źródła karty SD: `WIDGETS/PL18*`, `SCRIPTS/PL18` (lib, ui, apps, app/*.lua, lang/), `SOUNDS` |
| `build.py`, `assets.py`, `geom.py`, `snd.py` | budowanie paczek, grafiki i dźwięków |
| `sim.py`, `mock_model.lua`, `test_*.py`, `crawl.py` | symulator EdgeTX Lua (lupa + Pillow) i testy |
| `i18n/` | tłumaczenia PL/DE i generator słowników |
| `docs/`, `docs_src/` | instrukcja HTML (GitHub Pages) i jej generator |

## Status
Wersja **6.0.0**. Wszystkie testy automatyczne przechodzą w symulatorze: 232 + 94 + 122 scenariuszy, 12 szablonów kreatora, robot w 3 językach i 2 rozdzielczościach. **Wersja 6.0 nie była jeszcze testowana na fizycznej aparaturze.** Funkcje napędu sprawdzaj najpierw na stole, bez śmigła.

Licencje: [NOTICE.md](NOTICE.md). Projekt nieoficjalny.

---
*EN: Touch UI package for RadioMaster TX16S / EdgeTX inspired by the FlySky PL18 Paladin Ultra. English, Polish and German UI (System › Language). Manual (Polish): see GitHub Pages link above.*
