"""İlk Ocak sesleri: hepsi kodla üretilir (dışarıdan ses dosyası yok).
Çıktı: godot/assets/ses/*.ogg (mono, 22050 Hz, Vorbis). Çalıştır: python3 tools/ses_uret.py
Yalnız yeni müzikler (m_ilkbahar … m_senlik): python3 tools/ses_uret.py muzik
Müzik: flüt + çerçeve davulu + dem (beşli pentatonik, Re); yeni parçalarda lir, ahşap davul, mırıltı korosu, çıngırak da var. Ortam: kuş, cırcırböceği, rüzgâr, yağmur.
Efektler: tık, inşaat, balta, taş, olay, boru, kurt, doğum, ölüm, çağ, buluş, su sıçraması.
"""
import os, subprocess, tempfile
import numpy as np
from scipy.signal import fftconvolve, butter, lfilter
from scipy.io import wavfile

SR = 22050
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "godot/assets/ses")
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(7)


def t_(d):
    return np.arange(int(d * SR)) / SR


def env(n, a=0.01, r=0.2, s=1.0):
    """basit saldırı / bırakma zarfı (saniye)"""
    e = np.ones(n) * s
    na = max(1, int(a * SR)); nr = max(1, int(r * SR))
    e[:na] = np.linspace(0, s, na)
    if nr < n:
        e[-nr:] *= np.linspace(1, 0, nr)
    return e


def lp(x, f, o=2):
    b, a = butter(o, f / (SR / 2), "low")
    return lfilter(b, a, x)


def hp(x, f, o=2):
    b, a = butter(o, f / (SR / 2), "high")
    return lfilter(b, a, x)


def bp(x, f1, f2, o=2):
    b, a = butter(o, [f1 / (SR / 2), f2 / (SR / 2)], "band")
    return lfilter(b, a, x)


def reverb(x, dur=2.2, mix=0.3, damp=3000):
    n = int(dur * SR)
    ir = rng.standard_normal(n) * np.exp(-np.arange(n) / SR * (6.9 / dur))
    ir = lp(ir, damp)
    ir[0] = 0
    w = np.zeros(len(x) + n)
    c = fftconvolve(x, ir)
    w[: min(len(w), len(c))] = c[: len(w)]
    w /= np.max(np.abs(w)) + 1e-9
    d = np.zeros(len(x) + n)
    d[: len(x)] = x
    return d * (1 - mix) + w * mix * np.max(np.abs(x))


def loopify(x, fade=1.0):
    """sonu başa bindirerek kesintisiz döngü yapar"""
    n = int(fade * SR)
    y = x[:-n].copy()
    k = np.linspace(0, 1, n)
    y[:n] = y[:n] * np.sqrt(k) + x[-n:] * np.sqrt(1 - k)
    return y


def save(name, x, peak=0.9, q=3):
    x = np.asarray(x, dtype=float)
    x = x / (np.max(np.abs(x)) + 1e-9) * peak
    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as f:
        wavfile.write(f.name, SR, (x * 32767).astype(np.int16))
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", f.name, "-c:a", "libvorbis", "-q:a", str(q), os.path.join(OUT, name + ".ogg")], check=True)
        os.unlink(f.name)
    print(name, round(len(x) / SR, 1), "sn")


# ---------------- çalgılar ----------------
NOTE = {"D3": 146.83, "F3": 174.61, "G3": 196.0, "A3": 220.0, "C4": 261.63, "D4": 293.66, "E4": 329.63, "F4": 349.23,
        "G4": 392.0, "A4": 440.0, "C5": 523.25, "D5": 587.33, "F5": 698.46, "G5": 783.99, "A5": 880.0}


def flute(f, d, vib=5.0, breath=0.12):
    t = t_(d)
    v = 1 + 0.006 * np.sin(2 * np.pi * vib * t) * np.clip(t / 0.4, 0, 1)
    ph = 2 * np.pi * f * np.cumsum(v) / SR
    x = np.sin(ph) + 0.25 * np.sin(2 * ph) + 0.08 * np.sin(3 * ph)
    nz = bp(rng.standard_normal(len(t)), f * 0.8, min(f * 3, SR / 2 - 100)) * breath
    e = env(len(t), 0.08, min(0.35, d * 0.4)) * (0.85 + 0.15 * np.exp(-t * 3))
    return (x * 0.5 + nz) * e


def frame_drum(d=0.6, f0=95, hard=1.0):
    t = t_(d)
    f = f0 * (1 + 0.6 * np.exp(-t * 30))
    body = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 7)
    slap = hp(rng.standard_normal(len(t)), 900) * np.exp(-t * 60) * 0.35 * hard
    return body + slap


