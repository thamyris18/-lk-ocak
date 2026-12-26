"""Motorun açılış resmi godot/icon/acilis.png: taş logo + i'nin üstünde oyunun alevi. Logo değişince yeniden koş.
NOKTA ve NOKTA_BOY scripts/acilis.gd'den okunur: python3 tools/acilis_resmi.py"""
import json, os, re
import numpy as np
from PIL import Image
K = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'godot')
a = open(f'{K}/scripts/acilis.gd', encoding='utf-8').read()
NX, NY = map(float, re.search(r'NOKTA := Vector2\((\d+), (\d+)\)', a).groups()); BOY = float(re.search(r'NOKTA_BOY := ([\d.]+)', a).group(1))
d = json.load(open(f'{K}/assets/cizim/cizim.json')); sg, x, y, w, h, ax, ay = d['resim']['alev1'][:7]
al = Image.open(f"{K}/assets/cizim/{d['sayfa'][sg]}.webp").convert('RGBA').crop((x, y, x + w, y + h))
L = Image.open(f'{K}/assets/logo.png').convert('RGBA'); k = .72; W, H = 1152, 640
L = L.resize((round(L.width * k), round(L.height * k)), Image.LANCZOS)
n = Image.new('RGBA', (W, H), (27, 19, 12, 255)); X, Y = (W - L.width) // 2, (H - L.height) // 2 - 6; n.alpha_composite(L, (X, Y))
yy, xx = np.mgrid[:H, :W]; r = np.hypot(xx - (X + NX * k), yy - (Y + (NY - 45) * k))
n = Image.fromarray(np.clip(np.asarray(n.convert('RGB')) + np.clip(1 - r / 85, 0, 1)[..., None] ** 2 * np.array([95, 45, 10]), 0, 255).astype('uint8')).convert('RGBA')
f = BOY * k / h; n.alpha_composite(al.resize((round(w * f), round(h * f)), Image.LANCZOS), (round(X + NX * k - ax * f), round(Y + NY * k - ay * f)))
n.convert('RGB').save(f'{K}/icon/acilis.png', optimize=True)
