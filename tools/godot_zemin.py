"""Godot sürümü için yumuşak kenarlı zemin karolarını üretir (assets/atlas.png -> godot/assets/ground)."""
import json, os
from PIL import Image, ImageDraw
import numpy as np
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
atlas = Image.open(os.path.join(ROOT, "assets/atlas.png")).convert("RGBA")
spr = json.load(open(os.path.join(ROOT, "assets/atlas.json")))
out = os.path.join(ROOT, "godot/assets/ground")
os.makedirs(out, exist_ok=True)

def mask(w, h):
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    r = np.sqrt(((x - w / 2) / (w / 2)) ** 2 + ((y - h / 2) / (h / 2)) ** 2)
    return np.clip((1 - r) / 0.5, 0, 1)

def feather(name, tint=None):
    sx, sy, w, h = spr[name][:4]
    tile = atlas.crop((sx, sy, sx + w, sy + h))
    z = 1.3
    big = tile.resize((round(w * z), round(h * z)), Image.LANCZOS)
    c = Image.new("RGBA", (w, h))
    c.paste(big, (-(big.width - w) // 2, -(big.height - h) // 2))
    a = np.asarray(c).astype(np.float32)
    if tint:
        r, g, b, ta = tint
        a[..., :3] = a[..., :3] * (1 - ta) + np.array([r, g, b]) * ta
    a[..., 3] = a[..., 3] * mask(w, h)
    return Image.fromarray(a.clip(0, 255).astype(np.uint8))

for q in range(4):
    feather(f"t_g{q}").save(f"{out}/g{q}.png")
    feather(f"t_d{q}").save(f"{out}/d{q}.png")
    feather(f"t_d{q}", (240, 242, 245, .35) if q == 3 else (226, 204, 150, .5)).save(f"{out}/s{q}.png")
    feather(f"t_w{q}").save(f"{out}/w{q}.png")
m = (mask(128, 64) * 255).astype(np.uint8)
blob = np.zeros((64, 128, 4), np.uint8); blob[..., :3] = 255; blob[..., 3] = m
Image.fromarray(blob).save(f"{out}/blob.png")
print("ok", len(os.listdir(out)))
