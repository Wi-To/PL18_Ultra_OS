# DE corrections after review (PL kept from earlier batches)
import json, os
_D = os.path.dirname(os.path.abspath(__file__))
_fix = {
 "Law": "Methode", "Elev to brake flap": "Höhenruder zu Bremsklappe", "Rudd to aileron": "Seitenruder zu Quer",
 "Gear + doors": "Fahrwerk + Türen", "Channel A (doors / first)": "Kanal A (Türen / zuerst)",
 "Sag filter": "Einbruch-Filter", "Tap a function to edit its rate and expo": "Funktion antippen: Rate/Expo bearbeiten",
 "Replay": "Wiedergabe", "Low THRO": "Gas unten", " Func assign": " Funktionszuordnung",
}
T, EXTRA = {}, {}
_base = json.load(open(os.path.join(_D, "strings_base.json")))
import importlib.util, glob
_prev = {}
for p in sorted(glob.glob(os.path.join(_D, "t[1-4].py"))):
    s = importlib.util.spec_from_file_location("x" + os.path.basename(p)[:-3], p); m = importlib.util.module_from_spec(s); s.loader.exec_module(m)
    for i, v in m.T.items():
        k = getattr(m, "EXTRA", {}).get(i, _base[i] if i < len(_base) else None)
        if k is not None: _prev[k.replace("\\n", "\n")] = v
for n, (k, de) in enumerate(_fix.items()):
    if k in _prev:
        T[9500 + n] = (_prev[k][0], de); EXTRA[9500 + n] = k
    else:
        print("t5: key not found:", repr(k))
