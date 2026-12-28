"""Builds the PL18 Ultra OS sound set.

UI effects are synthesised (numpy), Polish voice prompts are spoken by the
Piper neural TTS voice pl-mls_6892-low (MLS dataset, CC BY 4.0) and
converted to 32 kHz / 16-bit / mono WAV, the format EdgeTX plays natively.

Outputs into <pkg>:
  SCRIPTS/PL18/snd/fx_*.wav      UI effects (played by the scripts)
  SCRIPTS/PL18/snd/pl/<key>.wav  voice prompts (played by the scripts)
  SOUNDS/pl/p18*.wav, SOUNDS/en/p18*.wav  short-named copies of the alarm
      prompts for EdgeTX special functions "Play track" (work without Lua)
"""
import os, sys, wave, subprocess, tempfile, hashlib, shutil
import numpy as np

SR = 32000
PKG = sys.argv[1] if len(sys.argv) > 1 else "pkg"
VOICE = os.environ.get("PL18_VOICE", "voice/pl-mls_6892-low.onnx")
CACHE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "sndcache")
os.makedirs(CACHE, exist_ok=True)

# key: (text, sf_name or None)   sf_name = short file for special functions
PHRASES = {
    "welcome":   ("PL osiemnaście Ultra. System gotowy.", None),
    "cht_on":    ("Test kanałów włączony. Uwaga, serwa w ruchu.", None),
    "cht_off":   ("Test kanałów zakończony.", None),
    "cut_on":    ("Gaz odcięty.", "p18cut"),
    "cut_off":   ("Gaz aktywny.", "p18cuo"),
    "hold_on":   ("Blokada gazu włączona.", "p18hld"),
    "hold_off":  ("Blokada gazu wyłączona.", "p18hlo"),
    "lock_on":   ("Silnik zablokowany.", "p18lck"),
    "lock_off":  ("Silnik odblokowany.", "p18lco"),
    "idle_on":   ("Podwyższone obroty biegu jałowego.", "p18idl"),
    "rx_low":    ("Niskie napięcie odbiornika.", "p18rxl"),
    "sig_low":   ("Słaby sygnał.", "p18sig"),
    "tel_lost":  ("Utrata telemetrii.", "p18tlo"),
    "tel_ok":    ("Telemetria odzyskana.", "p18tok"),
    "fuel_low":  ("Niski poziom paliwa.", "p18ful"),
    "bat_low":   ("Niskie napięcie akumulatora.", "p18bat"),
    "cap_low":   ("Pojemność akumulatora na wyczerpaniu.", "p18cap"),
    "alt_hi":    ("Przekroczona wysokość.", "p18alt"),
    "dist_hi":   ("Model za daleko.", "p18dst"),
    "temp_hi":   ("Wysoka temperatura.", "p18tmp"),
    "cur_hi":    ("Wysoki prąd.", "p18cur"),
    "alarm":     ("Alarm.", "p18alm"),
    "report":    ("Raport lotu.", None),
    "r_time":    ("Czas lotu", None),
    "r_alt":     ("Maksymalna wysokość", None),
    "r_spd":     ("Maksymalna prędkość", None),
    "r_rx":      ("Minimalne napięcie odbiornika", None),
    "r_dist":    ("Maksymalna odległość", None),
    "r_cap":     ("Zużyta pojemność", None),
    "r_rq":      ("Minimalna jakość łącza", None),
    "home_set":  ("Pozycja startowa zapisana.", None),
    "gps_ok":    ("Dżi pi es gotowy.", None),
    "gps_lost":  ("Utrata sygnału dżi pi es.", None),
    "find_on":   ("Szukanie modelu. Idź w kierunku strzałki.", None),
    "wiz_start": ("Kreator modelu. Wybierz typ modelu.", None),
    "wiz_tpl":   ("Wybierz szablon.", None),
    "wiz_check": ("Sprawdź kierunki wychyleń.", None),
    "wiz_ail":   ("Przesuń drążek lotek w prawo. Prawa lotka powinna pójść do góry.", None),
    "wiz_ele":   ("Pociągnij drążek wysokości do siebie. Ster wysokości powinien pójść do góry.", None),
    "wiz_rud":   ("Przesuń drążek kierunku w prawo. Ster kierunku powinien wychylić się w prawo.", None),
    "wiz_thr":   ("Sprawdź gaz bez śmigła. Drążek do góry, obroty rosną.", None),
    "wiz_pit":   ("Drążek gazu do góry. Skok łopat powinien rosnąć.", None),
    "wiz_str":   ("Przesuń kierownicę w prawo. Koła powinny skręcić w prawo.", None),
    "wiz_rev":   ("Kierunek odwrócony.", None),
    "wiz_ok":    ("Kierunek prawidłowy.", None),
    "wiz_rates": ("Wybierz charakterystykę sterów.", None),
    "wiz_done":  ("Model gotowy. Udanych lotów!", None),
    "tmr_start": ("Timer uruchomiony.", None),
    "tmr_stop":  ("Timer zatrzymany.", None),
    "tmr_reset": ("Timer wyzerowany.", None),
    "saved":     ("Zapisano.", None),
    "deleted":   ("Usunięto.", None),
    "race":      ("Tryb wyścigowy włączony.", None),
    "trainer":   ("Tryb trenera włączony.", None),
    "log_on":    ("Zapis lotu rozpoczęty.", "p18lgo"),
    "log_off":   ("Zapis lotu zatrzymany.", "p18lgf"),
    "rates_a":   ("Wychylenia duże.", "p18rta"),
    "rates_b":   ("Wychylenia małe.", "p18rtb"),
    "cond":      ("Zmiana warunku lotu.", "p18cnd"),
    "flaps_on":  ("Klapy wypuszczone.", "p18flp"),
    "gear":      ("Podwozie.", "p18ger"),
    "brake":     ("Hamulec aerodynamiczny.", "p18brk"),
    "launch":    ("Tryb startu.", "p18lch"),
    "thermal":   ("Tryb termiczny.", "p18thm"),
    "speed":     ("Tryb szybki.", "p18spd"),
    "cruise":    ("Tempomat włączony.", "p18cru"),
    "overspd":   ("Przekroczona prędkość makietowa.", "p18ovs"),
    "land":      ("Lądowanie.", "p18lnd"),
    "auto":      ("Autorotacja.", "p18aut"),
    "idle1":     ("Idle up jeden.", "p18iu1"),
    "idle2":     ("Idle up dwa.", "p18iu2"),
    "normal":    ("Tryb normalny.", "p18nrm"),
    "gyro_on":   ("Stabilizacja włączona.", "p18gyo"),
    "gyro_off":  ("Stabilizacja wyłączona.", "p18gyf"),
    "start_go":  ("Start!", "p18go"),
    "lap":       ("Okrążenie.", "p18lap"),
    "one_min":   ("Została minuta.", "p18min"),
    "time_up":   ("Koniec czasu.", "p18end"),
    "rssi_crit": ("Krytyczny poziom sygnału. Zawracaj!", "p18crt"),
}


