"""Oyunun resim sayfaları: godot/assets/cizim/*.webp + cizim.json (sayfaları world_view.gd okur).
Kaynak: assets/sayfa/atlas{,2,3,4}.png/json (k 4 çizimler; yeni resimler oraya eklenir)
 --kat4 <klasör>    4 katlık resimler: tools/buyut.py (yapay zekâ büyütmesi) ya da tools/yeniden.py (Blender'da yeniden çizim)
 --hayvan <klasör>  yürüyüş kareleri: tools/hayvan_yuru.py
 --ekin <klasör>    tarla ekinleri: tools/blender/ekin3b.py
Verilmeyen klasörün ve 4 katı bulunmayan eski resmin yerine şimdiki sayfalardaki hâli aynen alınır; yani tek resim eklemek için
o resmi assets/sayfa'ya koymak ve yalnız onun 4 katını vermek yeter. Hangi resmin büyük sayfada olduğu assets/sayfa/buyuk.json'da
(ad → kaynak parçanın özeti; kaynağı değişen ama 4 katı verilmeyen resim uyarı verir ve düz büyütülür).
Büyütülmüş resimler K piksel/birimle, karlı hâller K_KAR ile dizilir. Sayfalar: "koylu" (köylü parçaları ve eldeki eşyalar HEPSİ burada olmalı,
Rig tek dokudan çizer; yanlarında rozet, duman, alev ve hayvanlar: iç içe çizildikleri için sayfa değişmesin), "yaz1…", "kis1…", "kucuk" (arayüz simgeleri: ic_ olduğu gibi, ik_ K_SIMGE ile).
Çalıştır: python3 tools/ayrinti_paketle.py [--kat4 D] [--hayvan D] [--ekin D]
Sonra:    cd godot; godot --headless --path . --import      (sıkıştırma ayarları .import dosyalarında: Basis Universal)
Kayıt: ad → [sayfa, x, y, en, boy, tutunma x, tutunma y, piksel/birim, …]
"""
import argparse
import glob
import json
import os
import re
import sys
import zlib
from concurrent.futures import ProcessPoolExecutor

import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import buyut
import ekin

CIK = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "godot", "assets", "cizim")
K, K_KAR = 5.5, 4.6            # telefonda en yakın bakış 6,65 piksel/birim; dosya ve bellek için bir miktar altı
K_SIMGE = 8                     # malzeme ve buluş simgeleri (ik_*): kartlarda 100 piksele kadar çizilir
BOY = 4096
ARA = 4                         # resimler arası boşluk; konumlar 4'ün katı (sıkıştırma blokları paylaşılmasın)
YUMUSAK = {"r_pine": 0.3}       # adı böyle başlayanlarda kenarın ne kadarı modelden gelir (çam: tam alınırsa kesik kâğıt gibi durur)
ORTALA = ("v_walk", "deer_graze", "wolf_atk")   # ayak ortasından tutturulanlar (eskiden world_view._ready yapardı)
SAGRI = {"deer_graze": -1.55, "goat_graze": -3.9, "sheep_graze": -2.4}   # otlayan hayvanın sağrısı yürürkenkiyle aynı yere gelir (birim)
# oyuna girmeyen kaynaklar: yerini akıcı yürüyüş kareleri (hayvan_yuru.py) ve eklemli akıncılar (akinci.py) aldı
ESKI = re.compile(r"((deer|goat|sheep|wolf|bison|horse|rein|mega|boar|ibex|fox|afox|bear|mam|rhino)_walk|wolf_eye|wolf_run|dog_run)\d+$|rd_")


def karli(n):
    return "_snow" in n


def olcu(n):
    return K_SIMGE if n.startswith("ik_") else K_KAR if karli(n) else K


def oncelik(n):
    """aynı sayfada dursun istenenler: en çok birlikte görünenler önde (sayfa değiştikçe çizim yavaşlar)"""
    if re.match(r"ot\d_|cicek|r_|yol|sot|kutuk", n):
        return 0
    if n.startswith("b_") and re.search(r"_a[34]", n):
        return 1
    if re.match(r"(deer|goat|sheep|wolf|dog|cit|korkuluk|av_|wl|kapi|hl|f_|fence|duck|goose|kelebek|yaprak|c_|odl|aniz|ek)", n):
        return 2
    if n.startswith("b_") and not re.search(r"_a[12]", n):
        return 3
    return 4


KOYLU = re.compile(r"(p[mfcr]\d\d_|p[px]_|v_|im_|duman|alev|fire|tac\d|cic$|kelebek|yaprak|uyku|tabure|kizak)")
HAYVAN = re.compile(r"(deer|goat|sheep|wolf|dog|duck|goose|hare|fox|afox|beaver|boar|bear|ibex|horse|rein|mega|bison|mam_|rhino)")
SIMGE = re.compile(r"(ic_|ik_|golcuk)")