def drone(d, f=73.42):
    t = t_(d)
    lfo = 0.75 + 0.25 * np.sin(2 * np.pi * 0.07 * t)
    x = np.sin(2 * np.pi * f * t) + 0.5 * np.sin(2 * np.pi * 2 * f * t + 0.3) + 0.3 * np.sin(2 * np.pi * 1.5 * f * t)
    x += 0.15 * lp(rng.standard_normal(len(t)), 300)
    return x * lfo


def bell(f, d=2.5):
    t = t_(d)
    x = (np.sin(2 * np.pi * f * t) + 0.5 * np.sin(2 * np.pi * f * 2.76 * t) * np.exp(-t * 3) + 0.25 * np.sin(2 * np.pi * f * 5.4 * t) * np.exp(-t * 6))
    return x * np.exp(-t * 1.6) * env(len(t), 0.003, 0.05)


def horn(f, d=1.6):
    t = t_(d)
    v = 1 + 0.01 * np.sin(2 * np.pi * 5 * t)
    ph = 2 * np.pi * f * np.cumsum(v) / SR
    x = sum(np.sin(k * ph) / k ** 0.9 for k in range(1, 9))
    x = lp(x, 1400)
    return x * env(len(t), 0.18, 0.4)


def mix_at(buf, x, at, g=1.0):
    i = int(at * SR)
    j = min(len(buf), i + len(x))
    if i < len(buf):
        buf[i:j] += x[: j - i] * g


# ---------------- müzik ----------------
PENTA = ["D4", "F4", "G4", "A4", "C5", "D5", "F5"]


def melody(buf, start, end, rs, low=False, density=0.65):
    """sade, nefesli ezgi: kısa öbekler ve aralarda sessizlik"""
    t = start
    idx = 2
    scale = ["D3", "F3", "G3", "A3", "C4", "D4", "F4"] if low else PENTA
    while t < end - 3:
        if rs.random() > density:
            t += rs.choice([2.0, 3.0, 4.0])
            continue
        for _ in range(rs.integers(3, 7)):
            idx = int(np.clip(idx + rs.choice([-2, -1, -1, 1, 1, 2, 0]), 0, len(scale) - 1))
            d = rs.choice([0.75, 0.75, 1.5, 1.5, 2.25, 3.0])
            if t + d > end - 1:
                break
            mix_at(buf, flute(NOTE[scale[idx]], d * 1.05), t, 0.55)
            t += d
        t += rs.choice([1.5, 3.0, 4.5])


def track_day():
    D = 72.0
    rs = np.random.default_rng(11)
    buf = drone(D + 3) * 0.16
    beat = 0.75   # 80 vuruş/dk
    for k in range(int(D / beat)):
        bar = k % 8
        if bar in (0, 3, 6):
            mix_at(buf, frame_drum(0.6, 90, 1.0 if bar == 0 else 0.6), k * beat, 0.32 if bar == 0 else 0.2)
        if k % 16 == 15:
            mix_at(buf, frame_drum(0.4, 140, 0.8), k * beat + beat / 2, 0.12)
    melody(buf, 4.0, D, rs)
    x = reverb(buf, 2.4, 0.28)[: int((D + 3) * SR)]
    return loopify(x, 3.0)


def track_night():
    D = 64.0
    rs = np.random.default_rng(23)
    buf = drone(D + 3, 73.42 / 2 * 1.5) * 0.18 + drone(D + 3, 73.42) * 0.08
    melody(buf, 6.0, D, rs, low=True, density=0.45)
    x = lp(reverb(buf, 3.5, 0.45, 1800), 2500)[: int((D + 3) * SR)]
    return loopify(x, 3.0)


def track_danger():
    D = 24.0
    buf = drone(D + 2, 73.42) * 0.15
    beat = 0.375   # 160
    for k in range(int(D / beat)):
        acc = k % 4 == 0
        mix_at(buf, frame_drum(0.35, 80 if acc else 120, 1.2 if acc else 0.7), k * beat, 0.42 if acc else 0.18)
    for k, n in enumerate(["D4", "F4", "D4", "C4", "D4", "F4", "G4", "A4"]):
        mix_at(buf, horn(NOTE[n] / 2, 1.4), k * 3.0, 0.22)
    x = reverb(buf, 1.6, 0.2)[: int((D + 2) * SR)]
    return loopify(x, 2.0)


