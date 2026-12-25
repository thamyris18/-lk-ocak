"""El arabasının tekeri ayrı parça olur (oyunda döner), gövdesi tekersiz kalır; kaynak: ar_bos, ar_cuval çizimleri.
Odun arabasının yükü köylünün sırtındaki dal demetleriyle (pp_b_wood) aynıdır.
Çalıştır: python3 tools/araba.py <4 katlık resimler> <çıktı> [--ekle]
  çıktı/ar_kasa0, ar_kasa1 (odun / çuval yüklü gövde; çapası tekerin yere bastığı yer), ar_teker (çapası göbeği): <ad>.png + <ad>.a.png
  --ekle: 1 katlık hâllerini assets/sayfa/atlas4'e yazar
"""
import os
import sys

import cv2
import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import akinci
import buyut

R0 = 101.5                     # tekerin yarıçapı (4 kat piksel; 16 piksel = 1 birim)
# ad: (göbek x, y, dikey yarıçap, kasanın alt kenarı)
KASA = {"ar_odun": (179.5, 261.0, 93.0, 223), "ar_cuval": (163.5, 276.5, 89.5, 243), "ar_bos": (172.0, 242.0, 92.0, 203)}


def teker():
    a = akinci.oku("ar_odun")
    cx, cy, ry, _ = KASA["ar_odun"]
    n = 216
    m = n / 2
    # basık görünen teker tam daireye açılır
    M = np.array([[1, 0, m - cx], [0, R0 / ry, m - cy * R0 / ry]], np.float32)
    c = cv2.warpAffine(a[..., :3], M, (n, n), flags=cv2.INTER_CUBIC, borderMode=cv2.BORDER_REPLICATE)
    y, x = np.mgrid[0:n, 0:n].astype(np.float32) - m + 0.5
    r = np.hypot(x, y)
    al = np.clip(R0 - 1 - r, 0, 1) * np.clip(r - 75.0, 0, 1)                        # çember
    # parmaklıklar: temiz görünen bir parmaklık altı kez döndürülür
    b = akinci.oku("ar_cuval")
    p0, p1 = np.array([184.0, 272.0]), np.array([240.0, 255.5])
    u = (p1 - p0) / np.linalg.norm(p1 - p0)
    v = np.array([-u[1], u[0]])
    renk, ort = c.copy(), al.copy()
    boy = np.linalg.norm(p1 - p0)
    for q in range(6):
        t = np.radians(q * 60 + 15)
        e = np.cos(t) * x + np.sin(t) * y                                           # eksen boyunca
        d = -np.sin(t) * x + np.cos(t) * y
        s = np.clip((e - 18) / (80 - 18), 0, 1) * boy
        mx = (p0[0] + u[0] * s + v[0] * d).astype(np.float32)
        my = (p0[1] + u[1] * s + v[1] * d).astype(np.float32)
        w = cv2.remap(b[..., :3], mx, my, cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)
        k = np.clip(8.2 - np.abs(d), 0, 1) * (e > 10) * np.clip(82 - e, 0, 1)
        k = k * (1 - np.clip(r - 76, 0, 1))
        renk = renk * (1 - k[..., None]) + w * k[..., None]
        ort = np.maximum(ort, k)
    g = np.clip(24 - r, 0, 1)                                                       # göbek
    renk = renk * (1 - g[..., None]) + c * g[..., None]
    ort = np.maximum(ort, g)
    akinci.koy("ar_teker", np.dstack([renk, ort]).astype(np.float32), [m, m])


def kasa(ad, yeni):
    a = akinci.oku(ad)
    cx, cy, ry, alt = KASA[ad]
    h, w = a.shape[:2]
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    ic = np.hypot((x - cx) / (R0 + 5), (y - cy) / (ry + 5)) < 1
    c = a.copy()
    dol = (ic & (y < alt)).astype(np.uint8)
    rgb = cv2.inpaint((np.clip(a[..., :3], 0, 1) * 255).astype(np.uint8), cv2.dilate(dol | (ic & (y >= alt)).astype(np.uint8), np.ones((3, 3), np.uint8)), 5, cv2.INPAINT_TELEA) / 255.0
    # tekerin ardı gölgede: iki yandan dolan tahta, damar boyunca yumuşatılıp koyulaştırılır
    dam = cv2.GaussianBlur(rgb.astype(np.float32), (0, 0), sigmaX=14, sigmaY=0.6)
    m = cv2.GaussianBlur(dol.astype(np.float32), (0, 0), 3)[..., None]
    c[..., :3] = c[..., :3] * (1 - m) + dam * 0.62 * m
    c[..., 3] = np.where(ic & (y >= alt), 0, np.where(dol > 0, 1, c[..., 3]))
    # tekerin yanlarından sarkan dingil artığı kalmasın
    c[int(alt) + 1:, :, 3] *= (x[int(alt) + 1:] > cx + R0 + 5)
    if yeni == "ar_kasa0":
        c = yukle(c)
        cy += UST
    akinci.koy(yeni, c.astype(np.float32), [cx, cy + R0])


UST = 90                       # yük korkuluğun üstüne taşar: tuval yukarı büyür


def yukle(c):
    h, w = c.shape[:2]
    c = np.pad(c, ((UST, 0), (0, 0), (0, 0)))
    b = akinci.oku("pp_b_wood")
    yuk = np.zeros_like(c)
    for x, y, k, aci in ((96, 118, 0.94, 2.0), (232, 116, 0.94, -3.0), (166, 62, 0.98, 1.5)):   # iki demet altta, biri üstte
        M = cv2.getRotationMatrix2D((b.shape[1] / 2, b.shape[0] / 2), aci, k)
        M[:, 2] += (x - b.shape[1] / 2, y - b.shape[0] / 2)
        p = b.copy()
        p[..., :3] *= p[..., 3:]
        p = np.clip(cv2.warpAffine(p, M, (w, h + UST), flags=cv2.INTER_CUBIC), 0, 1)
        yuk[..., :3] = p[..., :3] + yuk[..., :3] * (1 - p[..., 3:])                  # ön çarpımlı üst üste
        yuk[..., 3] = p[..., 3] + yuk[..., 3] * (1 - p[..., 3])
    on = c.copy()
    on[: UST + 74, :, 3] = 0                                                       # ön tahtalar yükün önünde, arka korkuluk ardında
    r = c[..., :3] * c[..., 3:] * (1 - yuk[..., 3:]) + yuk[..., :3]
    a = c[..., 3] * (1 - yuk[..., 3]) + yuk[..., 3]
    r = on[..., :3] * on[..., 3:] + r * (1 - on[..., 3:])
    a = on[..., 3] + a * (1 - on[..., 3])
    return np.dstack([r / np.maximum(a, 1e-3)[..., None], a]).astype(np.float32)


def main():
    akinci.KOK, cik = sys.argv[1], sys.argv[2]
    os.makedirs(cik, exist_ok=True)
    akinci.R.clear()
    teker()
    kasa("ar_bos", "ar_kasa0")
    kasa("ar_cuval", "ar_kasa1")
    for n, (c, e) in akinci.R.items():
        c = np.clip(c, 0, 1)
        Image.fromarray((buyut.doldur(c) * 255 + 0.5).astype(np.uint8), "RGB").save(os.path.join(cik, n + ".png"))
        Image.fromarray((c[..., 3] * 255 + 0.5).astype(np.uint8), "L").save(os.path.join(cik, n + ".a.png"))
        print(n, c.shape, [round(q, 2) for q in e])
    if "--ekle" in sys.argv:
        akinci.ekle()


if __name__ == "__main__":
    main()
