"""Hazır resimleri üçüncü sprite sayfasının altına ekler (ötekilere dokunmaz; aynı ad ve aynı boydaysa yerinde yeniler, yoksa yeni yer açar).
Çalıştır: python3 tools/atlas_ekle.py <resim klasörü> <ad başı>:<ayak payı> ...   (yapilar.py çıktısı, 4 piksel/birim)
Başka araçlar `ekle([(ad, resim, ax, ay, k), ...])` çağırır (ara_paketle.py)."""
import json, os, sys
from PIL import Image
A = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'godot/assets')

def ekle(L):
    j = json.load(open(f'{A}/atlas3.json')); sayfa = Image.open(f'{A}/atlas3.png').convert('RGBA'); L = list(L); kal = []
    for n, im, ax, ay, k in L:
        q = j.get(n)
        if q and (int(q[2]), int(q[3])) == im.size: sayfa.paste(im, (int(q[0]), int(q[1]))); j[n] = [q[0], q[1], im.width, im.height, round(ax, 1), round(ay, 1), k]   # yerinde yenile
        else: kal.append((n, im, ax, ay, k))
    kal.sort(key=lambda e: -e[1].height)
    G = 4; x, y, sh = 0, max(v[1] + v[3] for v in j.values()) + G, 0; yer = []
    for n, im, ax, ay, k in kal:
        if x + im.width > sayfa.width: x = 0; y += sh + G; sh = 0
        yer.append((x, y)); x += im.width + G; sh = max(sh, im.height)
    yeni = Image.new('RGBA', (sayfa.width, max(sayfa.height, int(y + sh + 2) if kal else 0))); yeni.paste(sayfa, (0, 0))
    assert yeni.height <= 4096, 'sayfa doldu'
    for (n, im, ax, ay, k), p in zip(kal, yer):
        yeni.paste(im, (int(p[0]), int(p[1]))); j[n] = [int(p[0]), int(p[1]), im.width, im.height, round(ax, 1), round(ay, 1), k]
    yeni.save(f'{A}/atlas3.png', optimize=True); json.dump(j, open(f'{A}/atlas3.json', 'w'), separators=(',', ':'))
    print(len(L), 'resim (', len(kal), 'yeni yer ), sayfa', yeni.size)

def kirp(im, ax, ay):
    b = im.getchannel('A').point(lambda a: 255 if a > 4 else 0).getbbox()
    b = (max(0, b[0] - 2), max(0, b[1] - 2), min(im.width, b[2] + 2), min(im.height, b[3] + 2))
    return im.crop(b), ax - b[0], ay - b[1]

if __name__ == '__main__':
    UP = dict((a.split(':')[0], int(a.split(':')[1])) for a in sys.argv[2:]); L = []
    for f in sorted(os.listdir(sys.argv[1])):
        n = f[:-4]; u = next((v for k, v in UP.items() if n.startswith(k)), None)
        if not f.endswith('.png') or u is None: continue
        im = Image.open(f'{sys.argv[1]}/{f}').convert('RGBA'); L.append((n, *kirp(im, im.width / 2, im.height - u * 4), 4))
    ekle(L)