# ---------------- bestelenmiş parçalar ----------------
# Yazım: "A4:1 C5:.5 r:1" = nota:vuruş (r = es). Aynı parça ezgi, eşlik ve vurmalı katmanlarından kurulur.
def hz(n):
    k = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}[n[0]] + (n.count("b") * -1) + n.count("#")
    return 440.0 * 2 ** ((k - 9) / 12 + int(n[-1]) - 4)


def lyre(f, d=1.8):
    """koparılan bağırsak tel: üst sesler çabuk söner"""
    t = t_(d)
    x = sum(np.sin(2 * np.pi * k * f * t + k) * abs(np.sin(k * np.pi / 4.6)) / k ** 1.15 * np.exp(-t * (1.5 + 1.1 * k)) for k in range(1, 9) if k * f < SR / 2.2)
    return x * env(len(t), 0.004, 0.08) * 0.8


def wood(f, d=0.5):
    """oyma kütük davul: tok, kısa, notalı"""
    t = t_(d)
    return (np.sin(2 * np.pi * f * t) * np.exp(-t * 11) + 0.25 * np.sin(2 * np.pi * f * 3.9 * t) * np.exp(-t * 34) + lp(rng.standard_normal(len(t)), 1800) * np.exp(-t * 90) * 0.25) * env(len(t), 0.002, 0.05)


def hum(f, d):
    """ağzı kapalı mırıldanan üç kişi"""
    t = t_(d)
    x = np.zeros(len(t))
    for det, ph in [(0.996, 0.0), (1.0, 1.7), (1.005, 3.1)]:
        v = 1 + 0.005 * np.sin(2 * np.pi * (4.6 + ph * 0.2) * t + ph) * np.clip(t / 0.6, 0, 1)
        q = 2 * np.pi * f * det * np.cumsum(v) / SR + ph
        x += sum(np.sin(k * q) / k ** 1.7 for k in range(1, 7))
    x = lp(x, 900) + 0.35 * bp(x, 250, 520)
    return x * 0.28 * env(len(t), min(0.3, d * 0.3), min(0.5, d * 0.4))


def rattle(d=0.09):
    t = t_(d)
    return hp(rng.standard_normal(len(t)), 3200) * np.exp(-t * 48) * env(len(t), 0.008, 0.02)


def clap():
    t = t_(0.14)
    return bp(rng.standard_normal(len(t)), 900, 2600) * (np.exp(-t * 45) + 0.6 * np.exp(-np.abs(t - 0.018) * 160))


def cal(buf, inst, yazi, at, beat, g=0.4, uz=1.05, rs=None):
    """yazıyı çalar, bittiği anı döner; insan eli gibi küçük zaman ve güç oynamaları"""
    for p in yazi.replace("|", " ").split():
        n, d = p.split(":")
        d = float(d) * beat
        if n != "r":
            j, k = (rs.uniform(-0.008, 0.008), rs.uniform(0.86, 1.08)) if rs is not None else (0, 1)
            x = inst(hz(n), d * uz) if inst in (flute, hum) else inst(hz(n))
            mix_at(buf, x, max(0.0, at + j), g * k)
        at += d
    return at


def vur(buf, desen, at, beat, n, rs):
    """vurmalı deseni n ölçü çalar. D dum, t tek, r çıngırak, c el, . boş; her harf yarım vuruş"""
    for m in range(n):
        for i, c in enumerate(desen):
            q = at + (m * len(desen) + i) * beat / 2 + rs.uniform(0, 0.006)
            g = rs.uniform(0.85, 1.1)
            if c == "D":
                mix_at(buf, frame_drum(0.6, 84, 0.8), q, 0.34 * g)
            elif c == "t":
                mix_at(buf, frame_drum(0.3, 150, 0.9), q, 0.15 * g)
            elif c == "r":
                mix_at(buf, rattle(), q, 0.10 * g)
            elif c == "c":
                mix_at(buf, clap(), q, 0.22 * g)


def bitir(buf, D, son=3.0, oda=2.4, mix=0.28, damp=3000):
    return loopify(reverb(buf, oda, mix, damp)[: int((D + son) * SR)], son)


