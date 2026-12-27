"""Başlık yazı tipi: Skranji (OFL) + eksik Türkçe (Ğ ğ İ Ş ş) ve Lehçe harfler. Çalıştır: python3 baslik_yazi.py <Skranji-*.ttf> <çıktı.ttf> [nokta kaydırma; tools/blender/baslik_kalin.ttf için 75]
OFL gereği ad değiştirildi ("Ocak Baslik"); lisans godot/assets/yazi/OFL.txt içinde."""
import sys
from fontTools.ttLib import TTFont
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.pens.transformPen import TransformPen
from fontTools.pens.boundsPen import BoundsPen
from fontTools.pens.recordingPen import DecomposingRecordingPen
from fontTools import subset

f = TTFont(sys.argv[1]); gs = f.getGlyphSet(); cm = f.getBestCmap(); gl = f['glyf']; hm = f['hmtx']

def kutu(g):
    b = BoundsPen(gs); gs[g].draw(b); return b.bounds

def konturlar(g):
    p = DecomposingRecordingPen(gs); gs[g].draw(p); out = []; cur = []
    for op, a in p.value:
        cur.append((op, a))
        if op in ('closePath', 'endPath'): out.append(cur); cur = []
    return out

def cbox(k):
    pts = [q for op, a in k for q in a if q]
    return min(q[0] for q in pts), min(q[1] for q in pts), max(q[0] for q in pts), max(q[1] for q in pts)

def ekle(ad, kod, taban, isaret, dx=0, dy=0, olcek=1.0):
    pen = TTGlyphPen(gs)
    for k in konturlar(taban):
        for op, a in k: getattr(pen, op)(*a)
    for k in isaret:
        t = TransformPen(pen, (olcek, 0, 0, olcek, dx, dy))
        for op, a in k: getattr(t, op)(*a)
    g = pen.glyph(); f.setGlyphOrder(f.getGlyphOrder() + [ad]) if ad not in f.getGlyphOrder() else None
    gl[ad] = g; hm[ad] = hm[taban]; g.recalcBounds(gl); hm[ad] = (hm[taban][0], g.xMin)
    for t in f['cmap'].tables:
        if t.isUnicode(): t.cmap[kod] = ad

def orta(b): return (b[0] + b[2]) / 2
# noktalar: i'nin noktası; çengel: ç'nin c'den farkı; kısalık: hazır "breve" yoksa yay çizilir
nokta = [k for k in konturlar(cm[ord('i')]) if cbox(k)[1] > kutu(cm[ord('x')])[3]]
if not nokta: nokta = [k for k in konturlar(cm[ord('ö')]) if cbox(k)[1] > kutu(cm[ord('o')])[3] * .98][:1]
nb = cbox(nokta[0])
def cengel(c, buyuk):
    a = konturlar(cm[ord(c)]); return [min(a, key=lambda k: cbox(k)[1])] if len(a) > 1 else None
I = kutu(cm[ord('I')]); g = kutu(cm[ord('g')]); G = kutu(cm[ord('G')]); s = kutu(cm[ord('s')]); Sb = kutu(cm[ord('S')]); xh = kutu(cm[ord('x')])[3]
umb = [cbox(k)[1] for k in konturlar(cm[ord('Ö')])]; ubos = max(umb) - G[3]
ubos = ubos if 0 < ubos < 300 else 60
ekle('Idotaccent', 0x130, cm[ord('I')], nokta[:1], orta(I) - orta(nb), I[3] + ubos - nb[1])
em = f['head'].unitsPerEm
def yay(w, h, kal):
    # yontma havasında, uçları kalın kâse
    return [[('moveTo', ((-w / 2, h),)), ('lineTo', ((-w / 2 + kal, h * 1.04),)), ('qCurveTo', ((-w / 4, kal * .95), (0, kal), (w / 4, kal * .95), (w / 2 - kal, h * .98))), ('lineTo', ((w / 2, h * 1.02),)), ('qCurveTo', ((w * .36, 0), (0, -kal * .1), (-w * .36, 0), (-w / 2, h))), ('closePath', ())]]
