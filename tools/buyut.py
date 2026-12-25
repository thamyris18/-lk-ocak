"""Oyun resimlerini açık kaynaklı Real-ESRGAN modeliyle (BSD-3, realesrgan-x4plus) 4 katına çıkarır.
Çıktı depoya girmez: <çıktı>/<ad>.png (4 kat RGB, saydam yerleri dolu) + <çıktı>/<ad>.a.png (4 kat saydamlık; kenar da modelle büyür). tools/ayrinti_paketle.py bunları küçültüp sayfalara dizer.

Kurulum:  pip install openvino      (AMX'li işlemcide bf16 ile çok hızlı: 709 resim ~12 dakika; ncnn aynı işi 1,5 saatte yapıyordu)
          pip download --no-deps --python-version 312 --platform manylinux1_x86_64 --only-binary=:all: realesrgan-ncnn-py==2.0.0
          (tekerlek dosyasının içindeki models/realesrgan-x4plus.param ve .bin → <model> klasörü; ağırlıklar oradan okunur)
Çalıştır: python3 tools/buyut.py <model> <çıktı> <liste.txt>      (yarıda kalırsa yeniden başlatılır: bitmişleri atlar)
          python3 tools/buyut.py --manzara <model>   (manzara*.py yeniden koşulursa: açılış ve kart arka planlarını 1,5 katına çıkarır)
          python3 tools/buyut.py --ortu <çıktı>      (sonra: boyalı kumaş, yen ve ak saç katmanları alttaki parçanın 4 katından türetilir)
"""
import json
import os
import re
import sys
import time

import numpy as np
from PIL import Image
from scipy import ndimage

KOK = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "sayfa")
SAYFA = ["atlas", "atlas2", "atlas3", "atlas4"]
Image.MAX_IMAGE_PIXELS = None


def resimler():
    """ad → (sayfa, kayıt); aynı ad iki sayfadaysa sonraki kazanır (oyundaki sırayla aynı)"""
    out = {}
    for f in SAYFA:
        d = json.load(open(os.path.join(KOK, f + ".json"), encoding="utf-8"))
        for n, v in d.items():
            if isinstance(v, list):
                out[n] = (f, v)
    return out


def doldur(a):
    """saydam yerlere en yakın dolu renk yayılır: kenarda koyu ya da açık çizgi olmaz"""
    al = a[..., 3]
    esik = 0.35 if (al > 0.35).any() else al.max() * 0.5
    ix = ndimage.distance_transform_edt(al < esik, return_distances=False, return_indices=True)
    return a[..., :3][ix[0], ix[1]]