def sayfa_ac(f, _on={}):
    if f not in _on:
        _on[f] = Image.open(os.path.join(buyut.KOK, f + ".png")).convert("RGBA")
    return _on[f]


def ozet(n):
    """kaynak parçanın özeti (değişti mi diye)"""
    f, v = buyut.resimler()[n]
    x, y, w, h = [int(q) for q in v[:4]]
    return zlib.crc32(np.asarray(sayfa_ac(f).crop((x, y, x + w, y + h))).tobytes())


def olcekle(rgb4, al4, r):
    """4 kat resim → r kat (r: kaynağa göre). Tam ölçek: kutu gerekirse saydam payla büyütülür, resim esnemez."""
    h, w = al4.shape
    W, H = int(np.ceil(w / 4 * r - 1e-6)), int(np.ceil(h / 4 * r - 1e-6))
    pw, ph = int(np.ceil(W * 4 / r)) - w + 2, int(np.ceil(H * 4 / r)) - h + 2
    rgb4 = np.pad(rgb4, ((0, ph), (0, pw), (0, 0)), "edge")
    al4 = np.pad(al4, ((0, ph), (0, pw)))
    kutu = (0, 0, W * 4 / r, H * 4 / r)
    c = Image.fromarray((np.clip(rgb4, 0, 1) * 255 + 0.5).astype(np.uint8), "RGB").resize((W, H), Image.LANCZOS, box=kutu)
    c = c.filter(ImageFilter.UnsharpMask(0.8, 35, 0))          # küçülürken yumuşayan ayrıntı geri gelir
    a = Image.fromarray(al4.astype(np.float32)).resize((W, H), Image.LANCZOS, box=kutu)
    a = np.clip(np.asarray(a), 0, 1)
    a = np.where(a < 0.012, 0, a)
    return np.dstack([np.asarray(c), (a * 255 + 0.5).astype(np.uint8)])


def resim(is_):
    """bir resmin yeni hâli: (ad, dizi, kayıt, küçültülünce aslından sapma)"""
    n, kok, k2 = is_
    f, v = buyut.resimler()[n]
    x, y, w, h = [int(q) for q in v[:4]]
    a = np.asarray(sayfa_ac(f).crop((x, y, x + w, y + h))).astype(np.float32) / 255
    if os.path.exists(os.path.join(kok, n + ".a.png")):
        s4 = np.asarray(Image.open(os.path.join(kok, n + ".png")).convert("RGB")).astype(np.float32) / 255
        m4 = np.asarray(Image.open(os.path.join(kok, n + ".a.png")).convert("L")).astype(np.float32) / 255
    else:                                                       # 4 katı yok: düz büyütme
        s4 = np.asarray(Image.fromarray((buyut.doldur(a) * 255 + 0.5).astype(np.uint8)).resize((w * 4, h * 4), Image.BICUBIC)).astype(np.float32) / 255
        m4 = np.clip(np.asarray(Image.fromarray(a[..., 3]).resize((w * 4, h * 4), Image.BICUBIC)), 0, 1)
    al = a[..., 3]
    # renk kayması: küçük ölçekteki fark (yarı saydam yerde asıl renk, ör. dipteki gölge) yumuşatılıp geri eklenir
    alt = s4.reshape(h, 4, w, 4, 3).mean((1, 3))
    ag = np.where(al > 0.02, 0.04 + al, 0)
    fark = ndimage.gaussian_filter((a[..., :3] - alt) * ag[..., None], (2.2, 2.2, 0)) / (ndimage.gaussian_filter(ag, 2.2)[..., None] + 1e-4)
    fark = np.dstack([np.asarray(Image.fromarray(fark[..., q]).resize((w * 4, h * 4), Image.BILINEAR)) for q in range(3)])
    s4 = s4 + fark
    c4 = np.clip(np.asarray(Image.fromarray(al).resize((w * 4, h * 4), Image.BICUBIC)), 0, 1)
    pay = next((q for b, q in YUMUSAK.items() if n.startswith(b)), 1.0)
    # yarı saydam geniş yerler (gölge, sis) asıl hâliyle kalır; model yalnız kenarı keskinleştirir
    al4 = m4 * pay + c4 * (1 - pay)
    r = k2 / float(v[6])
    o = olcekle(s4, al4, r)
    k = np.asarray(Image.fromarray(o).resize((w, h), Image.BOX, box=(0, 0, min(o.shape[1], w * r), min(o.shape[0], h * r)))).astype(np.float32) / 255
    sap = float(np.abs(k[..., :3] * k[..., 3:] - a[..., :3] * al[..., None]).sum() / max(1.0, al.sum() * 3) * 255)
    ax, ay = v[4], v[5]
    if n.startswith(ORTALA):
        ax, ay = v[2] / 2.0, v[3] - v[6]
    ax += next((q for b, q in SAGRI.items() if n.startswith(b)), 0.0) * v[6]
    ek = [round(q * r, 2) for q in v[7:]]                       # köylü parçası: eklem uzunluğu ve omuz yeri de piksel
    if len(v) == 9:                                             # uyluğun son alanı ölçü değil, işaret
        ek[1] = v[8]
    return n, o, [round(ax * r, 2), round(ay * r, 2), round(k2, 3)] + ek, sap