def track_ilkbahar():
    """lir ve flüt: karlar erimiş, hafif"""
    b = 0.70; o = 4 * b; D = 28 * o; rs = np.random.default_rng(31)
    buf = drone(D + 3, 87.31) * 0.07
    A = ["F3:.5 C4:.5 A3:.5 C4:.5 F4:.5 C4:.5 A3:.5 C4:.5", "D3:.5 A3:.5 F3:.5 A3:.5 D4:.5 A3:.5 F3:.5 A3:.5", "Bb3:.5 D4:.5 F4:.5 D4:.5 Bb3:.5 F4:.5 D4:.5 F4:.5", "C4:.5 E4:.5 G4:.5 E4:.5 C4:.5 G4:.5 E4:.5 G4:.5"]
    for k in range(28):
        cal(buf, lyre, A[0 if k == 23 else k % 4] if k < 27 else "F3:1 C4:1 F4:2", k * o, b, 0.25, rs=rs)
    e1 = "r:1 A4:1 C5:1 D5:1 | C5:2 A4:1 G4:1 | F4:1.5 G4:.5 A4:1 D5:1 | C5:3 r:1"
    e2 = "r:1 A4:1 C5:1 F5:1 | D5:2 C5:1 A4:1 | Bb4:1.5 A4:.5 G4:1 F4:1 | G4:3 r:1"
    e3 = "D5:1.5 E5:.5 F5:2 | D5:1 C5:1 A4:2 | Bb4:1 D5:1 C5:1 Bb4:1 | G4:3 r:1"
    e4 = "r:1 A4:1 C5:1 D5:1 | C5:2 A4:1 G4:1 | Bb4:1 A4:1 G4:1.5 E4:.5 | F4:3 r:1"
    for m, e in [(4, e1), (8, e2), (16, e3), (20, e4)]:
        cal(buf, flute, e, m * o, b, 0.34, rs=rs)
    vur(buf, "r...r.r.", 8 * o, b, 18, rs)
    return bitir(buf, D)


def track_yaz():
    """kütük davul ve flüt: çalışan köy, sıcak gün"""
    b = 0.60; o = 4 * b; D = 32 * o; rs = np.random.default_rng(32)
    buf = drone(D + 3, 87.31) * 0.08
    A = ["F3:1 C4:.5 A3:.5 r:.5 C4:.5 D4:.5 C4:.5", "F3:1 C4:.5 A3:.5 r:.5 A3:.5 G3:.5 A3:.5", "D3:1 A3:.5 F3:.5 r:.5 A3:.5 C4:.5 A3:.5", "C3:1 G3:.5 C4:.5 r:.5 D4:.5 C4:.5 G3:.5"]
    for k in range(32):
        cal(buf, wood, A[0 if k in (11, 27) else k % 4], k * o, b, 0.42, rs=rs)
    e1 = "A4:1 C5:.5 D5:.5 C5:2 | A4:.5 G4:.5 F4:1 A4:2 | D5:1 C5:.5 A4:.5 F4:1 A4:1 | G4:3 r:1"
    e2 = "A4:1 C5:.5 D5:.5 F5:2 | D5:.5 C5:.5 A4:1 C5:2 | D5:1 C5:.5 A4:.5 G4:1 F4:1 | F4:3 r:1"
    e3 = "F5:1.5 D5:.5 C5:1 D5:1 | C5:.5 A4:.5 G4:1 A4:2 | F4:.5 G4:.5 A4:1 C5:1 D5:1 | C5:3 r:1"
    for m, e in [(4, e1), (8, e2), (16, e3), (20, e1), (24, e2)]:
        cal(buf, flute, e, m * o, b, 0.33, rs=rs)
    for m in (12, 28):
        cal(buf, hum, "F3:2 A3:2 | C4:4 | D4:2 A3:2 | G3:4", m * o, b, 0.5, rs=rs)
    vur(buf, "D..tr.t.", 2 * o, b, 28, rs)
    return bitir(buf, D, oda=1.9, mix=0.22)


def track_guz():
    """üç vuruşlu lir: hasat bitti, göçen kuşlar"""
    b = 0.78; o = 3 * b; D = 32 * o; rs = np.random.default_rng(33)
    buf = drone(D + 3, 73.42) * 0.09
    A = ["D3:.5 A3:.5 D4:.5 F4:.5 D4:.5 A3:.5", "C3:.5 G3:.5 C4:.5 E4:.5 C4:.5 G3:.5", "Bb2:.5 F3:.5 Bb3:.5 D4:.5 Bb3:.5 F3:.5", "A2:.5 E3:.5 A3:.5 C4:.5 A3:.5 E3:.5"]
    for k in range(32):
        cal(buf, lyre, A[k % 4] if k < 31 else "D3:1 A3:1 D4:1", k * o, b, 0.27, rs=rs)
    e1 = "A4:2 F4:1 | G4:2 E4:1 | F4:1 G4:1 D4:1 | E4:3"
    e2 = "A4:1 D5:1 C5:1 | C5:2 G4:1 | Bb4:1 A4:1 F4:1 | E4:2 r:1"
    e3 = "D5:2 F5:1 | E5:1.5 D5:.5 C5:1 | D5:1 Bb4:1 F4:1 | A4:3"
    cal(buf, hum, e1.replace("4:", "3:"), 4 * o, b, 0.5, rs=rs)
    for m, e in [(8, e1), (12, e2), (20, e3), (24, e2)]:
        cal(buf, flute, e, m * o, b, 0.32, rs=rs)
    cal(buf, hum, "F3:3 | G3:3 | F3:3 | E3:3", 20 * o, b, 0.42, rs=rs)
    cal(buf, hum, "D4:2 A3:1 | C4:2 G3:1 | Bb3:2 F3:1 | A3:3", 28 * o, b, 0.42, rs=rs)
    return bitir(buf, D, oda=2.8, mix=0.32)


