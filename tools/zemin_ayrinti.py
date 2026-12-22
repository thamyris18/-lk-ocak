"""godot/assets/ground/detay.png: dikişsiz zemin ayrıntısı (ekranda 256×256 birim). R çimen, G toprak, B kar; 128 = etkisiz.
ground.gdshader dünya konumuna göre okuyup zemin rengini bununla çarpar. Çalıştır: python tools/zemin_ayrinti.py <cayir.png>"""
import sys, os
import numpy as np
from PIL import Image
from scipy import ndimage as nd
N = 1024; rng = np.random.default_rng(4)
def pn(beta, ax=1.0, ay=1.0):
    """tekrarlanabilir (sarmalı) kesirli gürültü"""
    f = np.fft.fft2(rng.standard_normal((N, N))); fy, fx = np.meshgrid(np.fft.fftfreq(N) * N * ay, np.fft.fftfreq(N) * N * ax, indexing='ij')
    r = np.hypot(fx, fy); r[0, 0] = 1; z = np.real(np.fft.ifft2(f / r ** beta)); return (z - z.mean()) / z.std()
def G(a, s): return nd.gaussian_filter(a, s, mode='wrap')
def norm(a, amp, hp=60): a = a - G(a, hp); return np.clip(.5 + a / a.std() * amp, 0, 1)
def shade(h, k): gy = (np.roll(h, 1, 0) - np.roll(h, -1, 0)); gx = (np.roll(h, 1, 1) - np.roll(h, -1, 1)); return -(gx * .6 + gy) * k
im = np.asarray(Image.open(sys.argv[1]).convert('RGB').resize((N, N), Image.LANCZOS)).astype(np.float32) / 255
g = norm(np.log(im.mean(-1) + .04), .115)
# toprak: pütürlü yüzey + çakıllar (izometrik basık)
h = pn(1.35, 1, .55) * .8; peb = np.zeros((N, N)); hi = np.zeros((N, N))
for _ in range(900):
    r = rng.uniform(2, 5.5) if rng.random() > .08 else rng.uniform(6, 10); cx, cy = rng.random(2) * N; R = int(r * 1.6) + 2
    yy, xx = np.mgrid[-R:R + 1, -R:R + 1]; a = rng.random() * 3; u = xx * np.cos(a) + yy * 1.7 * np.sin(a); v = -xx * np.sin(a) + yy * 1.7 * np.cos(a)
    d = np.clip(1 - (u / r) ** 2 - (v / (r * .75)) ** 2, 0, 1) ** .5; iy = (yy + int(cy)) % N; ix = (xx + int(cx)) % N
    m = d > 0; peb[iy, ix] = np.maximum(peb[iy, ix], d * r); hi[iy, ix] = np.where(m, rng.uniform(.4, 1.5) - yy / r * .9, hi[iy, ix])
sh = np.roll(np.roll((peb > 0).astype(float), 3, 0), 2, 1) * (peb <= 0)
d = norm(shade(G(h, 1), 3) + h * .25, .07) + G(hi, .6) * .13 - G(sh, 1) * .16
# kar: yumuşak rüzgâr dalgası + ince parıltı
s = norm(shade(G(pn(2.1, .8, 1.6), 3), 9), .05, 120) + pn(.4) * .012 + (rng.random((N, N)) > .9985) * .2
out = np.stack([g, np.clip(d, 0, 1), np.clip(s, 0, 1)], -1)
Image.fromarray((out * 255 + .5).astype(np.uint8), 'RGB').save(os.path.join(os.path.dirname(os.path.abspath(__file__)), '../godot/assets/ground/detay.png'), optimize=True)
