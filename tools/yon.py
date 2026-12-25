"""Köylü parçalarının önden ve arkadan görünüşü.
Elimizde yalnız yandan çizilmiş parçalar var. Her parça satır satır şişirilip (yan resim iki yanağa da aynalanarak)
üç boyutlu yüzeye giydirilir, sonra düşey eksende döndürülüp yeniden resmedilir: yüz, saç, giysi aynı kalır.
gorunus(im, tur, aci, ax) -> (resim, yeni eksen x'i, nokta çevirici)
  aci: + izleyiciye doğru (önden), - izleyiciden öteye (arkadan), derece. ax: dönme noktasının x'i.
"""
import json, os, re
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter1d, map_coordinates, gaussian_filter

SS = 4                      # resmederken büyütme
# tür -> (yarı en / yarı derinlik, enin köşeliliği: küçük = önü düz)
BICIM = {"head": (0.74, 0.8), "body": (0.90, 0.72), "thigh": (0.92, 0.7), "shin": (0.95, 0.8)}

SARMA = {"head": 1.0, "yuz": 0.85, "body": 1.0, "thigh": 1.0, "shin": 0.9}


def _satirlar(a):
    """her satırın sol ve sağ kenarı (yumuşatılmış alfa ile), boş satırda nan"""
    h, w = a.shape
    xl = np.full(h, np.nan)
    xr = np.full(h, np.nan)
    for y in range(h):
        q = np.where(a[y] > 0.45)[0]
        if len(q):
            xl[y], xr[y] = q[0], q[-1]
    return xl, xr


def _ten(A, xl, xr):
    """yüzün ten rengi: ön üçte birde, orta boydaki parlak pikseller"""
    h = A.shape[0]
    L = []
    for y in range(int(h * 0.45), int(h * 0.75)):
        x0, x1 = xl[y] + 0.62 * (xr[y] - xl[y]), xr[y] - 2
        L.append(A[y, int(x0):int(x1) + 1])
    L = np.concatenate(L)
    L = L[L[:, 3] > 0.9][:, :3]
    if len(L) < 8:
        return None
    lum = L.mean(1)
    return np.median(L[lum >= np.percentile(lum, 50)], axis=0)