def track_kis():
    """çan ve mırıltı: kar sessizliği, uzun esler"""
    b = 1.0; o = 4 * b; D = 18 * o; rs = np.random.default_rng(34)
    buf = drone(D + 3, 73.42) * 0.13
    buf += bp(rng.standard_normal(len(buf)), 500, 900) * (np.maximum(0, np.sin(2 * np.pi * np.arange(len(buf)) / SR / 18.0)) ** 2) * 0.012
    can = lambda f, d=2.5: bell(f, 3.2) * 0.5
    for m, e in [(1, "D5:1 A4:1 F5:2 | E5:3 r:1"), (4, "D5:1 A4:1 C5:2 | A4:3 r:1"), (8, "F5:1 E5:1 D5:2 | A4:3 r:1"), (11, "G4:1 A4:1 C5:2 | D5:3 r:1"), (15, "D5:1 A4:1 F5:2 | D5:3 r:1")]:
        cal(buf, can, e, m * o, b, 0.3, rs=rs)
    for m, e in [(2, "D3:4 | F3:2 E3:2"), (6, "D3:3 C3:1 | D3:4"), (9, "Bb2:4 | C3:2 D3:2"), (13, "F3:2 E3:2 | D3:4")]:
        cal(buf, hum, e, m * o, b, 0.62, rs=rs)
        cal(buf, hum, e.replace("Bb2", "F3").replace("D3", "A3").replace("C3", "G3") if m != 9 else "F3:4 | G3:2 A3:2", m * o, b, 0.3, rs=rs)
    cal(buf, flute, "A4:2 G4:1 F4:1 | D4:4", 6 * o, b, 0.2, rs=rs)
    return bitir(buf, D, 4.0, 3.6, 0.42, 2400)


def track_gece2():
    """ateş başında ninni: lir ve bir ses"""
    b = 0.92; o = 3 * b; D = 26 * o; rs = np.random.default_rng(35)
    buf = drone(D + 3, 87.31 / 1) * 0.07
    A = ["F3:1 C4:1 A3:1", "D3:1 A3:1 F3:1", "Bb2:1 F3:1 D4:1", "C3:1 G3:1 E4:1"]
    for k in range(26):
        cal(buf, lyre, A[0 if k in (11, 23) else k % 4] if k < 25 else "F3:1 C4:1 F4:1", k * o, b, 0.3, rs=rs)
    n1 = "C4:2 A3:1 | F3:2 A3:1 | Bb3:1 A3:1 F3:1 | G3:3"
    n2 = "C4:2 D4:1 | A3:2 F3:1 | Bb3:1 A3:1 G3:1 | F3:3"
    for m, e in [(3, n1), (7, n2), (15, n1), (19, n2)]:
        cal(buf, hum, e, (m + 1) * o, b, 0.6, rs=rs)
    cal(buf, flute, "r:1 C5:1 A4:1 | F4:2 r:1 | r:1 D5:1 C5:1 | G4:2 r:1", 12 * o, b, 0.17, rs=rs)
    return lp(bitir(buf, D, oda=3.2, mix=0.36, damp=2200), 3200)


