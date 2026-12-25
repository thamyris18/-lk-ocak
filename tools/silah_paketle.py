"""tools/blender/silah.py çıktılarını godot/assets/silah.png + silah.json yapar. python tools/silah_paketle.py <klasör>
tools/blender/kus.py (uçan kaz, balık, kaval) için: python tools/silah_paketle.py <klasör> kus
Kayıt: [x, y, en, boy, tutma x, tutma y, piksel/birim]. Aletler (sl_, kalkan ve zırh dışında) ucu aşağıda paketlenir (props.gd böyle ister)."""
import glob, json, os, sys
from PIL import Image
A = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'godot', 'assets'); R = []; AD = sys.argv[2] if len(sys.argv) > 2 else 'silah'
for f in sorted(glob.glob(sys.argv[1] + '/*~*.png')):
    ad, ax, ay, K = os.path.basename(f)[:-4].split('~'); K = int(K); ax = float(ax) * K; ay = float(ay) * K; im = Image.open(f).convert('RGBA')
    if ad.startswith('sl_') and not ad.startswith(('sl_kalkan', 'sl_zirh', 'sl_kurk', 'sl_lif', 'sl_kol', 'sl_paca')): im = im.rotate(180); ax = im.width - ax; ay = im.height - ay
    if ad.startswith('ik_'): ax, ay, K = im.width / 2, im.height / 2, 4
    b = im.getchannel('A').point(lambda a: 255 if a > 4 else 0).getbbox(); b = (max(0, b[0] - 2), max(0, b[1] - 2), min(im.width, b[2] + 2), min(im.height, b[3] + 2))
    R.append((ad, im.crop(b), ax - b[0], ay - b[1], K))
R.sort(key=lambda r: -r[1].height); W = 1024; x = y = 8; h = 0; J = {}; yer = []
if AD != 'silah': W = 512
for ad, im, ax, ay, K in R:
    if x + im.width + 8 > W: x = 8; y += (h + 16 + 7) // 8 * 8; h = 0
    J[ad] = [x, y, im.width, im.height, round(ax, 1), round(ay, 1), K]; yer.append((im, x, y)); x += (im.width + 16 + 7) // 8 * 8; h = max(h, im.height)
o = Image.new('RGBA', (W, (y + h + 15) // 8 * 8))
for im, x, y in yer: o.paste(im, (x, y))
o.save(f'{A}/{AD}.png', optimize=True); json.dump(J, open(f'{A}/{AD}.json', 'w')); print(len(J), 'resim', o.size)
