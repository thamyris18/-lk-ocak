"""Taş logonun koyu kenarını ve gölgesini ekler. python3 tools/logo.py <blender klasörü>  (önce yapilar.py logo)"""
import os, sys, numpy as np
from PIL import Image, ImageFilter
im = Image.open(f'{sys.argv[1]}/logo.png').convert('RGBA'); P = 26
b = Image.new('RGBA', (im.width + 2 * P, im.height + 2 * P)); b.paste(im, (P, P)); a = b.getchannel('A')
kenar = a.filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.GaussianBlur(1.5))
g = Image.new('L', b.size); g.paste(a.filter(ImageFilter.MaxFilter(9)), (0, 7)); g = g.filter(ImageFilter.GaussianBlur(9)).point(lambda v: int(v * .75))
o = Image.new('RGBA', b.size, (24, 13, 7, 0)); o.putalpha(Image.fromarray(np.maximum(np.asarray(kenar), np.asarray(g)))); o.alpha_composite(b)
o.save(sys.argv[2] if len(sys.argv) > 2 else os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'godot', 'assets', 'logo.png'), optimize=True)
