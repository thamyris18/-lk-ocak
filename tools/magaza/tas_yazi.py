"""tas_yazi.py <yazı tipi> <metin> <çıktı.ttf> [harf arası, em binde] : metni dizer (Arapça bitişir), tek harf ("A") olarak yazı tipine koyar.
Blender'ın metin nesnesi harf birleştirmeyi bilmez; bu yazı tipiyle LOGO=A yazınca bütün başlık tek parça çıkar."""
import sys, uharfbuzz as hb, pathops
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.cu2quPen import Cu2QuPen
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.pens.transformPen import TransformPen
from fontTools.ttLib import TTFont
y, t, c = sys.argv[1:4]; ara = int(sys.argv[4]) if len(sys.argv) > 4 else 0
f = TTFont(y); gs = f.getGlyphSet(); em = f['head'].unitsPerEm; ad = f.getGlyphOrder(); k = 1000 / em
F = hb.Font(hb.Face(hb.Blob.from_file_path(y))); b = hb.Buffer(); b.add_str(t); b.guess_segment_properties(); hb.shape(F, b, {'kern': True, 'palt': True})
p = pathops.Path(); x = 0
for i, q in zip(b.glyph_infos, b.glyph_positions):
    gs[ad[i.codepoint]].draw(TransformPen(p.getPen(glyphSet=gs), (k, 0, 0, k, (x + q.x_offset) * k, q.y_offset * k))); x += q.x_advance + (ara * em / 1000 if q.x_advance else 0)
p.simplify(fix_winding=True, keep_starting_points=False)
pen = TTGlyphPen(None); p.draw(Cu2QuPen(pen, 1.0, reverse_direction=False)); g = pen.glyph(); bos = TTGlyphPen(None).glyph()
fb = FontBuilder(1000, isTTF=True); fb.setupGlyphOrder(['.notdef', 'A']); fb.setupCharacterMap({65: 'A'}); fb.setupGlyf({'.notdef': bos, 'A': g})
fb.setupHorizontalMetrics({'.notdef': (500, 0), 'A': (round(x * k), 0)}); fb.setupHorizontalHeader(ascent=900, descent=-200); fb.setupNameTable({'familyName': 'Tas', 'styleName': 'R'}); fb.setupOS2(); fb.setupPost(); fb.save(c)