class Sayfa:
    """MaxRects yerleştirici (en kısa kenar uyumu)"""

    def __init__(self, w, h):
        self.w, self.h = w, h
        self.bos = [(0, 0, w, h)]
        self.dolu = []

    def koy(self, n, w, h):
        w2, h2 = (w + ARA + 3) // 4 * 4, (h + ARA + 3) // 4 * 4
        en = None
        for (x, y, bw, bh) in self.bos:
            if w2 <= bw and h2 <= bh:
                p = (min(bw - w2, bh - h2), max(bw - w2, bh - h2), y, x)
                if en is None or p < en[0]:
                    en = (p, x, y)
        if en is None:
            return False
        x, y = en[1], en[2]
        yeni = []
        for (a, b, c, d) in self.bos:
            if x >= a + c or x + w2 <= a or y >= b + d or y + h2 <= b:
                yeni.append((a, b, c, d))
                continue
            if x > a:
                yeni.append((a, b, x - a, d))
            if x + w2 < a + c:
                yeni.append((x + w2, b, a + c - x - w2, d))
            if y > b:
                yeni.append((a, b, c, y - b))
            if y + h2 < b + d:
                yeni.append((a, y + h2, c, b + d - y - h2))
        yeni = [r for r in set(yeni) if r[2] >= 8 and r[3] >= 8]
        self.bos = [r for r in yeni if not any(q != r and q[0] <= r[0] and q[1] <= r[1] and q[0] + q[2] >= r[0] + r[2] and q[1] + q[3] >= r[1] + r[3] for q in yeni)]
        self.dolu.append((n, x, y, w, h))
        return True


def diz(adlar, B, en=BOY, boy=BOY, oran=0.95):
    """adları (öncelik sırasıyla) sayfalara böler; her sayfanın içi büyükten küçüğe dizilir"""
    out = []
    kal = list(adlar)
    while kal:
        al, top = [], 0
        for n in kal:
            top += (B[n][0] + ARA) * (B[n][1] + ARA)
            if top > en * boy * oran and al:
                break
            al.append(n)
        s = Sayfa(en, boy)
        koyulan = {n for n in sorted(al, key=lambda n: (-max(B[n]), -min(B[n]), n)) if s.koy(n, *B[n])}
        for n in kal:                            # boşlukta kalan yere sıradakiler
            if n not in koyulan and min(B[n]) < 260 and s.koy(n, *B[n]):
                koyulan.add(n)
        kal = [n for n in kal if n not in koyulan]
        out.append(s)
    return out


ICE = """[remap]

importer="texture"
type="CompressedTexture2D"

[deps]

source_file="res://assets/cizim/%s.webp"

[params]

compress/mode=%d
compress/high_quality=%s
compress/lossy_quality=0.97
compress/uastc_level=%d
compress/rdo_quality_loss=%s
compress/hdr_compression=1
compress/normal_map=0
compress/channel_pack=0
mipmaps/generate=true
mipmaps/limit=-1
roughness/mode=0
roughness/src_normal=""
process/channel_remap/red=0
process/channel_remap/green=1
process/channel_remap/blue=2
process/channel_remap/alpha=3
process/fix_alpha_border=false
process/premult_alpha=false
process/normal_map_invert_y=false
process/hdr_as_srgb=false
process/hdr_clamp_exposure=false
process/size_limit=0
detect_3d/compress_to=0
"""