def track_maden():
    """Bakır ve Tunç çağı: örs gibi çan, boru, dorik lir"""
    b = 0.58; o = 4 * b; D = 32 * o; rs = np.random.default_rng(36)
    buf = drone(D + 3, 73.42) * 0.10
    A = ["D3:.5 D4:.5 A3:.5 D4:.5 F4:.5 D4:.5 A3:.5 C4:.5", "D3:.5 D4:.5 A3:.5 D4:.5 G4:.5 F4:.5 D4:.5 C4:.5", "G3:.5 D4:.5 B3:.5 D4:.5 G4:.5 D4:.5 B3:.5 D4:.5", "A3:.5 E4:.5 C4:.5 E4:.5 A4:.5 E4:.5 C4:.5 A3:.5"]
    for k in range(32):
        cal(buf, lyre, A[k % 4], k * o, b, 0.24, rs=rs)
    e1 = "D5:1.5 C5:.5 A4:1 C5:1 | D5:1 F5:1 D5:2 | B4:1 D5:1 G4:1 B4:1 | A4:3 r:1"
    e2 = "F5:1.5 E5:.5 D5:1 C5:1 | D5:1 C5:.5 A4:.5 D5:2 | B4:.5 C5:.5 D5:1 B4:1 G4:1 | A4:1 C5:1 E5:2"
    boru = lambda f, d=2.0: horn(f, 2.2)
    for m, e in [(4, e1), (8, e2), (16, e1), (20, e2)]:
        cal(buf, flute, e, m * o, b, 0.3, rs=rs)
    for m in (12, 14, 24, 28):
        cal(buf, boru, "D3:4 | A3:4", m * o, b, 0.12, rs=rs)
    cal(buf, hum, "D4:4 | F4:4 | G4:2 F4:2 | E4:4", 24 * o, b, 0.36, rs=rs)
    for k in range(2, 30, 2):
        mix_at(buf, bell(hz("D6"), 0.7), k * o + 3 * b, 0.05)
    vur(buf, "D.tDr.t.", 2 * o, b, 28, rs)
    return bitir(buf, D, oda=2.0, mix=0.24)


def track_senlik():
    """altı sekizlik oyun havası: ateşin çevresinde halka (döngü)"""
    b = 0.40; o = 3 * b; D = 40 * o; rs = np.random.default_rng(37)   # ölçü: 6 yarım vuruş
    buf = drone(D + 2, 73.42) * 0.08
    A = ["D3:1 A3:.5 D4:1 A3:.5", "D3:1 A3:.5 F4:1 D4:.5", "C3:1 G3:.5 C4:1 G3:.5", "D3:1 A3:.5 D4:.5 C4:.5 A3:.5"]
    for k in range(40):
        cal(buf, wood, A[k % 4], k * o, b, 0.34, rs=rs)
    e1 = "D5:.5 C5:.5 A4:.5 C5:1 A4:.5 | F4:.5 G4:.5 A4:.5 D5:1.5 | C5:.5 A4:.5 G4:.5 E4:1 G4:.5 | A4:1.5 D4:1.5"
    e2 = "F5:1 D5:.5 C5:.5 D5:.5 A4:.5 | F4:.5 A4:.5 C5:.5 D5:1.5 | E5:.5 D5:.5 C5:.5 G4:1 C5:.5 | D5:2.5 r:.5"
    e3 = "A4:1.5 F4:1 A4:.5 | D5:1.5 A4:1.5 | G4:1 A4:.5 C5:1 G4:.5 | A4:3"
    for m, e in [(4, e1), (8, e2), (12, e1), (16, e2), (24, e3), (28, e1), (32, e2), (36, e2)]:
        cal(buf, flute, e, m * o, b, 0.3, uz=0.92, rs=rs)
    for m in (20, 24):
        cal(buf, hum, "D4:1.5 D4:1 C4:.5 | D4:1.5 F4:1.5 | E4:1.5 C4:1.5 | D4:3", m * o, b, 0.42, rs=rs)
    vur(buf, "D.rt.r", 0, b, 40, rs)
    vur(buf, "...c..", 8 * o, b, 32, rs)
    return bitir(buf, D, 2.0, 1.5, 0.2)


def track_ezgi():
    """ocak başında kaval ve davul: dört ayrı kısa ezgi art arda (her biri 9 sn; oyun her akşam birini çalar)"""
    b = 0.5; o = 4 * b; D = 36.0; rs = np.random.default_rng(41)
    buf = np.zeros(int((D + 3) * SR))
    E = ["D5:1 C5:.5 D5:.5 A4:1 G4:1 | A4:1 C5:.5 D5:.5 F5:2 | E5:.5 D5:.5 C5:1 A4:1 G4:.5 C5:.5 | D5:3 r:1",
         "A4:.5 C5:.5 D5:1 D5:.5 F5:.5 D5:1 | C5:1 A4:.5 G4:.5 A4:2 | A4:.5 C5:.5 D5:1 G5:1 F5:.5 D5:.5 | D5:3 r:1",
         "F5:1.5 E5:.5 D5:1 C5:1 | D5:.5 C5:.5 A4:1 C5:2 | G4:1 A4:.5 C5:.5 D5:1 C5:.5 A4:.5 | D5:3 r:1",
         "D5:.5 D5:.5 A4:1 D5:.5 F5:.5 G5:1 | F5:.5 D5:.5 C5:1 A4:2 | C5:1 D5:.5 C5:.5 A4:1 E4:1 | D4:3 r:1"]
    P = ["D..tD.t.", "D.t.D.tt", "D..t..Dt", "D.ttD.t."]
    for k in range(4):
        cal(buf, flute, E[k], k * 9.0 + 0.15, b, 0.55, uz=0.96, rs=rs)
        vur(buf, P[k], k * 9.0 + 0.15, b, 4, rs)
    return reverb(buf, 1.4, 0.18)[: int(D * SR)]



