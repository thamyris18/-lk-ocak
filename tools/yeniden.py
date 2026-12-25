"""Blender'da yeniden çizilen resimleri (CZ=8: birim başına 8 piksel) kaynak sayfadaki yerine koyar ve 4 katlık dosyasını yazar.
Aynı model yeniden çizildiği için resmin kutusu ve tutunma noktası değişmez; yalnız yüzeyi ve netliği değişir.
Çalıştır: python3 tools/yeniden.py <blender klasörü> <4kat klasörü> [--yaz] [--yeni] [ad başı …]     (--yaz yoksa yalnız denetler)
          --yeni: rengi bilerek değişen çizim (ör. çatının karı): renk farkına bakılmaz, parlaklık eskisine uydurulmaz
Çizim:    CZ=8 python3 tools/blender/yapilar.py <klasör> <iş> 48      (yanına en/boy/ayak payı .txt olarak yazılır)
Örtüşmesi 0,9'un altında kalan (başka araçla sonradan işlenmiş ya da modeli değişmiş) resim yerine konmaz, listelenir."""
import json
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import buyut

ESIK = 0.90
# çizildikten sonra elle işlenmiş resimler (dipteki kar tabağı eritilmiş, kütüğün üstü koyultulmuş, karlı yolun taşları ağartılmış): eski işlem yeni yüzeye taşınır
ISLENMIS = ("korkuluk0_snow", "korkuluk1_snow", "kardan0", "kardan1", "kardan2", "b_kutuk", "yol0_snow", "yol1_snow", "yol2_snow", "yol3_snow")


def tasi(es, ye, kat):
    """eski resmin yumuşak renk ve saydamlık farkı → (renk çarpanı, saydamlık çarpanı), kat kez büyük"""
    g = ye[..., 3] * es[..., 3] + 1e-3
    b = lambda q: ndimage.gaussian_filter(q * g, 1.6) / ndimage.gaussian_filter(g, 1.6)
    r = np.dstack([np.clip(b(es[..., c]) / np.maximum(b(ye[..., c]), 0.02), 0.35, 1.8) for c in range(3)])
    m = np.clip(ndimage.gaussian_filter(es[..., 3], 0.7) / np.maximum(ndimage.gaussian_filter(ye[..., 3], 0.7), 0.05), 0, 1)
    h, w = m.shape
    f = lambda q: np.asarray(Image.fromarray(q.astype(np.float32)).resize((w * kat, h * kat), Image.BICUBIC))
    return (r, m) if kat == 1 else (np.dstack([f(r[..., c]) for c in range(3)]), np.clip(f(m), 0, 1))


def carp(a):
    return np.dstack([a[..., :3] * a[..., 3:], a[..., 3:]])


def al(im, kutu, boy):
    """kutu (kaynak pikseli, taşabilir) → boy; saydam yerin rengi en yakın dolu yerden"""
    x0, y0, x1, y1 = kutu
    p = int(max(0, -x0, -y0, x1 - im.shape[1], y1 - im.shape[0]) + 4)
    c = np.pad(carp(im), ((p, p), (p, p), (0, 0)))
    k = (x0 + p, y0 + p, x1 + p, y1 + p)
    r = np.dstack([np.asarray(Image.fromarray(c[..., q]).resize(boy, Image.LANCZOS, box=k)) for q in range(4)])
    a = np.clip(r[..., 3:], 0, 1)
    rgb = np.clip(r[..., :3] / np.maximum(a, 1e-3), 0, 1)
    o = np.dstack([rgb, a])
    return np.dstack([buyut.doldur(o), a])