def yaz(is_):
    ad, s, R, kalite = is_
    boy = max(y + h for _, _, y, _, h in s.dolu)
    boy = (boy + (3 if ad == "koylu" else 7)) // 4 * 4      # köylü sayfası boyundan tanınır (keskin.gdshader): ötekilerle aynı olmasın
    T = np.zeros((boy, s.w, 4), np.uint8)
    for n, x, y, w, h in s.dolu:
        T[y:y + h, x:x + w] = R[n]
    # saydam yerlerin rengi en yakın dolu renk: küçültülünce koyu kenar çıkmaz
    ix = ndimage.distance_transform_edt(T[..., 3] < 8, return_distances=False, return_indices=True)
    T[..., :3] = T[..., :3][ix[0], ix[1]]
    yol = os.path.join(CIK, ad + ".webp")
    im = Image.fromarray(T, "RGBA")
    if kalite:
        im.save(yol, quality=kalite, method=4, exact=True)
    else:
        im.save(yol, lossless=True, method=4, exact=True, quality=60)
    if not os.path.exists(yol + ".import"):      # büyük sayfalar Basis Universal (ekran belleğinde piksel başına 1 bayt), küçük sayfa neredeyse kayıpsız
        open(yol + ".import", "w").write(ICE % ((ad, 4, "true", 1, "2.0") if kalite else (ad, 1, "false", 0, "0.0")))
    return ad, im.size, os.path.getsize(yol) / 1e6, sum(q[3] * q[4] for q in s.dolu) / (boy * s.w)


def simdiki():
    """şimdiki sayfalar: ad → (dizi, kayıt)"""
    y = os.path.join(CIK, "cizim.json")
    if not os.path.exists(y):
        return {}, {}
    d = json.load(open(y, encoding="utf-8"))
    s = [np.asarray(Image.open(os.path.join(CIK, n + ".webp")).convert("RGBA")) for n in d["sayfa"]]
    return {n: (s[v[0]][v[2]:v[2] + v[4], v[1]:v[1] + v[3]].copy(), v[5:]) for n, v in d["resim"].items()}, d["yuru"]