YENI = {"m_ilkbahar": track_ilkbahar, "m_yaz": track_yaz, "m_guz": track_guz, "m_kis": track_kis, "m_gece2": track_gece2, "m_maden": track_maden, "m_senlik": track_senlik, "e_ezgi": track_ezgi}


def dengele(x, rms=0.15, tepe=0.85):
    """parçalar aynı yükseklikte duyulsun: ortalama güç eşitlenir, tepeler yumuşak kırpılır"""
    x = np.asarray(x, float) - np.mean(x)
    x = x / (np.sqrt(np.mean(x ** 2)) + 1e-9) * rms
    return np.tanh(x / tepe) * tepe


def yeni_muzik(ad):
    global rng
    rng = np.random.default_rng(len(ad) * 100 + ord(ad[2]))   # sıradan bağımsız: hep aynı dosya çıkar
    x = dengele(YENI[ad]())
    save(ad, x, float(np.max(np.abs(x))))


# ---------------- ortam ----------------
def chirp(d, f0, f1):
    t = t_(d)
    f = np.linspace(f0, f1, len(t)) * (1 + 0.04 * np.sin(2 * np.pi * 35 * t))
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.sin(np.pi * t / d) ** 2


def amb_birds():
    D = 16.0
    buf = lp(rng.standard_normal(int((D + 1) * SR)), 500) * 0.05
    rs = np.random.default_rng(5)
    t = 0.3
    while t < D:
        kind = rs.integers(0, 3)
        base = rs.uniform(2200, 4200)
        if kind == 0:
            for k in range(rs.integers(2, 5)):
                mix_at(buf, chirp(0.08, base, base * 1.3), t + k * 0.12, 0.25)
        elif kind == 1:
            mix_at(buf, chirp(0.35, base * 1.2, base * 0.7), t, 0.2)
        else:
            for k in range(3):
                mix_at(buf, chirp(0.05, base, base * 0.9), t + k * 0.07, 0.18)
        t += rs.uniform(0.8, 2.6)
    return loopify(reverb(buf, 1.2, 0.2)[: int((D + 1) * SR)], 1.0)


def amb_crickets():
    D = 12.0
    t = t_(D + 1)
    buf = np.zeros(len(t))
    for f, rate, ph in [(4400, 17, 0), (4800, 19, 1.3), (4100, 15, 2.1)]:
        puls = (np.sin(2 * np.pi * rate * t + ph) > 0.4).astype(float)
        gate = (np.sin(2 * np.pi * 0.35 * t + ph * 2) > -0.2).astype(float)
        buf += np.sin(2 * np.pi * f * t) * lp(puls * gate, 120) * 0.3
    buf += lp(rng.standard_normal(len(t)), 400) * 0.04
    return loopify(buf, 1.0)


def amb_wind():
    D = 14.0
    n = int((D + 2) * SR)
    x = rng.standard_normal(n)
    t = np.arange(n) / SR
    g = 0.55 + 0.45 * np.sin(2 * np.pi * 0.09 * t) * np.sin(2 * np.pi * 0.23 * t + 1)
    lo = lp(x, 420) * g
    whistle = bp(x, 700, 1100) * (np.maximum(0, np.sin(2 * np.pi * 0.11 * t)) ** 3) * 0.6
    return loopify(lo + whistle, 2.0)


def amb_rain():
    D = 12.0
    n = int((D + 1) * SR)
    x = hp(lp(rng.standard_normal(n), 6000), 600) * 0.5
    for _ in range(int(D * 40)):
        i = rng.integers(0, n - 400)
        x[i:i + 300] += hp(rng.standard_normal(300), 2500) * np.exp(-np.arange(300) / 40) * rng.uniform(0.3, 1.2)
    return loopify(x, 1.0)