class Model:
    """ncnn dosyasındaki ağı (RRDBNet) okuyup OpenVINO'da kurar"""

    def __init__(self, yol, hassas="bf16", is_parcacigi=0):
        import openvino as ov
        import openvino.opset13 as op
        ad = os.path.join(yol, "realesrgan-x4plus")
        with open(ad + ".bin", "rb") as d:
            agirlik = d.read()
        i = 0
        T = {}
        gir = y = None
        for s in open(ad + ".param").read().split("\n")[2:]:
            p = s.split()
            if not p:
                continue
            tur, ng, nc = p[0], int(p[2]), int(p[3])
            x = [T[g] for g in p[4:4 + ng]] if tur != "Input" else []
            cik = p[4 + ng:4 + ng + nc]
            A = dict(q.split("=", 1) for q in p[4 + ng + nc:])
            if tur == "Input":
                gir = y = op.parameter([1, 3, -1, -1], np.float32)
            elif tur == "Split":
                for c in cik:
                    T[c] = x[0]
                continue
            elif tur == "Convolution":
                n, w = int(A["0"]), int(A["6"])
                assert agirlik[i:i + 4] == bytes.fromhex("476b3001"), p[1]      # yarım duyarlıklı ağırlık
                i += 4
                W = np.frombuffer(agirlik, np.float16, w, i).astype(np.float32).reshape(n, w // (n * 9), 3, 3)
                i = (i + w * 2 + 3) // 4 * 4
                B = np.frombuffer(agirlik, np.float32, n, i).reshape(1, n, 1, 1).copy()
                i += n * 4
                y = op.add(op.convolution(x[0], op.constant(W), [1, 1], [1, 1], [1, 1], [1, 1]), op.constant(B))
                if A.get("9") == "2":
                    y = op.prelu(y, op.constant(np.array([float(A["-23310"].split(",")[1])], np.float32)))
            elif tur == "Concat":
                y = op.concat(x, 1)
            elif tur == "Eltwise":
                k = [float(q) for q in A["-23301"].split(",")[1:]]
                y = op.add(op.multiply(x[0], op.constant(np.float32(k[0]))), op.multiply(x[1], op.constant(np.float32(k[1]))))
            elif tur == "BinaryOp":
                y = op.add(x[0], x[1])
            elif tur == "Interp":
                y = op.interpolate(x[0], op.constant(np.array([2.0, 2.0], np.float32)), "nearest", "scales", axes=op.constant(np.array([2, 3], np.int64)),
                                   coordinate_transformation_mode="asymmetric", nearest_mode="floor")
            else:
                raise ValueError(tur)
            T[cik[0]] = y
        assert i == len(agirlik)
        self.m = ov.Core().compile_model(ov.Model([op.result(y)], [gir], "esr"), "CPU", {
            "INFERENCE_PRECISION_HINT": hassas, "INFERENCE_NUM_THREADS": is_parcacigi or os.cpu_count(), "NUM_STREAMS": 1, "ENABLE_CPU_PINNING": "NO"})

    def __call__(self, rgb, pay=8):
        g = np.pad(rgb, ((pay, pay), (pay, pay), (0, 0)), "edge").astype(np.float32).transpose(2, 0, 1)[None].copy()
        y = self.m([g])[0][0].transpose(1, 2, 0)
        return np.clip(y[pay * 4:-pay * 4, pay * 4:-pay * 4], 0, 1).copy()


def parcali(m, rgb, boy=300, bin_=16):
    """büyük resim karo karo işlenir (tek parçada çok bellek ister); komşu karolar bindirme payında birbirine karışır"""
    h, w = rgb.shape[:2]
    if max(h, w) <= boy + bin_ * 2:
        return m(rgb)

    def dilim(n):
        k = int(np.ceil(n / boy))
        u = [round(n * i / k) for i in range(k + 1)]
        return [(u[i], u[i + 1]) for i in range(k)]

    def agir(a, b, n, g0, g1):
        x = np.arange(g0 * 4, g1 * 4) / 4 + 0.125
        sol = np.ones(len(x)) if a == 0 else (x - (a - bin_ / 2)) / bin_
        sag = np.ones(len(x)) if b == n else ((b + bin_ / 2) - x) / bin_
        return np.clip(np.minimum(sol, sag), 0, 1)
    top = np.zeros((h * 4, w * 4, 3), np.float32)
    ag = np.zeros((h * 4, w * 4, 1), np.float32)
    for y0, y1 in dilim(h):
        for x0, x1 in dilim(w):
            a, b, c, d = max(0, y0 - bin_), min(h, y1 + bin_), max(0, x0 - bin_), min(w, x1 + bin_)
            z = m(rgb[a:b, c:d])
            g = (agir(y0, y1, h, a, b)[:, None] * agir(x0, x1, w, c, d)[None, :])[..., None].astype(np.float32)
            top[a * 4:b * 4, c * 4:d * 4] += z * g
            ag[a * 4:b * 4, c * 4:d * 4] += g
    return top / np.maximum(ag, 1e-6)


def fark(rgb, y, al):
    """4 kat sonuç yeniden küçültülünce aslından ortalama sapma (0–255)"""
    k = np.asarray(Image.fromarray((y * 255).astype(np.uint8)).resize((rgb.shape[1], rgb.shape[0]), Image.BOX)).astype(float)
    m = al > 0.7
    return float(np.abs(k - rgb * 255)[m].mean()) if m.any() else 0.0


ORTU = {"kum": "body", "yen": "uarm", "ak": "head"}       # köylünün üstüne çizilen katman (boyalı kumaş, yen, ak saç) → altındaki parça


def kilavuzlu(p, g, g4, r=2, e=4e-4):
    """p: küçük katman; g, g4: altındaki parçanın küçük ve 4 kat resmi. Katmanın alttaki renge yerel bağı 4 kata taşınır:
    kenar ve desen alttaki resimle birebir çakışır (ayrı büyütülünce kayıyor, siyah çizgi oluyordu)."""
    def ort(q):
        return ndimage.uniform_filter(q, (2 * r + 1,) * 2 + (1,) * (q.ndim - 2), mode="nearest")

    def kat(q):
        q = q.reshape(q.shape[0], q.shape[1], -1)
        return np.dstack([np.asarray(Image.fromarray(q[..., c].astype(np.float32)).resize((q.shape[1] * 4, q.shape[0] * 4), Image.BILINEAR)) for c in range(q.shape[2])])
    g, p, g4 = (q.astype(np.float64) for q in (g, p, g4))
    mg, mp = ort(g), ort(p)
    b = ort(g * p[..., None]) - mg * mp[..., None]
    S = ort(g[..., :, None] * g[..., None, :]) - mg[..., :, None] * mg[..., None, :] + e * np.eye(3)
    a = np.linalg.solve(S, b[..., None])[..., 0]
    s = (kat(ort(a)) * g4).sum(-1) + kat(ort(mp - (a * mg).sum(-1)))[..., 0]
    return np.clip(s, kat(ndimage.minimum_filter(p, 3))[..., 0], kat(ndimage.maximum_filter(p, 3))[..., 0]).astype(np.float32)


def ortu(kat4):
    """katmanların 4 katını alttaki parçanın 4 katından türetir (model çıktısının üstüne yazar)"""
    R = resimler()
    S = {f: Image.open(os.path.join(KOK, f + ".png")).convert("RGBA") for f in SAYFA}

    def al(n):
        f, v = R[n]
        x, y, w, h = [int(q) for q in v[:4]]
        return np.asarray(S[f].crop((x, y, x + w, y + h))).astype(np.float32) / 255
    k = 0
    for n in sorted(R):
        q = re.match(r"(p[mfc]\d\d_)(kum|yen|ak)([fb]?)$", n)
        if not q:
            continue
        alt = q[1] + ORTU[q[2]] + q[3]
        a, b = al(n), al(alt)
        assert a.shape == b.shape, (n, a.shape, b.shape)
        g4 = np.asarray(Image.open(os.path.join(kat4, alt + ".png")).convert("RGB")).astype(np.float32) / 255
        m4 = np.asarray(Image.open(os.path.join(kat4, alt + ".a.png")).convert("L")).astype(np.float32) / 255
        g = doldur(b)
        renk = doldur(a)
        L = np.dstack([kilavuzlu(renk[..., c], g, g4) for c in range(3)])
        m = np.minimum(kilavuzlu(a[..., 3], g, g4), m4)
        for im, son in ((Image.fromarray((np.clip(L, 0, 1) * 255 + 0.5).astype(np.uint8), "RGB"), ".png"), (Image.fromarray((np.clip(m, 0, 1) * 255 + 0.5).astype(np.uint8), "L"), ".a.png")):
            im.save(os.path.join(kat4, n + son), compress_level=1)
        k += 1
    print(k, "katman alttaki parçadan türetildi")


def manzara(model, kat=1.5):
    """açılış ve kart arka planları (tools/manzara*.py çıktısı) kat kez büyür; ince otlarda model sert çizgi çizdiği için altta yarı yarıya karışır"""
    m = Model(model)
    d = os.path.join(KOK, "..", "..", "godot", "assets", "manzara")
    for f, en in (("acilis", 1800), ("gun", 1200), ("aksam", 1200), ("gece", 1200), ("kis", 1200)):
        a = Image.open(os.path.join(d, f + ".png")).convert("RGB")
        if a.width != en:
            print(f, "zaten büyük", a.size)
            continue
        t = time.time()
        b = (round(a.width * kat), round(a.height * kat))
        s = np.asarray(Image.fromarray((parcali(m, np.asarray(a).astype(np.float32) / 255) * 255 + 0.5).astype(np.uint8)).resize(b, Image.LANCZOS)).astype(np.float32)
        y = np.asarray(a.resize(b, Image.LANCZOS)).astype(np.float32)
        w = 1 - 0.55 * np.clip((np.arange(b[1]) / b[1] - 0.60) / 0.08, 0, 1)[:, None, None]
        Image.fromarray(np.clip(s * w + y * (1 - w) + 0.5, 0, 255).astype(np.uint8)).save(os.path.join(d, f + ".png"), optimize=True)
        print(f, a.size, "→", b, "%.0f sn" % (time.time() - t), flush=True)


def main():
    if sys.argv[1] == "--ortu":
        return ortu(sys.argv[2])
    if sys.argv[1] == "--manzara":
        return manzara(sys.argv[2])
    model, cikti, liste = sys.argv[1:4]
    os.makedirs(cikti, exist_ok=True)
    R = resimler()
    S = {f: Image.open(os.path.join(KOK, f + ".png")).convert("RGBA") for f in SAYFA}
    m = Model(model)

    def yaz(im, hedef):
        im.save(hedef + ".tmp", "PNG", compress_level=1)
        os.replace(hedef + ".tmp", hedef)                     # yarım dosya kalmaz
    for n in open(liste).read().split():
        renk, alfa = (os.path.join(cikti, n + u) for u in (".png", ".a.png"))
        if n not in R or (os.path.exists(renk) and os.path.exists(alfa)):
            continue
        t = time.time()
        f, v = R[n]
        x, y, w, h = [int(q) for q in v[:4]]
        a = np.asarray(S[f].crop((x, y, x + w, y + h))).astype(np.float32) / 255
        e = 0.0
        if not os.path.exists(renk):
            rgb = doldur(a)
            s = parcali(m, rgb)
            e = fark(rgb, s, a[..., 3])
            yaz(Image.fromarray((s * 255 + 0.5).astype(np.uint8), "RGB"), renk)
        g = np.repeat(np.pad(a[..., 3], 6)[..., None], 3, 2)
        u = parcali(m, g).mean(2)[24:-24, 24:-24]
        yaz(Image.fromarray((u * 255 + 0.5).astype(np.uint8), "L"), alfa)
        print(n, w, h, "fark %.1f" % e, "BOZUK" if e > 14 else "", "%.1f sn" % (time.time() - t), flush=True)


if __name__ == "__main__":
    main()