def main():
    ap = argparse.ArgumentParser()
    for q in ("--kat4", "--hayvan", "--ekin", "--deneme"):       # --deneme <klasör>: oyuna dokunmadan başka klasöre yazar
        ap.add_argument(q, default="")
    ap = ap.parse_args()
    kok, hay = ap.kat4, ap.hayvan
    k = K
    R0 = buyut.resimler()
    ESK, yuru0 = simdiki()
    kay = os.path.join(buyut.KOK, "buyuk.json")
    OZ = json.load(open(kay)) if os.path.exists(kay) else {}
    J, D = {}, {}
    buyuk, alinan = [], 0
    for n in R0:
        if ESKI.match(n):
            continue
        if kok and os.path.exists(os.path.join(kok, n + ".a.png")):
            buyuk.append(n)
        elif n in OZ:
            if n in ESK and OZ[n] == ozet(n):                       # şimdiki sayfadan aynen
                D[n], J[n] = ESK[n][0], list(ESK[n][1])
                alinan += 1
            else:
                print("UYARI: kaynağı değişmiş ya da sayfada yok, 4 katı da verilmedi; düz büyütülüyor:", n)
                buyuk.append(n)
    sapan = []
    with ProcessPoolExecutor(4) as h:
        for n, o, v, sap in h.map(resim, [(n, kok, olcu(n)) for n in buyuk], chunksize=8):
            D[n], J[n] = o, v
            if sap > 9:
                sapan.append((round(sap, 1), n))
    OZ = {n: ozet(n) for n in list(D)}
    yuru = {}
    for p in sorted(glob.glob(os.path.join(hay, "*.json"))) if hay else []:
        ad = os.path.basename(p)[:-5]
        b = json.load(open(p))
        yuru[ad] = [b["kare"], b["yol"]]
        for i in list(range(b["kare"])) + ["_dur"]:      # _dur: dört ayak yerde duruş (keçi, koyun, kurt)
            n = ad + str(i)
            if not os.path.exists(os.path.join(hay, n + ".png")):
                continue
            q = np.asarray(Image.open(os.path.join(hay, n + ".png")).convert("RGBA")).astype(np.float32) / 255
            D[n] = olcekle(q[..., :3], q[..., 3], k * 4 / b["k"])
            J[n] = [round(b["ax"] * k / b["k"], 2), round(b["ay"] * k / b["k"], 2), k]
    for ad, v in yuru0.items():
        if ad not in yuru:
            yuru[ad] = v
            for n in [ad + str(i) for i in range(int(v[0]))] + [ad + "_dur"]:
                if n in ESK:
                    D[n], J[n] = ESK[n][0], list(ESK[n][1])
    if ap.ekin:
        for n, im, ax, ay in ekin.resimler(ap.ekin, k):
            D[n], J[n] = np.asarray(im), [round(ax, 2), round(ay, 2), k]
    else:
        for n in ESK:
            if re.match(r"ek\d+_\d|ek_simge", n):
                D[n], J[n] = ESK[n][0], list(ESK[n][1])
    print(len(buyuk), "resim büyütüldü,", alinan, "resim şimdiki sayfadan alındı")
    kucuk = [n for n in R0 if n not in D and not ESKI.match(n)]
    for n in kucuk:
        f, v = R0[n]
        x, y, w, h_ = [int(q) for q in v[:4]]
        D[n] = np.asarray(sayfa_ac(f).crop((x, y, x + w, y + h_)))
        ax, ay = (v[2] / 2.0, v[3] - v[6]) if n.startswith(ORTALA) else (v[4], v[5])
        J[n] = [ax, ay] + list(v[6:])
    B = {n: (o.shape[1], o.shape[0]) for n, o in D.items()}
    simge = sorted(n for n in D if SIMGE.match(n))
    koylu = sorted((n for n in D if KOYLU.match(n) and not karli(n)), key=lambda n: (not re.match(r"p[mfcpr]", n), n))
    hayvan = sorted(n for n in D if HAYVAN.match(n) and not karli(n) and n not in koylu)
    S = [("kucuk", s, 0) for s in diz(simge, B, 1024, 4096, 1.0)]
    assert len(S) == 1
    kl = diz(koylu, B)
    assert len(kl) == 1, "köylü parçaları tek sayfaya sığmıyor"
    for n in sorted(hayvan, key=lambda n: (not re.match(r"(deer|goat|sheep|wolf|dog)", n), -max(B[n]), n)):     # aynı sayfada kalan yere hayvanlar
        kl[0].koy(n, *B[n])
    konan = {q[0] for q in kl[0].dolu} | set(simge)
    yaz_ = sorted([n for n in D if n not in konan and not karli(n)], key=lambda n: (oncelik(n), n))
    kis = sorted([n for n in D if n not in konan and karli(n)], key=lambda n: (oncelik(n[:-5]), n))
    # kış resimleri önce kendi sayfasına, artanı son yaz sayfasındaki boşluğa
    ks = diz(kis, B)
    if len(ks) > 1 and sum((q[3] + ARA) * (q[4] + ARA) for q in ks[-1].dolu) < BOY * BOY * 0.3:
        yaz_ += sorted(q[0] for q in ks.pop().dolu)
    S += [("koylu", kl[0], 95)] + [("yaz%d" % (i + 1), s, 95) for i, s in enumerate(diz(yaz_, B))]
    S += [("kis%d" % (i + 1), s, 95) for i, s in enumerate(ks)]
    if ap.deneme:
        globals()["CIK"], kay = ap.deneme, os.path.join(ap.deneme, "buyuk.json")
    os.makedirs(CIK, exist_ok=True)
    for p in glob.glob(os.path.join(CIK, "*.webp")):
        if os.path.basename(p)[:-5] not in [q[0] for q in S]:
            os.remove(p)
            if os.path.exists(p + ".import"):
                os.remove(p + ".import")
    cikan = {}
    for i, (ad, s, _) in enumerate(S):
        for n, x, y, w, h_ in s.dolu:
            cikan[n] = [i, x, y, w, h_] + J[n]
    x, y, w, h_ = cikan["ic_rain"][1:5]
    cikan["ic_drop"] = [cikan["ic_rain"][0], x + 40, y, 48, 72, 24, 36, 4]        # damla: yağmur simgesinin sağ yarısı
    assert len(cikan) == len(D) + 1, len(cikan)
    for ne, kural in (("köylü parçaları", r"p[mfcr]\d\d_|p[px]_"), ("ot ve çiçek", r"ot\d_|cicek\d")):     # Rig ve ground.gd tek doku kullanır
        assert len({q[0] for n, q in cikan.items() if re.match(kural, n)}) == 1, ne + " tek sayfada olmalı"
    with ProcessPoolExecutor(3) as h:
        for ad, boy, mb, dol in h.map(yaz, [(ad, s, {q[0]: D[q[0]] for q in s.dolu}, kal) for ad, s, kal in S]):
            print("%-6s %s  %.1f MB  doluluk %%%d" % (ad, boy, mb, dol * 100), flush=True)
    json.dump({"sayfa": [q[0] for q in S], "yuru": yuru, "resim": cikan}, open(os.path.join(CIK, "cizim.json"), "w"), separators=(",", ":"), ensure_ascii=False)
    json.dump(OZ, open(kay, "w"), separators=(",", ":"))
    print(len(cikan), "resim;", "aslından sapan:", sorted(sapan, reverse=True)[:12])


if __name__ == "__main__":
    main()
