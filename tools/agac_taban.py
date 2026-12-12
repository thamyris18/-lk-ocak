"""Ağaç resimlerinin altındaki çimen yuvarlağını kenara doğru saydamlaştırır: ağaç "yere konmuş çıkartma"
gibi durmasın, zemine karışsın. Gövde ve kökler kalır.

- fade_base(img, ax, ay): PIL RGBA resim + taban noktası (resim pikseli) → yeni resim
- doğrudan çalıştırılınca: assets/atlas.png (eski HTML sayfası, kaynak olarak dokunulmaz) içindeki
  r_pine, r_oak0..3 resimlerini işleyip godot/assets/atlas.png'ye yazar (her çalıştırmada kaynaktan; tekrar güvenli).
  atlas2'deki mevsim ağaçları godot_yeni_sprite.py içinde aynı işlemden geçer.
"""
import os, json
import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def fade_base(img, ax, ay, inner=0.42):
    a = np.array(img.convert("RGBA")).astype(float)
    H, W = a.shape[:2]
    al = a[..., 3] > 40
    # taban satırındaki (ay) çimen yuvarlağının yarı genişliği
    row = np.nonzero(al[min(H - 1, int(ay))])[0]
    rx = max(4.0, (row.max() - row.min()) / 2) if len(row) else W * 0.35
    ry = rx * 0.5
    yy, xx = np.mgrid[0:H, 0:W].astype(float)
    d = np.sqrt(((xx - ax) / rx) ** 2 + ((yy - ay) / ry) ** 2)
    f = np.clip((1.0 - d) / (1.0 - inner), 0, 1)
    f = f * f * (3 - 2 * f)                       # yumuşak geçiş
    top = ay - ry * 1.1
    w = np.clip((yy - top) / (ry * 0.6), 0, 1)    # yuvarlağın üstünde (gövde, dallar) etki yok
    a[..., 3] *= 1 - w * (1 - f)
    return Image.fromarray(a.astype(np.uint8), "RGBA")


TREES1 = ["r_pine", "r_oak0", "r_oak1", "r_oak2", "r_oak3"]

if __name__ == "__main__":
    src = Image.open(os.path.join(ROOT, "assets/atlas.png")).convert("RGBA")
    meta = json.load(open(os.path.join(ROOT, "assets/atlas.json")))
    out = src.copy()
    for n in TREES1:
        sx, sy, w, h, ax, ay = meta[n][:6]
        box = (int(sx), int(sy), int(sx + w), int(sy + h))
        piece = fade_base(src.crop(box), ax, ay)
        # kırpılan alanı önce temizle, sonra yeni parçayı koy
        out.paste(Image.new("RGBA", piece.size, (0, 0, 0, 0)), box[:2])
        out.paste(piece, box[:2])
        print(n, "tamam")
    out.save(os.path.join(ROOT, "godot/assets/atlas.png"), optimize=True)