def main():
    kaynak, kat4 = sys.argv[1:3]
    yaz = "--yaz" in sys.argv
    yeni = "--yeni" in sys.argv
    bas = tuple(a for a in sys.argv[3:] if not a.startswith("--"))
    R = buyut.resimler()
    S = {}
    tamam, kalan, yok = [], [], []
    for f in sorted(os.listdir(kaynak)):
        n = f[:-4]
        if not f.endswith(".png") or not os.path.exists(os.path.join(kaynak, n + ".txt")) or (bas and not n.startswith(bas)):
            continue
        if n not in R:
            yok.append(n)
            continue
        sf, v = R[n]
        if sf not in S:
            S[sf] = np.asarray(Image.open(os.path.join(buyut.KOK, sf + ".png")).convert("RGBA")).copy()
        x, y, w, h = [int(q) for q in v[:4]]
        ax, ay, k = v[4:7]
        bw, bh, up, K = [float(q) for q in open(os.path.join(kaynak, n + ".txt")).read().split()]
        im = np.asarray(Image.open(os.path.join(kaynak, f)).convert("RGBA")).astype(np.float32) / 255
        ox, oy = bw * K / 2, im.shape[0] - up * K                  # ayak noktası, yeni resimde
        kutu = (ox - ax / k * K, oy - ay / k * K, ox + (w - ax) / k * K, oy + (h - ay) / k * K)
        es = S[sf][y:y + h, x:x + w].astype(np.float32) / 255
        ye = al(im, kutu, (w, h))
        yol = n.startswith("yol")
        if yol:                                                    # yolun kenarı gorsel_pro.py'de dağıtılmıştı: eski kenar kalır
            ye[..., 3] = es[..., 3]
        ham = ye.copy()
        if n in ISLENMIS:
            r, q = tasi(es, ham, 1)
            ye = np.dstack([np.clip(ye[..., :3] * r, 0, 1), ye[..., 3] * q])
        a, b = es[..., 3] > 0.5, ye[..., 3] > 0.5
        ort = (a & b).sum() / max(1, (a | b).sum())
        m = a & b
        g0, g1 = [float((q[..., :3][m] @ np.array([0.299, 0.587, 0.114])).mean()) if m.any() else 1.0 for q in (es, ye)]
        kaz = float(np.clip(g0 / max(g1, 1e-3), 0.80, 1.28))        # oyundaki parlaklık dengesi bozulmasın
        renk = np.abs((ye[..., :3] * kaz)[m].mean(0) - es[..., :3][m].mean(0)).max() * 255 if m.any() else 99
        s = f"{n} örtüşme {ort:.3f} parlaklık x{kaz:.2f} renk {renk:.1f}"
        if yeni:
            kaz = 1.0
        if ort < ESIK or (renk > 14 and not yeni):
            kalan.append(s)
            continue
        tamam.append(s)
        if not yaz:
            continue
        ye[..., :3] = np.clip(ye[..., :3] * kaz, 0, 1)
        S[sf][y:y + h, x:x + w] = (np.dstack([ye[..., :3], np.where(ye[..., 3] < 0.012, 0, ye[..., 3])]) * 255 + 0.5).astype(np.uint8)
        d = al(im, kutu, (w * 4, h * 4))
        if n in ISLENMIS:
            r, q = tasi(es, ham, 4)
            d = np.dstack([d[..., :3] * r, d[..., 3] * q])
        d[..., :3] = np.clip(d[..., :3] * kaz, 0, 1)
        if yol:
            d[..., 3] = np.clip(np.asarray(Image.fromarray(es[..., 3]).resize((w * 4, h * 4), Image.BICUBIC)), 0, 1)
        q = (d * 255 + 0.5).astype(np.uint8)
        Image.fromarray(q[..., :3], "RGB").save(os.path.join(kat4, n + ".png"))
        Image.fromarray(q[..., 3], "L").save(os.path.join(kat4, n + ".a.png"))
    if yaz:
        for sf, a in S.items():
            a[a[..., 3] == 0] = 0
            Image.fromarray(a, "RGBA").save(os.path.join(buyut.KOK, sf + ".png"), optimize=True)
    print("\n".join(tamam))
    print("--- yerine konmayan:", *(kalan or ["yok"]), sep="\n")
    print("--- sayfada olmayan:", " ".join(yok) or "yok")
    print(len(tamam), "tamam,", len(kalan), "kalan;", "yazıldı" if yaz else "yalnız denetlendi (--yaz ile yazar)")


if __name__ == "__main__":
    main()