# ---------------- efektler ----------------
def knock(f=180, d=0.18):
    t = t_(d)
    return (np.sin(2 * np.pi * f * t) * 0.8 + hp(rng.standard_normal(len(t)), 1500) * 0.3) * np.exp(-t * 35)


def sfx_all():
    save("s_tik", knock(900, 0.06) * 0.6, 0.5)
    b = np.zeros(int(1.6 * SR)); mix_at(b, knock(170), 0); mix_at(b, knock(150), 0.22); mix_at(b, bell(NOTE["A4"], 1.3) * 0.35, 0.42)
    save("s_insa", b, 0.6)
    t = t_(0.25)
    save("s_balta", (np.sin(2 * np.pi * 120 * t * (1 + 0.5 * np.exp(-t * 40))) * np.exp(-t * 18) + lp(rng.standard_normal(len(t)), 2500) * np.exp(-t * 30) * 0.8), 0.5)
    t = t_(0.3)
    save("s_tas", (hp(rng.standard_normal(len(t)), 2000) * np.exp(-t * 45) + np.sin(2 * np.pi * 1850 * t) * np.exp(-t * 25) * 0.4 + np.sin(2 * np.pi * 2730 * t) * np.exp(-t * 30) * 0.25), 0.45)
    b = np.zeros(int(2.4 * SR)); mix_at(b, bell(NOTE["D5"]), 0); mix_at(b, bell(NOTE["A4"]) * 0.6, 0.18)
    save("s_olay", reverb(b, 1.5, 0.25), 0.55)
    save("s_boru", reverb(horn(NOTE["D3"] / 1.0, 2.2) + horn(NOTE["A3"] / 1.0, 2.2) * 0.4, 2.0, 0.3), 0.75)
    t = t_(2.6)
    f = np.interp(t, [0, 0.5, 1.6, 2.6], [380, 690, 620, 430]) * (1 + 0.012 * np.sin(2 * np.pi * 6 * t))
    howl = (np.sin(2 * np.pi * np.cumsum(f) / SR) + 0.2 * np.sin(4 * np.pi * np.cumsum(f) / SR)) * env(len(t), 0.4, 0.9)
    save("s_kurt", reverb(howl + bp(rng.standard_normal(len(t)), 500, 1500) * 0.05 * env(len(t), 0.4, 0.9), 3.0, 0.45), 0.6)
    b = np.zeros(int(2.4 * SR))
    for k, n in enumerate(["D5", "F5", "A5"]):
        mix_at(b, bell(NOTE[n], 1.6) * 0.5, k * 0.16)
    save("s_dogum", reverb(b, 1.6, 0.3), 0.5)
    b = np.zeros(int(3.0 * SR)); mix_at(b, frame_drum(1.2, 60, 0.4), 0); mix_at(b, flute(NOTE["A3"], 0.8) * 0.5, 0.3); mix_at(b, flute(NOTE["F3"], 1.4) * 0.5, 1.0)
    save("s_olum", reverb(b, 2.5, 0.35), 0.55)
    b = np.zeros(int(4.5 * SR))
    for k in range(10):
        mix_at(b, frame_drum(0.3, 110, 0.8), k * 0.09, 0.3 + k * 0.05)
    mix_at(b, frame_drum(1.0, 70, 1.2), 0.95, 0.9)
    for n in ["D3", "A3", "D4"]:
        mix_at(b, horn(NOTE[n], 2.6) * 0.35, 1.0)
    save("s_cag", reverb(b, 2.5, 0.3), 0.8)
    b = np.zeros(int(1.8 * SR))
    for k, n in enumerate(["A4", "D5", "G5", "A5"]):
        mix_at(b, bell(NOTE[n], 1.0) * 0.3, k * 0.07)
    save("s_bulus", reverb(b, 1.4, 0.3), 0.45)
    t = t_(0.5)
    save("s_sicra", bp(rng.standard_normal(len(t)), 600, 4000) * np.exp(-t * 12) * env(len(t), 0.01, 0.2), 0.35)


if __name__ == "__main__":
    import sys
    from multiprocessing import Pool
    with Pool(4) as p:
        p.map(yeni_muzik, YENI)
    if "muzik" in sys.argv:
        sys.exit()
    save("m_gun", track_day(), 0.75)
    save("m_gece", track_night(), 0.7)
    save("m_tehlike", track_danger(), 0.8)
    save("a_kus", amb_birds(), 0.6)
    save("a_cekirge", amb_crickets(), 0.45)
    save("a_ruzgar", amb_wind(), 0.6)
    save("a_yagmur", amb_rain(), 0.6)
    sfx_all()