kal = (nb[2] - nb[0]) * .5
ekle('gbreve', 0x11F, cm[ord('g')], yay((g[2] - g[0]) * .66, em * .14, kal), orta(g), g[3] + ubos)
ekle('Gbreve', 0x11E, cm[ord('G')], yay((G[2] - G[0]) * .56, em * .14, kal), orta(G), G[3] + ubos)
ced = cm.get(0xB8)
for ad, kod, tab, b, c in (('scedilla', 0x15F, 's', s, 'ç'), ('Scedilla', 0x15E, 'S', Sb, 'Ç')):
    ks = cengel(c, False) if ced is None else konturlar(ced)
    cb = [min(cbox(k)[0] for k in ks), min(cbox(k)[1] for k in ks), max(cbox(k)[2] for k in ks), max(cbox(k)[3] for k in ks)]
    hedef = kutu(cm[ord(c)])[1]
    ekle(ad, kod, cm[ord(tab)], ks, orta(b) - orta(cb), hedef - cb[1])
# Lehçe: keskin (é'nin e'den farkı), nokta, kuyruk (çengelin aynası)
def isaret(harf):
    a = konturlar(cm[ord(harf)]); return [max(a, key=lambda k: cbox(k)[1])]
def ust(kod, taban, ks):
    cb = cbox(ks[0]); b = kutu(cm[ord(taban)])
    ekle('u%04X' % kod, kod, cm[ord(taban)], ks, orta(b) - orta(cb), b[3] + ubos - cb[1])
kes, KES = isaret('é'), isaret('É')
for h, t in zip('ćśź', 'csz'): ust(ord(h), t, kes)
for h, t in zip('ĆŚŹ', 'CSZ'): ust(ord(h), t, KES)
ust(ord('ż'), 'z', nokta[:1]); ust(ord('Ż'), 'Z', nokta[:1])
def ters(kod, taban):   # ¿ ¡: Skranji'de düz duruyor, yarım tur çevrilir
    b = kutu(cm[ord(taban)]); pen = TTGlyphPen(gs); t = TransformPen(pen, (-1, 0, 0, -1, b[0] + b[2], b[1] + b[3] - em * .16))
    for k in konturlar(cm[ord(taban)]):
        for op, a in k: getattr(t, op)(*a)
    ad = 'u%04X' % kod; g = pen.glyph(); f.setGlyphOrder(f.getGlyphOrder() + [ad]); gl[ad] = g; g.recalcBounds(gl); hm[ad] = (hm[cm[ord(taban)]][0], g.xMin)
    for t in f['cmap'].tables:
        if t.isUnicode(): t.cmap[kod] = ad
ters(0xBF, '?'); ters(0xA1, '!')
def kuyruk(w, h):
    return [('moveTo', ((w * .2, h * .12),)), ('qCurveTo', ((-w * .55, -h * .35), (-w * .35, -h), (w * .5, -h * .88))), ('lineTo', ((w * .44, -h * .62),)), ('qCurveTo', ((w * .02, -h * .66), (0, -h * .35), (w * .52, h * .12))), ('closePath', ())]
for h, t in zip('ąęĄĘ', 'aeAE'):
    b = kutu(cm[ord(t)]); ekle('u%04X' % ord(h), ord(h), cm[ord(t)], [kuyruk(em * .2, em * .19)], b[2] - em * .14 if t != 'e' else orta(b) + em * .06, b[1])
if len(sys.argv) > 3:   # taş harfler (kalın): kabartma noktayı gövdeye yapıştırmasın, i ve j noktası yukarı alınır
    for c in 'ij':
        G = gl[cm[ord(c)]]; s = 0; en = [min(q[1] for q in G.coordinates[a:b + 1]) for a, b in zip([0] + [e + 1 for e in G.endPtsOfContours[:-1]], G.endPtsOfContours)]
        k = en.index(max(en)); a = 0 if k == 0 else G.endPtsOfContours[k - 1] + 1
        for q in range(a, G.endPtsOfContours[k] + 1): G.coordinates[q] = (G.coordinates[q][0], G.coordinates[q][1] + int(sys.argv[3]))
        G.recalcBounds(gl)
f['maxp'].numGlyphs = len(f.getGlyphOrder())
for n in f['name'].names:
    if n.nameID in (1, 3, 4, 6, 16): n.string = 'OcakBaslik' if n.nameID == 6 else 'Ocak Baslik'
o = subset.Options(); o.name_IDs = ['*']; o.layout_features = ['kern']; o.notdef_outline = True
sb = subset.Subsetter(o); sb.populate(unicodes=list(range(32, 127)) + [ord(c) for c in 'çğıöşüÇĞİÖŞÜâîû·…–—’‘“”×›‹%°•' + 'äßÄéèêëàïôùœÉÈÊËÀÂÎÏÔÙÛŒáíóúñ¿¡ÁÍÓÚÑãõÃÕìòÌÒąćęłńśźżĄĆĘŁŃŚŹŻ'])
sb.subset(f); f.save(sys.argv[2])