def write_wav(path, x):
    x = np.clip(x, -1, 1)
    pcm = (x * 32767).astype("<i2")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with wave.open(path, "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(pcm.tobytes())


def t(dur):
    return np.arange(int(SR * dur)) / SR


def env(n, a=0.003, r=None):
    e = np.ones(n)
    na = max(1, int(SR * a))
    e[:na] = np.linspace(0, 1, na)
    nr = n - na if r is None else max(1, int(SR * r))
    e[-nr:] *= np.exp(-np.linspace(0, 6, nr))
    return e


def tone(f, dur, a=0.003, harm=(1.0, 0.25, 0.08)):
    tt = t(dur)
    y = sum(h * np.sin(2 * np.pi * f * (k + 1) * tt) for k, h in enumerate(harm))
    return y * env(len(tt), a) / sum(harm)


def sweep(f0, f1, dur):
    tt = t(dur)
    ph = 2 * np.pi * np.cumsum(np.linspace(f0, f1, len(tt))) / SR
    return np.sin(ph) * env(len(tt), 0.004)


def gap(d):
    return np.zeros(int(SR * d))


def norm(x, peak=0.7):
    return x / (np.max(np.abs(x)) + 1e-9) * peak


def fx():
    rng = np.random.default_rng(18)
    out = {}
    # crisp glassy tick
    n = int(SR * 0.018)
    tick = rng.standard_normal(n) * np.exp(-np.linspace(0, 14, n))
    tick = np.convolve(tick, [1, -0.9], "same") * 0.35 + tone(3400, 0.018, 0.0005, (1,)) * 0.6
    out["click"] = norm(tick, 0.45)
    out["modal"] = norm(np.concatenate([tone(660, 0.05), tone(990, 0.08)]), 0.5)
    out["yes"] = norm(np.concatenate([tone(880, 0.06), tone(1175, 0.06), tone(1760, 0.14)]), 0.55)
    out["on"] = norm(sweep(700, 1400, 0.08), 0.5)
    out["off"] = norm(sweep(1400, 700, 0.08), 0.5)
    out["error"] = norm(np.concatenate([tone(220, 0.09, harm=(1, .5, .3)), gap(0.04), tone(196, 0.14, harm=(1, .5, .3))]), 0.6)
    out["warn"] = norm(np.concatenate([tone(1568, 0.08), gap(0.05)] * 3), 0.6)
    # start chime: major arpeggio with soft tail
    ch = np.zeros(int(SR * 0.9))
    for k, f in enumerate((523.25, 659.25, 783.99, 1046.5)):
        s = tone(f, 0.6, 0.004, (1, .3, .1))
        o = int(SR * 0.09 * k)
        ch[o:o + len(s)] += s
    out["start"] = norm(ch, 0.6)
    out["swipe"] = norm(sweep(2400, 900, 0.07) * 0.6 + rng.standard_normal(int(SR * 0.07)) * 0.15 * env(int(SR * 0.07), 0.01), 0.35)
    out["done"] = norm(np.concatenate([tone(784, 0.1), tone(1046.5, 0.1), tone(1318.5, 0.1), tone(1568, 0.3)]), 0.6)
    out["report"] = norm(np.concatenate([tone(988, 0.08), tone(1319, 0.2)]), 0.55)
    return out


def speak(key, text):
    h = hashlib.md5((text + "v7").encode()).hexdigest()[:10]
    cached = os.path.join(CACHE, f"{key}_{h}.wav")
    if not os.path.exists(cached):
        # the stochastic duration predictor of this voice needs its default noise:
        # synthesise 5 takes, keep the one whose active speech rate is the most natural
        best = None
        for k in range(5):
            raw = os.path.join(CACHE, f"raw_{key}_{k}.wav")
            subprocess.run([sys.executable, "-m", "piper", "-m", VOICE, "-f", raw, "--length-scale", "1.25",
                            "--noise-scale", "0.6", "--noise-w-scale", "0.8", "--sentence-silence", "0.15"],
                           input=text.encode(), check=True, capture_output=True)
            with wave.open(raw) as w:
                sr = w.getframerate()
                x = np.frombuffer(w.readframes(w.getnframes()), "<i2").astype(float) / 32768
            os.remove(raw)
            x = x / (np.abs(x).max() + 1e-9)
            fl = sr // 50
            db = np.array([20 * np.log10(np.sqrt((x[i:i + fl] ** 2).mean()) + 1e-9) for i in range(0, len(x), fl)])
            act = np.where(db > -30)[0]
            if len(act) == 0:
                continue
            i0, i1 = max(0, act[0] - 2), min(len(db), act[-1] + 3)      # 40 / 60 ms margins
            seg = x[i0 * fl:i1 * fl]
            rate = (i1 - i0) * 20 / len(text)                          # ms per character
            score = abs(rate - 72)
            if best is None or score < best[0]:
                best = (score, seg, sr)
        _, seg, sr = best
        tmp = os.path.join(CACHE, f"sel_{key}.wav")
        with wave.open(tmp, "wb") as w:
            w.setnchannels(1); w.setsampwidth(2); w.setframerate(sr)
            w.writeframes((np.clip(seg, -1, 1) * 32767).astype("<i2").tobytes())
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp, "-af",
                        "highpass=f=90,loudnorm=I=-16:TP=-1.5:LRA=7,afade=t=in:d=0.01,apad=pad_dur=0.08",
                        "-ar", str(SR), "-ac", "1", "-sample_fmt", "s16", cached], check=True)
        os.remove(tmp)
    return cached


