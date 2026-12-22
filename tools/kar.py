"""Yaz resminden karlı hâlini üretir: yukarı bakan çıkıntılara (dış çizginin ve iç kenarların üstüne) kar birikir,
çatının ışık alan yerleri kırağılanır, dipteki otlar beyazlar. snow(im, seed) -> RGBA"""
import numpy as np
from PIL import Image
from scipy import ndimage as nd

def _noise(h, w, s, seed):
    r = np.random.default_rng(seed).random((h // s + 3, w // s + 3))
    z = nd.zoom(r, s, order=3)[:h, :w]
    return (z - z.min()) / (np.ptp(z) + 1e-6)

def snow(im, seed=1, cap=9.0, dust=0.95, foot=0.86):
    a = np.asarray(im.convert('RGBA')).astype(np.float32) / 255
    h, w = a.shape[:2]
    rgb, al = a[..., :3].copy(), a[..., 3]
    lum = rgb @ np.array([.3, .59, .11], np.float32)
    n = _noise(h, w, 9, seed) * .6 + _noise(h, w, 4, seed + 1) * .4
    big = _noise(h, w, 26, seed + 2)
    # dış çizgi: yukarıdan ilk dolu noktaya uzaklık
    solid = nd.binary_opening(al > .5, iterations=2)
    top = np.zeros((h, w), np.float32)                     # yukarısı ne kadar yakın boş
    d = np.full(w, 1e3, np.float32)
    for y in range(h):
        d = np.where(solid[y], d + 1, 0); top[y] = d
    yy = np.arange(h, dtype=np.float32)[:, None] / h
    th = cap * (.45 + 1.0 * n)
    rim = np.clip((th - top) / 1.6, 0, 1) * solid
    # iç kenarlar: üstten ışık alan (aşağı doğru koyulaşan) yatay çıkıntılar
    g = nd.gaussian_filter(lum, 1.3)
    ledge = np.clip((g - nd.shift(nd.gaussian_filter(lum, 2.5), (-5, 0), order=1, mode='nearest')) * 7 - .25, 0, 1)
    low = np.clip((yy - .82) / .12, 0, 1)                   # dip şeridi
    up = 1 - np.clip((yy - .55) / .25, 0, 1)
    loc = lum - nd.gaussian_filter(lum, 7)
    frost = np.clip(loc * 5 + (big - .42) * 1.6 + (lum - .3) * .8, 0, 1) * dust
    m = np.maximum(rim, ledge * (.35 + .65 * up) * (n > .3) * .9)
    m = np.maximum(m, frost * (up * .85))
    m = np.maximum(m, low * foot * np.clip((lum - .1) * 4 + .3, 0, 1))
    # dipteki ve yandaki yeşillik kışın kırağılı
    grn = np.clip((rgb[..., 1] - np.maximum(rgb[..., 0] * .96, rgb[..., 2])) * 14, 0, 1)
    m = np.maximum(m, grn * (.45 + .45 * n))
    m = nd.gaussian_filter(m, .7) * (al > 0)
    # ışıyan ateş/duman karlanmaz
    hot = np.clip((rgb[..., 0] - rgb[..., 2] - .42) * 6, 0, 1) * np.clip((rgb[..., 0] - .8) * 8, 0, 1)
    m *= 1 - nd.gaussian_filter(hot, 1.5)
    m *= np.clip((al - .55) * 4, 0, 1)
    # kar rengi: hafif mavi gölge, kabartı ışığı
    dome = np.clip(1 - top / (th + 1), 0, 1)
    sh = .80 + .16 * dome + .18 * np.clip(loc * 3, -.6, .6)
    col = np.stack([sh * .955, sh * .98, sh * 1.03], -1)
    out = rgb * np.array([.93, .96, 1.02], np.float32)
    out = out * (1 - m[..., None]) + np.clip(col, 0, 1) * m[..., None]
    return Image.fromarray((np.dstack([np.clip(out, 0, 1), al]) * 255 + .5).astype(np.uint8), 'RGBA')
