#!/usr/bin/env python3
"""Dillerin yazı tipleri: çeviride geçen harfler kadar küçültülür -> godot/assets/yazi/<dil>.woff2
Çalıştır: python3 yazi.py <klasör>  (klasörde sc.woff2 jp.woff2 kr.woff2 ar.woff2 underdog.woff2: Noto Sans 500 ve Underdog, hepsi OFL; npm @fontsource)
Çeviri değişince yeniden koş: yeni bir harf yoksa kutu çıkar."""
import sys, glob, os, re
from fontTools.ttLib import TTFont
from fontTools import subset
K = os.path.dirname(os.path.abspath(__file__)); H = K + '/../../godot/assets/yazi/'
EK = '。、，．！？：；「」『』（）“”‘’…・ー～·›•×％'
def harf(d):
    s = set()
    for f in glob.glob(f'{K}/{d}/*.txt'):
        for l in open(f, encoding='utf8'): s |= set(l.split('|', 1)[-1])
    for f in glob.glob(f'{K}/../magaza/{d}.txt'): s |= set(open(f, encoding='utf8').read())
    return s
ALAN = {'zh': 'sc', 'ja': 'jp', 'ko': 'kr', 'ar': 'ar', 'ru': 'underdog'}
AD = {'zh': '中文', 'ja': '日本語', 'ko': '한국어', 'ar': 'العربية', 'ru': 'Русский'}
def yap(kaynak, h, cikti):
    f = TTFont(kaynak); o = subset.Options(); o.flavor = 'woff2'; o.layout_features = ['*'] if 'ar' in kaynak else ['kern', 'ccmp', 'locl', 'mark', 'mkmk']
    o.hinting = False; o.notdef_outline = True; o.name_IDs = [0, 1, 2, 13, 14]
    s = subset.Subsetter(o); s.populate(unicodes=h); s.subset(f)
    for n in f['name'].names:   # OFL: değiştirilen yazı tipi asıl adını taşıyamaz
        if n.nameID in (1, 3, 4, 6, 16): n.string = 'OcakYazi'
    u = f['head'].unitsPerEm   # satır yüksekliği Latin yazısıyla aynı kalsın (motor en yüksek yazı tipine göre açıyor)
    f['hhea'].ascent = f['OS/2'].sTypoAscender = f['OS/2'].usWinAscent = round(1.069 * u); f['hhea'].descent = f['OS/2'].sTypoDescender = -round(.293 * u); f['OS/2'].usWinDescent = round(.293 * u); f['hhea'].lineGap = f['OS/2'].sTypoLineGap = 0
    f.flavor = 'woff2'; f.save(cikti)
    return len(f.getBestCmap()), os.path.getsize(cikti)
for d, k in ALAN.items():
    h = {ord(c) for c in harf(d) | set(AD[d]) if ord(c) > 0x2FF and (d != 'ru' or 0x400 <= ord(c) < 0x530)}
    if len(h) < 40: continue
    if d in ('zh', 'ja'): h |= {ord(c) for c in EK}
    if d == 'ar': h |= set(range(0x621, 0x653)) | set(range(0x660, 0x66A)) | {0x60C, 0x61B, 0x61F, 0x66A}
    var = set(TTFont(f'{sys.argv[1]}/{k}.woff2').getBestCmap())
    print(d, yap(f'{sys.argv[1]}/{k}.woff2', h, H + d + '.woff2'), 'yazı tipinde yok:', ''.join(chr(c) for c in sorted(h - var))[:60])