def main():
    snd = os.path.join(PKG, "SCRIPTS/PL18/snd")
    if os.path.isdir(snd):
        shutil.rmtree(snd)
    for k, y in fx().items():
        write_wav(os.path.join(snd, f"fx_{k}.wav"), y)
    for lang in ("pl", "en"):
        d = os.path.join(PKG, "SOUNDS", lang)
        if os.path.isdir(d):
            shutil.rmtree(d)
    for key, (text, sfn) in PHRASES.items():
        src = speak(key, text)
        dst = os.path.join(snd, "pl", key + ".wav")
        os.makedirs(os.path.dirname(dst), exist_ok=True)
        shutil.copy(src, dst)
        if sfn:
            assert len(sfn) <= 6, sfn
            for lang in ("pl", "en"):
                d = os.path.join(PKG, "SOUNDS", lang)
                os.makedirs(d, exist_ok=True)
                shutil.copy(src, os.path.join(d, sfn + ".wav"))
    # voice key -> special-function track name table for Lua
    with open(os.path.join(PKG, "SCRIPTS/PL18/voices.lua"), "w") as f:
        f.write("-- generated by snd.py: voice key -> short track name for special functions\nreturn {\n")
        for key, (text, sfn) in PHRASES.items():
            if sfn:
                f.write(f'  {key} = {{ "{sfn}", "{text}" }},\n')
        f.write("}\n")
    tot = 0
    for root, _, fs in os.walk(os.path.join(PKG, "SCRIPTS/PL18/snd")):
        tot += sum(os.path.getsize(os.path.join(root, x)) for x in fs)
    print(f"sounds: {len(PHRASES)} prompts + fx, {tot // 1024} kB")


if __name__ == "__main__":
    main()
