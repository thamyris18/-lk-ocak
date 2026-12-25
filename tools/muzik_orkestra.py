"""Gerçek çalgı kayıtlarıyla müzik (stereo, 44,1 kHz). Ezgiler tools/ses_uret.py'deki yazımla: "A4:1 C5:.5 r:1" = nota:vuruş.
Çalgılar: Versilian Community Sample Library (VCSL), CC0 1.0 (serbest; kaynak göstermek zorunlu değil)
  git clone --depth 1 https://github.com/sgossner/vcsl      (kayıtlar depoya konmaz, yalnız bu araç okur)
Çalıştır: python3 tools/muzik_orkestra.py <vcsl klasörü> <çıktı klasörü> [parça ...] [--mp3]
Kulakla değil ölçerek akort: her kaydın perdesi bulunur, adındaki notadan sapması düzeltilir; vuruş anı ilk örneğe çekilir.
"""
import glob
import os
import re
import subprocess
import sys
import tempfile

import numpy as np
from scipy.io import wavfile
from scipy.ndimage import map_coordinates
from scipy.signal import butter, fftconvolve, resample_poly, sosfiltfilt, sosfilt

SR = 44100
AD = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def midi(n):
    """'Bb3' → 58"""
    return AD[n[0]] + n.count("#") - n[1:].count("b") + 12 * (int(n[-1]) + 1)


def hz(m):
    return 440.0 * 2 ** ((m - 69) / 12)


def suz(x, f, tur, o=2):
    return sosfiltfilt(butter(o, np.asarray(f) / (SR / 2), tur, output="sos"), x, axis=0)


