"""Hazır resimleri üçüncü sprite sayfasının altına ekler (ötekilere dokunmaz; aynı ad varsa yerine yazmaz, yeni yer açar).
Çalıştır: python3 tools/atlas_ekle.py <resim klasörü> <ad başı>:<ayak payı> ...   (yapilar.py çıktısı, 4 piksel/birim)"""
import json, os, sys
from PIL import Image
A = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'godot/assets')
UP = dict((a.split(':')[0], int(a.split(':')[1])) for a in sys.argv[2:])
j = json.load(open(f'{A}/atlas3.json')); sayfa = Image.open(f'{A}/atlas3.png').convert('RGBA')
L = []
for f in sorted(os.listdir(sys.argv[1])):
    n = f[:-4]; u = next((v for k, v in UP.items() if n.startswith(k)), None)
    if not f.endswith('.png') or u is None: continue
    im = Image.open(f'{sys.argv[1]}/{f}').convert('RGBA'); ax, ay = im.width / 2, im.height - u * 4
    b = im.getchannel('A').point(lambda a: 255 if a > 4 else 0).getbbox()
    b = (max(0, b[0] - 2), max(0, b[1] - 2), min(im.width, b[2] + 2), min(im.height, b[3] + 2))
    L.append((n, im.crop(b), ax - b[0], ay - b[1]))
L.sort(key=lambda e: -e[1].height)
G = 4; x, y, sh = 0, max(v[1] + v[3] for v in j.values()) + G, 0; yer = []
for n, im, ax, ay in L:
    if x + im.width > sayfa.width: x = 0; y += sh + G; sh = 0
    yer.append((x, y)); x += im.width + G; sh = max(sh, im.height)
yeni = Image.new('RGBA', (sayfa.width, max(sayfa.height, y + sh + 2))); yeni.paste(sayfa, (0, 0))
assert yeni.height <= 4096, 'sayfa doldu'
for (n, im, ax, ay), p in zip(L, yer):
    yeni.paste(im, p); j[n] = [p[0], p[1], im.width, im.height, round(ax, 1), round(ay, 1), 4]
yeni.save(f'{A}/atlas3.png', optimize=True); json.dump(j, open(f'{A}/atlas3.json', 'w'), separators=(',', ':'))
print(len(L), 'resim eklendi, sayfa', yeni.size)