def gorunus(im, tur, aci, ax):
    en, kose = BICIM[tur]
    A = np.asarray(im.convert("RGBA")).astype(np.float32) / 255.0
    h, w = A.shape[:2]
    P = A.copy()
    P[..., :3] *= P[..., 3:4]
    xl, xr = _satirlar(A[..., 3])
    var = ~np.isnan(xl)
    ys = np.where(var)[0]
    y0, y1 = ys[0], ys[-1]
    idx = np.arange(h)
    xl = np.interp(idx, ys, xl[ys])
    xr = np.interp(idx, ys, xr[ys])
    # en: satırın derinliğinden, komşu satırlarla yumuşatılmış (burun ve ayak ucu eni değiştirmesin)
    der = (xr - xl) * 0.5
    if tur == "shin":       # ayak: en bacağın eninden, uzunluğundan değil
        govde = np.median(der[y0:y0 + max(3, (y1 - y0) // 2)])
        der_en = np.minimum(der, govde * 1.12)
    elif tur == "head":
        der_en = gaussian_filter1d(np.minimum(der, np.percentile(der[y0:y1 + 1], 80)), 2.2, mode="nearest")
    else:
        der_en = gaussian_filter1d(der, 2.5, mode="nearest")
    W = der_en * en
    if tur == "head":       # tepe yuvarlak (saç düz kesilmiş gibi durmasın)
        q = np.clip((idx - y0 + 1) / (0.24 * (y1 - y0)), 0, 1)
        W = W * np.sqrt(1 - (1 - q) ** 2)
    elif tur == "body":     # omuz eğimi
        q = np.clip((idx - y0 + 1) / (0.20 * (y1 - y0)), 0, 1)
        W = W * (0.62 + 0.38 * np.sqrt(1 - (1 - q) ** 2))
    # dönme ekseni: gövdenin ortası (parçanın derinlik ortası)
    if tur == "shin":
        ox = float(np.median((xl + xr)[y0:y0 + max(3, (y1 - y0) // 2)]) * 0.5)
    else:
        ox = float(np.average((xl + xr)[y0:y1 + 1] * 0.5, weights=der[y0:y1 + 1] + 0.01))
    t = np.radians(aci)
    ct, st = np.cos(t), np.sin(t)
    n_t = 360
    tau = np.linspace(0.0, np.pi, n_t)
    yy = np.arange(y0 * SS, (y1 + 1) * SS) / SS + 0.5 / SS - 0.5
    pad = int(w * 0.9) + 8
    Hs, Ws = h * SS, (w + 2 * pad) * SS
    RES = np.zeros((Hs, Ws, 4), np.float32)
    Z = np.full((Hs, Ws), -1e9, np.float32)
    xL, xR, WW = np.interp(yy, idx, xl), np.interp(yy, idx, xr), np.interp(yy, idx, W)
    c, a = (xL + xR) / 2, (xR - xL) / 2
    X = c[:, None] - a[:, None] * np.cos(tau)[None]
    zz = np.sin(tau)[None] ** kose * WW[:, None]
    Yg = np.repeat(yy[:, None], n_t, 1)
    # kenar pikseli yarı saydam ve koyu: rengi biraz içeriden al
    ic = np.minimum(1.6, a * 0.35)[:, None]
    # sarma: deseni izdüşümle değil yüzey boyunca (yay uzunluğu) dağıt; ortada uzayan çizgi olmasın
    dX = np.diff(X, axis=1, prepend=X[:, :1])
    dZ = np.diff(zz, axis=1, prepend=zz[:, :1])
    yay = np.cumsum(np.hypot(dX, dZ), axis=1)
    yay /= np.maximum(yay[:, -1:], 1e-6)
    m = SARMA[tur]
    if tur == "head" and aci > 0:   # yüz: göz ve yanak yerinde kalsın, yalnız ön kenar sarılsın
        m = SARMA["yuz"]
    if tur == "head" and aci > 0:
        v = 1.0 - yay           # yüzün ortasından uzaklık: göz ve ağız ortaya toplanır (yoksa ağız kulağa varır)
        yay = 1.0 - np.where(v < 0.6, v * (1.7 - 1.167 * v), v)
    Xs = X * (1 - m) + (xL[:, None] + 2 * a[:, None] * yay) * m
    if tur == "body" and aci < 0:       # sırt: göğüs deseni aynalanır (kol deliği yana kayar), yaka kapanır
        Xs = xL[:, None] + xR[:, None] - Xs
        esik = y0 + 0.34 * (y1 - y0)
        Yd = np.where(Yg < esik, 2 * esik - Yg, Yg)
        Xs = np.interp(Yd[:, 0], idx, xl)[:, None] + (Xs - xL[:, None]) / np.maximum(2 * a[:, None], 1e-3) * (np.interp(Yd[:, 0], idx, xr) - np.interp(Yd[:, 0], idx, xl))[:, None]
        Yo = Yd
    else:
        Yo = Yg
    if Yo is Yg:
        Xs = np.clip(Xs, (xL[:, None] + ic), (xR[:, None] - ic))
    else:
        Xs = np.clip(Xs, np.interp(Yo[:, 0], idx, xl)[:, None] + 1.5, np.interp(Yo[:, 0], idx, xr)[:, None] - 1.5)
    kan = [map_coordinates(P[..., q], [Yo, Xs], order=1, mode="nearest") for q in range(4)]
    kan = np.stack(kan, -1)
    kan[..., :3] /= np.maximum(kan[..., 3:4], 1e-3)
    if tur == "head" and aci > 0:       # iki kaşın arası ve burun kemiği: koyu piksel yerine ten
        ten = _ten(A, xl, xr)
        if ten is not None:
            orta = np.clip((yay - 0.90) / 0.05, 0, 1)
            lum = kan[..., :3].mean(-1)
            koyu = np.clip((ten.mean() * 0.80 - lum) / (ten.mean() * 0.15), 0, 1)
            boy = (yy - y0) / (y1 - y0)
            bant = np.clip((boy - 0.36) / 0.05, 0, 1) * np.clip((0.68 - boy) / 0.04, 0, 1)
            k = (orta * koyu * bant[:, None])[..., None]
            kan[..., :3] = kan[..., :3] * (1 - k) + ten * 0.95 * k
    ry = np.clip(((Yg + 0.5) * SS).astype(int), 0, Hs - 1)
    for s in (-1, 1):       # uzak ve yakın yanak
        z = s * zz
        # yan görünüşte izleyiciye bakan yan z>0. Döndürünce: ileri (x) izleyiciye gelir (aci>0)
        SX = (X - ox) * ct - z * st
        D = (X - ox) * st + z * ct
        px = np.clip(((SX + ox + pad + 0.5) * SS).astype(int), 0, Ws - 1)
        # yüzeyin izleyiciye dönüklüğü: hafif gölge
        dx, dz = np.gradient(X, axis=1), np.gradient(z, axis=1)
        nl = np.hypot(dx, dz) + 1e-6
        nx, nz = -dz / nl * s * -1, dx / nl * s
        yuz = np.abs(nx * st + nz * ct)
        golge = 0.78 + 0.22 * np.clip(yuz, 0, 1) ** 0.7
        for ek in range(0, 3):   # delik kalmasın
            q = np.clip(px + ek - 1, 0, Ws - 1).ravel()
            r = ry.ravel()
            d = (D - 0.05 * abs(ek - 1)).ravel()
            al = kan[..., 3].ravel()
            m = al > 0.5
            q, r, d = q[m], r[m], d[m]
            col = (kan[..., :3] * golge[..., None]).reshape(-1, 3)[m]
            o = np.argsort(d, kind="stable")
            q, r, d, col = q[o], r[o], d[o], col[o]
            yeni = d > Z[r, q]
            q, r, d, col = q[yeni], r[yeni], d[yeni], col[yeni]
            Z[r, q] = d
            RES[r, q, :3] = col
            RES[r, q, 3] = 1.0
    # küçült (ön çarpılmış)
    R = RES.reshape(h, SS, w + 2 * pad, SS, 4)
    al = R[..., 3].mean((1, 3))
    rgb = R[..., :3].sum((1, 3)) / np.maximum(R[..., 3].sum((1, 3)), 1e-3)[..., None]
    out = np.dstack([rgb, al])
    # eklem ucunun yarı saydam satırları açık renk kalıyordu (dizde ince çizgi): renk en yakın dolu satırdan
    if tur in ("thigh", "shin"):
        dolu = np.where(A[..., 3].max(1) > 0.93)[0]
        for y in range(y0, y1 + 1):
            kay = dolu[np.argmin(np.abs(dolu - y))]
            if kay != y:
                var2 = (al[y] > 0) & (al[kay] > 0)
                out[y, var2, :3] = out[kay, var2, :3]
    # hafif keskinlik (döndürme yumuşattı)
    b = gaussian_filter(out[..., :3] * al[..., None], (0.8, 0.8, 0)) / np.maximum(gaussian_filter(al, 0.8), 1e-3)[..., None]
    out[..., :3] = np.clip(out[..., :3] + 0.35 * (out[..., :3] - b), 0, 1)
    I = Image.fromarray((np.clip(out, 0, 1) * 255 + 0.5).astype(np.uint8))
    bb = I.getchannel("A").point(lambda v: 255 if v > 12 else 0).getbbox()
    I2 = I.crop((bb[0], 0, bb[2], h))

    def nokta(x, y, z):     # yan resimdeki nokta (z: -1 uzak, 1 yakın yan) -> yeni resimdeki yer
        i = int(np.clip(round(y), 0, h - 1))
        return ((x - ox) * ct - z * W[i] * st + ox + pad - bb[0], y)
    return I2, (ax - ox) * ct + ox + pad - bb[0], nokta


def _is(e):
    ad, c, tur, aci, ax, ek = e
    I, nax, nokta = gorunus(c, tur, aci, ax)
    return ad, I, nax, [nokta(ek[0], ek[1], z)[0] for z in (0.92, -0.92)] if ek else []


def _yerlestir(sayfa, j, L, y0, bos):
    """resimleri sayfanın altına dizer; L: (ad, resim, kayıt sonu)"""
    L.sort(key=lambda e: (-e[1].height, e[0]))
    x, y, sh, yer = bos, y0, 0, []
    for ad, im, k in L:
        if x + im.width + bos > sayfa.width:
            x = bos
            y += (sh + bos + 7) // 8 * 8
            sh = 0
        yer.append((x, y))
        x += (im.width + bos + 7) // 8 * 8
        sh = max(sh, im.height)
    H = (y + sh + bos + 7) // 8 * 8
    assert H <= 4096, "sayfa doldu"
    yeni = Image.new("RGBA", (sayfa.width, H))
    yeni.paste(sayfa.crop((0, 0, sayfa.width, y0)), (0, 0))
    for (ad, im, k), q in zip(L, yer):
        yeni.paste(im, q)
        j[ad] = [q[0], q[1], im.width, im.height] + k
    return yeni


ACI = {"f": 52, "b": -52}


def diz(j, at):
    """uyluğun alt ucu baldırdan genişse dizde basamak oluyordu: son üçte biri baldırın enine doğru incelir (bir kez; kayda 1 yazar)"""
    n = 0
    for k in sorted(j):
        if not re.match(r"p[mfc]\d\d_thigh$", k):
            continue
        r, b = j[k], j[k.replace("thigh", "shin")]
        if len(r) > 8:       # kaydın sonundaki 1: daha önce inceltildi
            continue
        r.append(1)
        U = np.asarray(at.crop((r[0], r[1], r[0] + r[2], r[1] + r[3]))).astype(np.float32) / 255
        B = np.asarray(at.crop((b[0], b[1], b[0] + b[2], b[1] + b[3])))[..., 3] / 255.0
        en = lambda a: float((a > 0.5).sum())
        olc = (r[7] / b[7]) * (8.6 / 7.4)                 # baldır pikseli -> uyluk pikseli
        hedef = max(en(B[int(b[5]) + q]) for q in (3, 6, 9, 12, 15)) * olc * 1.10
        ek = r[5] + r[7]                                   # diz ekleminin satırı
        su = np.median([en(U[int(min(r[3] - 1, ek - q)), :, 3]) for q in (4, 7, 10)])
        if su <= hedef * 1.06 or hedef < 4:
            continue
        P = U.copy()
        P[..., :3] *= P[..., 3:4]
        O = P.copy()
        x = np.arange(r[2])
        for y in range(int(ek - r[7] * 0.40), r[3]):
            t = min(1.0, (y - (ek - r[7] * 0.40)) / (r[7] * 0.34))
            t = t * t * (3 - 2 * t)
            f = 1 + (hedef / su - 1) * t
            q = np.where(P[y, :, 3] > 0.3)[0]
            if len(q) < 3:
                continue
            m = (q[0] + q[-1]) / 2
            for c in range(4):
                O[y, :, c] = np.interp((x - m) / f + m, x, P[y, :, c], left=0, right=0)
        O[..., :3] /= np.maximum(O[..., 3:4], 1e-3)
        at.paste(Image.fromarray((np.clip(O, 0, 1) * 255 + 0.5).astype(np.uint8)), (r[0], r[1]))
        n += 1
    print(n, "uyluk inceldi")


def koyluler(A):
    """atlas2: pm00_head -> pm00_headf, pm00_headb …; gövde kaydının sonunda yakın ve uzak omuz x'i"""
    from multiprocessing import Pool
    j = json.load(open(f"{A}/atlas2.json"))
    at = Image.open(f"{A}/atlas2.png").convert("RGBA")
    ek = [k for k in j if re.match(r"p[mfc]\d\d_(head|body|thigh|shin)[fb]$", k)]
    ek += [k for k in j if re.match(r"p[mf]\d\d_(kum[fb]?|yen)$", k)]     # boyalı kumaş (tools/boya.py) yeniden üretilir
    for k in ek:
        del j[k]
    diz(j, at)
    is_ = []
    for k in sorted(j):
        m = re.match(r"p[mfc]\d\d_(head|body|thigh|shin)$", k)
        if m:
            r = j[k]
            c = at.crop((r[0], r[1], r[0] + r[2], r[1] + r[3]))
            for y, q in ACI.items():
                is_.append((k + y, c, m[1], q, r[4], r[8:10] if m[1] == "body" else None))
    with Pool(4) as hv:
        C = hv.map(_is, is_, 4)
    L = []
    for ad, I, nax, om in C:
        r = j[ad[:-1]]
        L.append((ad, I, [round(nax, 1), r[5], r[6], r[7]] + ([round(om[0], 1), r[9], round(om[1], 1)] if om else [])))
    y0 = max(v[1] + v[3] for v in j.values()) + 8
    yeni = _yerlestir(at, j, L, (y0 + 7) // 8 * 8, 8)
    yeni.save(f"{A}/atlas2.png", optimize=True)
    json.dump(j, open(f"{A}/atlas2.json", "w"), separators=(",", ":"))
    print(len(L), "köylü parçası,", yeni.size)


def zirhlar(A):
    """silah.png: zırh ve kürkün önden (f) ve arkadan (b) hâli"""
    j = json.load(open(f"{A}/silah.json"))
    at = Image.open(f"{A}/silah.png").convert("RGBA")
    ana = ["sl_zirh0", "sl_zirh1", "sl_kurk"]
    for k in ana:
        for y in "fb":
            j.pop(f"{k}_{y}", None)
            j.pop(f"{k}_{y}_k", None)
        j.pop(f"{k}_k", None)
    for k in ("sl_dal", "sl_kemik"):     # tools/boya.py yeniden üretir
        j.pop(k, None)
    L = []
    for k in ana:
        r = j[k]
        c = at.crop((r[0], r[1], r[0] + r[2], r[1] + r[3]))
        for y, q in ACI.items():
            I, nax, _ = gorunus(c, "body", q, r[4])
            L.append((f"{k}_{y}", I, [round(nax, 1), r[5], r[6]]))
    y0 = max(v[1] + v[3] for v in j.values()) + 8
    yeni = _yerlestir(at, j, L, (y0 + 7) // 8 * 8, 8)
    yeni.save(f"{A}/silah.png", optimize=True)
    json.dump(j, open(f"{A}/silah.json", "w"))
    print(len(L), "zırh,", yeni.size)


if __name__ == "__main__":
    # python3 tools/yon.py            -> atlas2 ve silah sayfalarını yeniler (godot_yeni_sprite.py ve silah_paketle.py'den sonra); ardından tools/boya.py
    K = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    koyluler(os.path.join(K, "assets/sayfa"))
    zirhlar(os.path.join(K, "godot/assets"))   # silah sayfası paketlenmez, doğrudan oyundadır