def oku(yol):
    sr, x = wavfile.read(yol)
    x = x.astype(np.float64) / (np.iinfo(x.dtype).max if np.issubdtype(x.dtype, np.integer) else 1.0)
    if x.ndim == 1:
        x = np.stack([x, x], 1)
    if sr != SR:
        g = np.gcd(sr, SR)
        x = resample_poly(x, SR // g, sr // g, axis=0)
    return x[:, :2]


def basla(x, esik=0.03):
    """vuruş anından önceki sessizliği atar (8 ms pay)"""
    e = np.abs(x).max(1)
    i = np.argmax(e > e.max() * esik)
    x = x[max(0, i - int(0.004 * SR)):].copy()
    n = int(0.003 * SR)
    x[:n] *= np.linspace(0, 1, n)[:, None]
    return x


def nefes(x):
    """nefesli kayıtta ağır açılan girişi kısaltır: ses asıl gücünün yarısına vardığı yerden başlar (ezgi vuruşun gerisinde kalmaz)"""
    k = SR // 100
    e = np.sqrt((x[:len(x) // k * k].mean(1).reshape(-1, k) ** 2).mean(1))
    if len(e) < 60:
        return x
    i = max(0, int(np.argmax(e > np.median(e[25:90]) * 0.5)) - 2) * k
    x = x[i:].copy()
    n = int(0.022 * SR)
    x[:n] *= (0.5 - 0.5 * np.cos(np.linspace(0, np.pi, n)))[:, None]
    return x


def perde(x, f0):
    """kaydın asıl perdesi (Hz): beklenen notanın ±2,5 yarım ses yakınında özilinti tepesi"""
    m = x.mean(1)
    i = int(0.08 * SR)
    m = m[i:i + int(0.7 * SR)]
    if len(m) < 4096:
        return f0
    m = (m - m.mean()) * np.hanning(len(m))
    n = 1 << int(np.ceil(np.log2(len(m) * 2)))
    r = np.fft.irfft(np.abs(np.fft.rfft(m, n)) ** 2)
    lo, hi = SR / (f0 * 2 ** (2.5 / 12)), SR / (f0 * 2 ** (-2.5 / 12))
    # yüksek notada tek dalga boyu az örnek tutar: 4 dalga boyundaki tepe daha keskin ölçer
    k = max(1, int(600 / (SR / f0)))
    a, b = int(lo), int(np.ceil(hi)) + 1
    p = a + int(np.argmax(r[a:b]))
    for kk in range(2, k + 1):
        q = int(round(p / (kk - 1) * kk)) if kk > 1 else p
        a, b = q - max(2, int(SR / f0 / 6)), q + max(2, int(SR / f0 / 6)) + 1
        p = a + int(np.argmax(r[a:b]))
    if 0 < p < len(r) - 1:
        y0, y1, y2 = r[p - 1], r[p], r[p + 1]
        d = (y0 - y2) / (2 * (y0 - 2 * y1 + y2) + 1e-12)
        return SR * k / (p + np.clip(d, -1, 1))
    return f0


def kaydir(x, oran):
    """çalma hızını oran kadar değiştirir (perde kayar)"""
    if abs(oran - 1) < 1e-4:
        return x
    n = int(len(x) / oran)
    k = np.arange(n) * oran
    return np.stack([map_coordinates(x[:, c], [k], order=3, mode="constant") for c in range(2)], 1)


class Calgi:
    """notalı çalgı: en yakın kayıt seçilir, akordu düzeltilip istenen notaya kaydırılır"""

    def __init__(self, kok, desen, ofs=12, guc=1.0, ufle=False):      # VCSL adlarında orta do C3 yazılı: bir oktav pes
        self.S = {}
        self.sap = []
        for p in sorted(glob.glob(os.path.join(kok, desen), recursive=True)):
            m = re.search(r"_([A-G]#?)(-?\d)(?=[_.])", os.path.basename(p))
            if not m:
                continue
            n = midi(m.group(1) + m.group(2)) + ofs
            if n in self.S or "_B4_k15" in p:         # bu kalimba kaydı adındaki nota değil
                continue
            self.S[n] = p
        self.on = {}
        self.guc = guc
        self.ufle = ufle
        assert self.S, desen

    def al(self, n):
        if n not in self.on:
            x = basla(oku(self.S[n]))
            if self.ufle:
                x = nefes(x)
            f = perde(x, hz(n))
            self.sap.append((n, round(12 * np.log2(f / hz(n)) * 100)))
            r = np.sqrt((x[:int(0.35 * SR)] ** 2).mean()) + 1e-9
            self.on[n] = (x / r * 0.1, f)
        return self.on[n]

    def __call__(self, m, d=None, v=1.0, sal=0.09, atak=0.0):
        n = min(self.S, key=lambda q: (abs(q - m), q))
        x, f = self.al(n)
        x = kaydir(x, hz(m) / f)
        if d is not None:
            k = int((d + sal) * SR)
            if len(x) < k:                       # kayıt kısaysa ortası uzatılır (yumuşak bindirmeyle)
                x = uzat(x, k)
            x = x[:k].copy()
            s = min(len(x), int(sal * SR))
            x[-s:] *= (np.cos(np.linspace(0, np.pi, s)) * 0.5 + 0.5)[:, None]
        else:
            x = x.copy()
            s = min(len(x), int(0.05 * SR))
            x[-s:] *= np.linspace(1, 0, s)[:, None]
        if atak:
            s = min(len(x), int(atak * SR))
            x[:s] *= np.linspace(0, 1, s)[:, None] ** 0.7
        return x * v * self.guc


def uzat(x, n):
    a, b = int(len(x) * 0.35), int(len(x) * 0.8)
    par = x[a:b]
    s = min(int(0.12 * SR), len(par) // 3)
    y = x[:b].copy()
    w = np.linspace(0, 1, s)[:, None]
    while len(y) < n:
        y[-s:] = y[-s:] * np.sqrt(1 - w) + par[:s] * np.sqrt(w)
        y = np.concatenate([y, par[s:]])
    return y


class Vurma:
    """vurmalı çalgı: her vuruşta sıradaki kayıt (aynı ses art arda gelmez)"""

    def __init__(self, kok, *desen, guc=1.0):
        self.L = [q for d in desen for q in sorted(glob.glob(os.path.join(kok, d), recursive=True))]
        assert self.L, desen
        self.on = {}
        self.i = 0
        self.guc = guc

    def __call__(self, v=1.0, oran=1.0):
        p = self.L[self.i % len(self.L)]
        self.i += 1
        if p not in self.on:
            x = basla(oku(p))
            self.on[p] = x / (np.abs(x).max() + 1e-9)
        return kaydir(self.on[p], oran) * v * self.guc


def oda(dur=2.4, ton=3200, on=0.022, sr=5):
    """yumuşak vadi yankısı: erken yansımalar ve tizi çabuk sönen kuyruk (sağ ve sol ayrı)"""
    rng = np.random.default_rng(sr)
    n = int(dur * SR)
    t = np.arange(n) / SR
    h = rng.standard_normal((n, 2)) * np.exp(-t * 6.9 / dur)[:, None]
    ince = suz(h, ton, "low")
    koyu = suz(rng.standard_normal((n, 2)) * np.exp(-t * 6.9 / (dur * 0.45))[:, None], [ton, 9000], "band") * 0.6
    h = ince + koyu
    h = suz(h, 180, "high")
    h[:int(0.03 * SR)] *= np.linspace(0, 1, int(0.03 * SR))[:, None]
    for k in range(7):
        i = int((0.011 + 0.0083 * k ** 1.15) * SR)
        h[i, k % 2] += 3.0 * 0.78 ** k * (1 if k % 3 else -1)
    h /= np.sqrt((h ** 2).sum(0))
    return np.concatenate([np.zeros((int(on * SR), 2)), h])


class Masa:
    """karışım masası: her kanalın yeri (−1 sol … 1 sağ), yankı payı ve tonu ayrı"""

    def __init__(self, sure, yanki=None):
        self.n = int(sure * SR)
        self.kuru = np.zeros((self.n, 2))
        self.islak = np.zeros((self.n, 2))
        self.ir = yanki if yanki is not None else oda()

    def koy(self, x, t, yer=0.0, g=1.0, pay=0.25):
        i = int(round(t * SR))
        if i < 0:
            x, i = x[-i:], 0
        j = min(self.n, i + len(x))
        if i >= j:
            return
        a = (yer + 1) * np.pi / 4
        lr = np.array([np.cos(a), np.sin(a)]) * np.sqrt(2)
        # stereo kayıt hafif daraltılıp yerine konur
        m = x.mean(1, keepdims=True)
        y = (m + (x - m) * 0.6) * lr * g
        self.kuru[i:j] += y[:j - i]
        self.islak[i:j] += y[:j - i] * pay

    def bitir(self, D, son):
        w = np.stack([fftconvolve(self.islak[:, c], self.ir[:, c])[:self.n] for c in range(2)], 1)
        x = (self.kuru + w)[:int((D + son) * SR)]
        x = suz(x, 32, "high")
        k = int(son * SR)
        y = x[:-k].copy()                        # sonu başa bindirilir: kesintisiz döngü
        w = np.linspace(0, 1, k)[:, None]
        y[:k] = y[:k] * np.sqrt(w) + x[-k:] * np.sqrt(1 - w)
        return y


def kis(x, esik=0.18, oran=2.2):
    """hafif sıkıştırma: ani tepeler yumuşar, sessiz yerler duyulur"""
    e = np.sqrt(sosfilt(butter(1, 6 / (SR / 2), "low", output="sos"), (x ** 2).mean(1)).clip(0) * 2) + 1e-6
    g = np.where(e > esik, (e / esik) ** (1 / oran - 1), 1.0)
    return x * g[:, None]


def kaydet(ad, x, klasor, lufs=-19.0, mp3=False, q=3.5):
    """ses yüksekliği ffmpeg ebur128 ile ölçülür, hepsi aynı yüksekliğe getirilir"""
    x = kis(x)
    with tempfile.TemporaryDirectory() as t:
        w = os.path.join(t, "a.wav")

        def yaz_(y):
            wavfile.write(w, SR, (np.clip(y, -1, 1) * 32767).astype(np.int16))
        yaz_(x / np.abs(x).max() * 0.7)
        r = subprocess.run(["ffmpeg", "-hide_banner", "-i", w, "-af", "ebur128", "-f", "null", "-"], capture_output=True, text=True).stderr
        L = float(re.findall(r"I:\s+(-?[\d.]+) LUFS", r)[-1])
        y = x / np.abs(x).max() * 0.7 * 10 ** ((lufs - L) / 20)
        t_ = 0.84
        y = np.where(np.abs(y) > t_ * 0.7, np.sign(y) * (t_ * 0.7 + np.tanh((np.abs(y) - t_ * 0.7) / (t_ * 0.3)) * t_ * 0.3), y)
        yaz_(y)
        yol = os.path.join(klasor, ad + (".mp3" if mp3 else ".ogg"))
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", w] + (["-c:a", "libmp3lame", "-b:a", "192k"] if mp3 else ["-c:a", "libvorbis", "-q:a", str(q)]) + [yol], check=True)
    print("%-14s %5.1f sn  %.0f KB  tepe %.2f" % (ad, len(y) / SR, os.path.getsize(yol) / 1e3, np.abs(y).max()), flush=True)
    return yol


class Takim:
    def __init__(self, kok):
        EB, CC = "Aerophones/Edge-blown Aerophones", "Chordophones"
        MS = "Membranophones/Struck Membranophones"
        I = "Idiophones/Struck Idiophones"
        self.oka = Calgi(kok, EB + "/Ocarina, Typical/Sustains/SusVib/*.wav", ufle=True)
        self.oka_duz = Calgi(kok, EB + "/Ocarina, Typical/Sustains/Sus/*.wav", ufle=True)
        self.kaval = Calgi(kok, EB + "/Baroque Tenor Recorder/SusVib/*.wav", ufle=True)
        self.kaval_duz = Calgi(kok, EB + "/Baroque Tenor Recorder/Sustain/*.wav", ufle=True)
        self.kaval_kes = Calgi(kok, EB + "/Baroque Tenor Recorder/Staccato/*.wav")
        self.pes = Calgi(kok, EB + "/Baroque Bass Recorder/Sustain/*.wav", ufle=True)
        self.arp = Calgi(kok, CC + "/Composite Chordophones/Folk Harp/*_v2_*.wav")
        self.santur = Calgi(kok, CC + "/Zithers/Psaltery*/**/*Pluck*.wav")
        self.yayli = Calgi(kok, CC + "/Zithers/Psaltery*/**/*LongBow*.wav")
        self.kalimba = Calgi(kok, "Idiophones/Plucked Idiophones/Kalimba, Kenya/*.wav")
        self.balafon = Calgi(kok, I + "/Balafon/**/*.wav")
        self.dum = Vurma(kok, MS + "/Frame Drum/HDrumL_Hit_v2*.wav", MS + "/Frame Drum/HDrumL_Hit_v3*.wav")
        self.dum_yum = Vurma(kok, MS + "/Frame Drum/HDrumL_HitMuted*.wav")
        self.tek = Vurma(kok, MS + "/Frame Drum/HDrumS_Hit_v2*.wav", MS + "/Frame Drum/HDrumS_HitMuted_v3*.wav")
        self.el = Vurma(kok, MS + "/Frame Drum/HDrumS_Hand*.wav", MS + "/Frame Drum/HDrumL_Hand*.wav")
        self.cin = Vurma(kok, I + "/Shaker, Small/Mid_ShakerHighFaster_Down*.wav", I + "/Shaker, Small/Mid_ShakerHighFaster_Up*.wav")
        self.cinb = Vurma(kok, I + "/Shaker, Small/Mid_ShakerDouble_Down*.wav")
        self.alkis = Vurma(kok, I + "/Claps/*.wav")
        self.kutuk_p = Vurma(kok, I + "/Slit Drum/LogDrumLo*.wav")
        self.kutuk_t = Vurma(kok, I + "/Slit Drum/LogDrumHi*.wav")
        self.cubuk = Vurma(kok, I + "/Claves/*.wav")
        self.okyanus = Vurma(kok, "Membranophones/Other Membranophones/Ocean Drum/*.wav")


def cal(M, inst, yazi, at, vurus, v=0.4, yer=0.0, pay=0.3, rs=None, uz=1.0, sal=0.10, atak=0.0, sus=0.0, kay=0, tiz=None):
    """nefesli ve yaylı: notalar bağlı çalınır; öbeğin ortası daha dolgun, uzun notalara bazen küçük bir çarpma girer (sus)"""
    N = [q.split(":") for q in yazi.replace("|", " ").split()]
    top = sum(float(d) for _, d in N)
    gec = 0.0
    onceki = None
    for k, (n, d) in enumerate(N):
        d = float(d)
        if n != "r":
            m = midi(n) + kay
            sd = d * vurus
            t = at + gec * vurus + (rs.normal(0, 0.007) if rs is not None else 0.0)
            g = v * (0.80 + 0.28 * np.sin(np.pi * min(1.0, (gec % 8 + d / 2) / 8))) * (rs.uniform(0.93, 1.06) if rs is not None else 1.0)
            I = inst
            if isinstance(inst, tuple):          # (düz, titreşimli, kısa): süreye göre
                I = inst[1] if sd > 0.75 else inst[0] if sd > 0.24 or len(inst) < 3 else inst[2]
            if sus and sd > 0.8 and rs is not None and rs.random() < sus:
                kom = tiz.get(m % 12, 2) if tiz else 2
                M.koy(I(m + kom, 0.055, g * 0.75, sal=0.03), t - 0.035, yer, 1.0, pay)
                t += 0.03
            M.koy(I(m, sd * uz, g, sal=sal, atak=atak if onceki is None else atak * 0.6), t, yer, 1.0, pay)
            onceki = m
        else:
            onceki = None
        gec += d
    return at + top * vurus


def tel(M, inst, yazi, at, vurus, v=0.3, yer=0.0, pay=0.25, rs=None, uzun=2.6, kay=0):
    """koparılan teller: çınlayarak söner; ölçünün ilk vuruşu vurgulu"""
    gec = 0.0
    for q in yazi.replace("|", " ").split():
        n, d = q.split(":")
        if n != "r":
            g = v * (1.18 if gec % 4 == 0 else 0.92 if (gec * 2) % 2 == 0 else 0.78) * rs.uniform(0.86, 1.08)
            M.koy(inst(midi(n) + kay, uzun, g, sal=0.7), at + gec * vurus + rs.normal(0, 0.008), yer, 1.0, pay)
        gec += float(d)


def vur(M, T, desen, at, vurus, n, rs, v=1.0, kat=None):
    """D dum, d yumuşak dum, t tek, h el, r çıngırak, R çift çıngırak, c alkış, k kütük pes, K kütük tiz, x çubuk; her harf yarım vuruş"""
    A = {"D": (T.dum, 0.52, -0.08, 0.16), "d": (T.dum_yum, 0.40, -0.08, 0.14), "t": (T.tek, 0.20, 0.22, 0.2), "h": (T.el, 0.16, 0.2, 0.2),
         "r": (T.cin, 0.085, 0.5, 0.12), "R": (T.cinb, 0.095, 0.5, 0.12), "c": (T.alkis, 0.17, -0.35, 0.35), "k": (T.kutuk_p, 0.26, -0.4, 0.2),
         "K": (T.kutuk_t, 0.20, -0.45, 0.2), "x": (T.cubuk, 0.09, 0.4, 0.4)}
    for m in range(n):
        for i, c in enumerate(desen):
            if c == ".":
                continue
            I, g, yer, pay = A[c]
            q = at + (m * len(desen) + i) * vurus / 2 + rs.normal(0.002, 0.005)
            M.koy(I(g * v * rs.uniform(0.82, 1.1), rs.uniform(0.985, 1.015)), max(0, q), yer, 1.0, pay)


def dem(M, T, notalar, at, sure, v=0.07, rs=None):
    """arkadaki dem: pes blok flütler, çok yavaş girip çıkar"""
    for k, n in enumerate(notalar):
        M.koy(T.pes(midi(n), sure, v, sal=1.6, atak=1.8), at, -0.3 + 0.6 * k / max(1, len(notalar) - 1), 1.0, 0.6)


RE = {2: 3, 5: 2, 7: 2, 9: 3, 0: 2, 10: 2, 4: 1}       # çarpma: üstteki gam sesi (yarım ses)


def bahar(T):
    """karlar erimiş: arp, okarina, blok flüt cevap verir"""
    b = 0.70; o = 4 * b; D = 28 * o; rs = np.random.default_rng(31)
    M = Masa(D + 5, oda(2.6, 3400))
    A = ["F3:.5 C4:.5 A3:.5 C4:.5 F4:.5 C4:.5 A3:.5 C4:.5", "D3:.5 A3:.5 F3:.5 A3:.5 D4:.5 A3:.5 F3:.5 A3:.5", "Bb2:.5 F3:.5 D4:.5 F3:.5 Bb3:.5 F3:.5 D4:.5 F4:.5", "C3:.5 G3:.5 E4:.5 G3:.5 C4:.5 G3:.5 E4:.5 G4:.5"]
    P = ["F2", "D2", "Bb1", "C2"]
    for k in range(28):
        i = 0 if k in (23, 27) else k % 4
        tel(M, T.arp, A[i] if k < 27 else "F3:1 C4:1 F4:2", k * o, b, 0.30, -0.25, 0.3, rs)
        M.koy(T.arp(midi(P[i]), 3.2, 0.34 if k > 7 else 0.24, sal=0.9), k * o, 0.0, 1.0, 0.2)
        if k % 4 == 3 and k > 3:                 # öbek sonunda santur serpintisi
            tel(M, T.santur, "C6:.25 A5:.25 G5:.25 F5:.25 C5:1", k * o + 2 * b, b, 0.07, 0.45, 0.6, rs)
    for k in range(0, 28, 4):
        dem(M, T, ["F3", "C4"] if k % 8 == 0 else ["F3", "A3"], k * o, 4 * o - 1.0, 0.045)
    e1 = "r:1 A4:1 C5:1 D5:1 | C5:2 A4:1 G4:1 | F4:1.5 G4:.5 A4:1 D5:1 | C5:3 r:1"
    e2 = "r:1 A4:1 C5:1 F5:1 | D5:2 C5:1 A4:1 | Bb4:1.5 A4:.5 G4:1 F4:1 | G4:3 r:1"
    e3 = "D5:1.5 E5:.5 F5:2 | D5:1 C5:1 A4:2 | Bb4:1 D5:1 C5:1 Bb4:1 | G4:3 r:1"
    e4 = "r:1 A4:1 C5:1 D5:1 | C5:2 A4:1 G4:1 | Bb4:1 A4:1 G4:1.5 E4:.5 | F4:3 r:1"
    oka, kav = (T.oka_duz, T.oka), (T.kaval_duz, T.kaval)
    cal(M, oka, e1, 4 * o, b, 0.44, 0.12, 0.34, rs, sus=0.5, tiz=RE)
    cal(M, oka, e2, 8 * o, b, 0.46, 0.12, 0.34, rs, sus=0.5, tiz=RE)
    cal(M, kav, "r:2 F5:.5 E5:.5 D5:1 | r:4 | r:2 D5:.5 C5:.5 Bb4:1 | r:1 G4:.5 A4:.5 Bb4:.5 C5:.5 E5:1", 12 * o, b, 0.26, -0.4, 0.4, rs, tiz=RE)   # flüt tek başına, kuş gibi
    cal(M, oka, e3, 16 * o, b, 0.48, 0.12, 0.34, rs, sus=0.6, tiz=RE)
    cal(M, kav, "Bb4:1.5 C5:.5 D5:2 | Bb4:1 A4:1 F4:2 | G4:1 Bb4:1 A4:1 G4:1 | E4:3 r:1", 16 * o, b, 0.24, -0.4, 0.4, rs)          # ikinci ses
    cal(M, oka, e4, 20 * o, b, 0.46, 0.12, 0.34, rs, sus=0.5, tiz=RE)
    cal(M, kav, "r:4 | r:2 C5:1 Bb4:1 | D4:2 E4:2 | F4:3 r:1", 20 * o, b, 0.22, -0.4, 0.4, rs)
    cal(M, kav, "r:2 A4:1 C5:1 | D5:2 C5:2 | A4:4", 24 * o, b, 0.22, -0.4, 0.45, rs)
    vur(M, T, "r.r.r.rr", 8 * o, b, 18, rs, 0.8)
    vur(M, T, "d...h.h.", 8 * o, b, 4, rs, 0.55)
    vur(M, T, "d...h.hh", 16 * o, b, 8, rs, 0.75)
    return M.bitir(D, 5.0)


def senlik(T):
    """altı sekizlik oyun havası: ateşin çevresinde halka; davullar, balafon, kaval, alkış"""
    b = 0.40; o = 3 * b; D = 40 * o; rs = np.random.default_rng(37)
    M = Masa(D + 3, oda(1.5, 3600, sr=8))
    A = ["D3:1 A3:.5 D4:1 A3:.5", "D3:1 A3:.5 F4:1 D4:.5", "C3:1 G3:.5 C4:1 G3:.5", "D3:1 A3:.5 D4:.5 C4:.5 A3:.5"]
    for k in range(40):
        i = k % 4
        tel(M, T.balafon, A[i], k * o, b, 0.30, -0.3, 0.2, rs, 1.0, kay=12)
        if k >= 4:
            M.koy(T.arp(midi(["D2", "D2", "C2", "D2"][i]), 1.2, 0.34, sal=0.4), k * o, 0, 1.0, 0.12)
            M.koy(T.arp(midi(["A2", "A2", "G2", "A2"][i]), 0.9, 0.2, sal=0.3), k * o + 1.5 * b, 0, 1.0, 0.12)
        if k >= 20:                               # ikinci yarıda teller de katılır
            tel(M, T.arp, ["D4:.5 F4:.5 A4:.5 D4:.5 F4:.5 A4:.5", "D4:.5 F4:.5 A4:.5 D4:.5 F4:.5 A4:.5", "C4:.5 E4:.5 G4:.5 C4:.5 E4:.5 G4:.5", "D4:.5 F4:.5 A4:.5 D4:.5 C4:.5 A3:.5"][i], k * o, b, 0.13, 0.4, 0.25, rs, 1.0)
    e1 = "D5:.5 C5:.5 A4:.5 C5:1 A4:.5 | F4:.5 G4:.5 A4:.5 D5:1.5 | C5:.5 A4:.5 G4:.5 E4:1 G4:.5 | A4:1.5 D4:1.5"
    e2 = "F5:1 D5:.5 C5:.5 D5:.5 A4:.5 | F4:.5 A4:.5 C5:.5 D5:1.5 | E5:.5 D5:.5 C5:.5 G4:1 C5:.5 | D5:2.5 r:.5"
    e3 = "A4:1.5 F4:1 A4:.5 | D5:1.5 A4:1.5 | G4:1 A4:.5 C5:1 G4:.5 | A4:3"
    kav, oka = (T.kaval_duz, T.kaval, T.kaval_kes), (T.oka_duz, T.oka)
    for m, e, w in [(4, e1, 0.44), (8, e2, 0.46), (12, e1, 0.44), (16, e2, 0.48), (28, e1, 0.46), (32, e2, 0.5), (36, e2, 0.5)]:
        cal(M, kav, e, m * o, b, w, 0.1, 0.22, rs, uz=0.94, sal=0.05, sus=0.6, tiz=RE)
    cal(M, oka, e3, 24 * o, b, 0.46, 0.0, 0.3, rs, sus=0.6, tiz=RE)
    for m in (28, 32, 36):                        # son turda okarina bir üstten eşlik eder
        cal(M, oka, "F5:1.5 E5:1.5 | D5:1.5 F5:1.5 | E5:1.5 C5:1.5 | D5:3", m * o, b, 0.22, -0.45, 0.35, rs)
    for m in (20, 24):
        cal(M, T.pes, "D4:1.5 D4:1 C4:.5 | D4:1.5 F4:1.5 | E4:1.5 C4:1.5 | D4:3", m * o, b, 0.3, -0.35, 0.3, rs)
    vur(M, T, "D..t.t", 0, b, 4, rs, 0.8)
    vur(M, T, "D.rt.r", 4 * o, b, 16, rs, 0.95)
    vur(M, T, "Drrtrt", 20 * o, b, 20, rs, 1.0)
    vur(M, T, "k..K.K", 8 * o, b, 32, rs, 0.7)
    vur(M, T, "...c..", 8 * o, b, 12, rs, 0.9)
    vur(M, T, "...c..", 28 * o, b, 12, rs, 1.1)
    for m in (7, 19, 27):                         # öbek geçişlerinde davul yuvarlaması
        for q in range(6):
            M.koy(T.tek(0.10 + 0.03 * q), m * o + (1.5 + q * 0.25) * b, 0.25 - 0.08 * q, 1.0, 0.2)
    return M.bitir(D, 3.0)


def gece(T):
    """ateş başında ninni: arp, iki pes flüt, uzaktan okarina"""
    b = 0.92; o = 3 * b; D = 26 * o; rs = np.random.default_rng(35)
    M = Masa(D + 5, oda(3.4, 2300, sr=11))
    A = ["F3:1 C4:1 A3:1", "D3:1 A3:1 F3:1", "Bb2:1 F3:1 D4:1", "C3:1 G3:1 E4:1"]
    U = ["r:.5 F4:.5 r:.5 A4:.5 r:1", "r:.5 F4:.5 r:.5 D4:.5 r:1", "r:.5 F4:.5 r:.5 Bb4:.5 r:1", "r:.5 E4:.5 r:.5 G4:.5 r:1"]
    P = ["F2", "D2", "Bb1", "C2"]
    for k in range(26):
        i = 0 if k in (11, 23) else k % 4
        tel(M, T.arp, A[i] if k < 25 else "F3:1 C4:1 F4:1", k * o, b, 0.34, -0.2, 0.35, rs, 3.0)
        if 7 <= k < 25:
            tel(M, T.arp, U[i], k * o, b, 0.12, 0.3, 0.5, rs, 2.4)
        M.koy(T.arp(midi(P[i]), 3.4, 0.22, sal=1.0), k * o, 0, 1.0, 0.25)
    for k in range(0, 24, 4):
        dem(M, T, ["F3", "C4"], k * o, 4 * o - 1.2, 0.04)
    n1 = "C5:2 A4:1 | F4:2 A4:1 | Bb4:1 A4:1 F4:1 | G4:3"
    n2 = "C5:2 D5:1 | A4:2 F4:1 | Bb4:1 A4:1 G4:1 | F4:3"
    al = "A4:2 F4:1 | D4:2 F4:1 | D4:1 F4:1 D4:1 | E4:3"
    for m, e in [(4, n1), (8, n2), (16, n1), (20, n2)]:
        cal(M, (T.kaval_duz, T.kaval), e, m * o, b, 0.38, 0.1, 0.42, rs, sal=0.16, atak=0.05, sus=0.25, tiz=RE)
        if m >= 16:
            cal(M, T.pes, al if e == n1 else "A4:2 Bb4:1 | F4:2 D4:1 | D4:1 F4:1 E4:1 | F4:3", m * o, b, 0.24, -0.35, 0.45, rs, sal=0.2, atak=0.06)
    cal(M, (T.oka_duz, T.oka), "r:1 C5:1 A4:1 | F4:2 r:1 | r:1 D5:1 C5:1 | G4:2 r:1", 12 * o, b, 0.24, 0.4, 0.7, rs, sus=0.4, tiz=RE)
    return M.bitir(D, 5.0)


# ---------------- ortam sesleri ----------------
def _dongu(x, son):
    k = int(son * SR)
    y = x[:-k].copy()
    w = np.linspace(0, 1, k)[:, None]
    y[:k] = y[:k] * np.sqrt(w) + x[-k:] * np.sqrt(1 - w)
    return y


def yavas(rs, n, f):
    """yavaş ve düzgün rastgele dalga (±2,2 içinde, sapması 1); süzgecin uçlardaki sıçraması kesilip atılır"""
    k = suz(rs.standard_normal(n + 6 * SR), f, "low", 1)[3 * SR:-3 * SR]
    return np.clip(k / k.std(), -2.2, 2.2)


def dere(T, D=20.0):
    """akan su: kabarcık modeli (van den Doel): her kabarcık yarıçapına göre çınlayıp söner, bir kısmı tizleşerek yükselir"""
    rs = np.random.default_rng(51)
    n = int((D + 2) * SR)
    x = np.zeros((n, 2))
    for _ in range(int(95 * (D + 2))):
        r = 10 ** rs.uniform(np.log10(0.0009), np.log10(0.0075))
        f0 = 3.0 / r
        d = 0.13 / r + 0.0072 * r ** -1.5
        m = int(min(0.25, 6.0 / d) * SR)
        t = np.arange(m) / SR
        yuk = rs.uniform(0.05, 0.35) if rs.random() < 0.35 else 0.0
        q = np.sin(2 * np.pi * f0 * t * (1 + yuk * d * t * 0.5)) * np.exp(-d * t) * (r / 0.005) ** 1.4 * rs.power(0.6)
        q[:20] *= np.linspace(0, 1, min(20, m))[:20]
        i = rs.integers(0, n - m)
        a = rs.uniform(0.15, 0.85) * np.pi / 2
        x[i:i + m] += q[:, None] * [np.cos(a), np.sin(a)]
    x /= np.sqrt((x ** 2).mean())
    t = np.arange(n) / SR
    for lo, hi, g in ((180, 500, 0.35), (500, 1300, 0.42), (1300, 3200, 0.26), (3200, 7000, 0.10)):
        z = suz(rs.standard_normal((n, 2)), [lo, hi], "band")
        z /= np.sqrt((z ** 2).mean())
        x += z * g * np.exp(0.35 * yavas(rs, n, 0.9))[:, None]
    return _dongu(suz(x, 120, "high"), 2.0)


def ates(T, D=20.0):
    """ocak: pes uğultu, ince tıslama, rastgele çıtırtılar ve seyrek patlamalar"""
    rs = np.random.default_rng(52)
    n = int((D + 2) * SR)
    ugul = suz(suz(rs.standard_normal((n, 2)), [90, 480], "band"), 160, "low", 1)
    ugul /= np.sqrt((ugul ** 2).mean())
    k = yavas(rs, n, 5)
    x = ugul * 0.20 * np.exp(0.45 * k)[:, None]
    orta = suz(rs.standard_normal((n, 2)), [450, 2400], "band")
    x += orta / np.sqrt((orta ** 2).mean()) * 0.06 * np.exp(0.6 * np.roll(k, SR // 3))[:, None]
    tis = suz(rs.standard_normal((n, 2)), [2200, 9000], "band")
    tis /= np.sqrt((tis ** 2).mean())
    x += tis * 0.055 * np.exp(0.8 * yavas(rs, n, 1.2))[:, None]
    t0 = 0.0
    while t0 < D + 1.7:
        t0 += rs.exponential(0.085 if rs.random() < 0.6 else 0.35)      # çıtırtılar kümelenir
        f = 10 ** rs.uniform(3.0, 3.75)
        m = int(rs.uniform(0.004, 0.022) * SR)
        t = np.arange(m) / SR
        q = (np.sin(2 * np.pi * f * t) + rs.standard_normal(m) * 0.9) * np.exp(-t * rs.uniform(260, 900))
        g = 0.55 * rs.pareto(1.7) + 0.2
        if g > 2.2:                                                      # patlama: dipten tok bir vuruş da duyulur
            g = min(g, 3.6)
            mm = int(0.06 * SR)
            tt = np.arange(mm) / SR
            q = np.concatenate([q, np.zeros(max(0, mm - m))]) + np.concatenate([np.sin(2 * np.pi * rs.uniform(190, 380) * tt) * np.exp(-tt * 70) * 0.5, np.zeros(max(0, m - mm))])
        i = int(t0 * SR)
        j = min(n, i + len(q))
        if j <= i:
            continue
        a = rs.uniform(0.2, 0.8) * np.pi / 2
        x[i:j] += q[:j - i, None] * g * np.array([np.cos(a), np.sin(a)])
    x = suz(x, 9500, "low")
    r = 7.0 * np.sqrt((x ** 2).mean())                                    # patlamaların tepesi yumuşar, öbürleri duyulur kalır
    return _dongu(np.tanh(x / r) * r, 2.0)


def meleme(rs, f0, sure, tur="koyun"):
    """koyun, keçi: titrek ses teli kaynağı ağız boşluğunun üç rezonansından geçer"""
    n = int(sure * SR)
    t = np.arange(n) / SR
    u = t / sure
    tit = rs.uniform(8.5, 11.0) if tur == "koyun" else rs.uniform(11.0, 14.0)
    f = f0 * (1 + 0.10 * np.sin(np.pi * u) - 0.10 * u + 0.035 * np.sin(2 * np.pi * tit * t) * np.clip(u * 5, 0, 1)) * (1 + 0.012 * yavas(rs, n, 30))
    ph = 2 * np.pi * np.cumsum(f) / SR
    k = np.arange(1, int(6500 / f0))
    x = sum(np.sin(q * ph) / q ** 0.75 for q in k) + suz(rs.standard_normal(n), [800, 5000], "band") * 0.5
    F = ((640, 90, 1.0), (1500, 140, 0.55), (2600, 220, 0.30), (3600, 300, 0.12)) if tur == "koyun" else ((820, 110, 1.0), (1850, 160, 0.6), (2950, 240, 0.32), (4000, 320, 0.12))
    y = np.zeros(n)
    for ff, bw, g in F:
        ff *= rs.uniform(0.94, 1.06)
        y += suz(x, [ff - bw, ff + bw], "band", 1) * g
    m = suz(x, 420, "low") * 0.35                                         # ağız kapalı başlangıç: "m"
    ac = np.clip((t - 0.05) / 0.09, 0, 1)
    y = y * ac + m * (1 - ac)
    e = np.clip(t / 0.03, 0, 1) * np.clip((sure - t) / 0.16, 0, 1) * (1 - 0.45 * (0.5 + 0.5 * np.sin(2 * np.pi * tit * t + 1.0)) * np.clip(u * 5, 0, 1))
    return y * e / np.sqrt((y ** 2).mean())


def suru(T, D=24.0):
    """otlayan sürü: seyrek melemeler (yakın ve uzak) ve boyundaki tahta çıngırak"""
    rs = np.random.default_rng(53)
    M = Masa(D + 2, oda(1.6, 3800, sr=13))
    t = 0.6
    ses = [(rs.uniform(150, 260), "koyun") for _ in range(4)] + [(rs.uniform(250, 340), "keci") for _ in range(2)]
    while t < D:
        f, tur = ses[rs.integers(len(ses))]
        uz = rs.uniform(0, 1)
        x = meleme(rs, f * rs.uniform(0.96, 1.04), rs.uniform(0.55, 1.05), tur)
        if uz > 0.4:
            x = suz(x, 2600 - 1200 * uz, "low", 1)
        M.koy(np.stack([x, x], 1), t, rs.uniform(-0.8, 0.8), 0.11 * (1.15 - uz), 0.10 + 0.45 * uz)
        t += rs.choice([0.7, 1.4, 2.6, 3.8, 5.0])
    t = 0.2
    while t < D:                                                           # tahta çıngırak: hayvan başını oynattıkça iki üç tık
        yer, p, g = rs.uniform(-0.7, 0.7), rs.uniform(0.42, 0.62), rs.uniform(0.03, 0.07)
        for _ in range(rs.integers(1, 5)):
            M.koy(T.cubuk(g * rs.uniform(0.6, 1.1), p * rs.uniform(0.98, 1.02)), t, yer, 1.0, 0.5)
            t += rs.uniform(0.14, 0.4)
        t += rs.uniform(0.8, 2.6)
    return M.bitir(D, 2.0)


PARCA = {"bahar": bahar, "senlik": senlik, "gece": gece}
ORTAM = {"dere": (dere, -30.0), "ates": (ates, -30.0), "suru": (suru, -30.0)}


if __name__ == "__main__":
    arg = [a for a in sys.argv[1:] if not a.startswith("--")]
    T = Takim(arg[0])
    if len(arg) == 1:                             # yalnız akort dökümü
        for ad, c in vars(T).items():
            if isinstance(c, Calgi):
                for n in sorted(c.S):
                    c.al(n)
                print("%-10s %2d nota  %s–%s  sapma (yüzde yarım ses): %s" % (ad, len(c.S), min(c.S), max(c.S), [q for q in c.sap if abs(q[1]) > 15]))
        sys.exit()
    os.makedirs(arg[1], exist_ok=True)
    for ad in arg[2:] or list(PARCA) + list(ORTAM):
        if ad in PARCA:
            kaydet(ad, PARCA[ad](T), arg[1], mp3="--mp3" in sys.argv)
        else:
            kaydet(ad, ORTAM[ad][0](T), arg[1], ORTAM[ad][1] + (8 if "--mp3" in sys.argv else 0), mp3="--mp3" in sys.argv)
