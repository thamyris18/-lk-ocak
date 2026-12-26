#!/usr/bin/env python3
"""Çevirileri oyunun okuduğu dosyalara paketler: tools/dil/<dil>/*.txt -> godot/assets/dil/<dil>.br
Satır sayısı bütün dosyalarda aynıdır; kaynak satırında \\ue0NN sayı yuvası, \\ue1NN yazı yuvasıdır."""
import json, re, glob, os, sys, brotli
K = os.path.dirname(os.path.abspath(__file__)); H = K + '/../../godot/assets/dil/'
def oku(d):
    o = {}
    for f in sorted(glob.glob(f'{K}/{d}/*.txt')):
        for l in open(f, encoding='utf8'):
            m = re.match(r'(\d+)\|(.*)$', l.rstrip('\n'))
            if m: o[int(m.group(1))] = m.group(2)
    return o
def kaynak():
    ids = json.load(open(K + '/ids.json', encoding='utf8')); o = {}; adli = {}
    for i, s in ids.items():
        i = int(i); k = [0]; ad = {}
        def f(m):
            if m.group(0) == '%%': return '%'
            k[0] += 1
            if m.group(0)[0] == '{':
                if m.group(1) in ad: k[0] -= 1; return chr(0xE100 + ad[m.group(1)])
                ad[m.group(1)] = k[0]; return chr(0xE100 + k[0])
            return chr((0xE100 if m.group(0)[-1] == 's' else 0xE000) + k[0])
        o[i] = re.sub(r'%%|%[-+0-9.]*[sdf]|\{([a-z]\w*)\}', f, s).replace('\n', '\\n')
        if ad: adli[i] = ad
    return o, adli
SLOT = re.compile('[\ue000-\ue1ff]')
def cumle(s):
    return re.split(r'(?<=[.!?؟])(?: |\\n)|(?<=[。！？])(?:\\n)?(?=[^\\」』）”])', s)   # Çince ve Japoncada cümle arasında boşluk yok
def bas(s, son):
    return re.sub(r'(?: |\\n)$', '', s[:len(s) - len(son)])
def turet(src, V):
    """Oyun bazı yazıları parça parça gösterir (yalnız ilk cümle, "Ad: " sonrası) ya da ekler (ad + " haraç istiyor").
    Bunların karşılıkları asıl satırdan çıkarılır: [(kaynak, karşılık)]"""
    o = []
    def ekle(k, v, d=0):
        k0 = k; o.append((k, v))
        if d > 2 or '\x01' in v: return
        # baştaki, sondaki noktalama ve boşluk
        m = re.match(r'^((?:\\n|[ :,;.·(+›])*)(.*?)((?:\\n|[ :,;·+›(])*)$', k, re.S); n = re.match(r'^((?:\\n|[ :,;.·(+›])*)(.*?)((?:\\n|[ :,;·+›(])*)$', v, re.S)
        if m.group(1) + m.group(3) and m.group(1) == n.group(1) and m.group(3) == n.group(3) and len(m.group(2)) > 1:
            c, e = m.group(2), n.group(2)
            if '(' in m.group(1) and c.endswith(')') and e.endswith(')'): c, e = c[:-1], e[:-1]
            ekle(c, e, d + 1)
        # "Evler: %d kişinin evi var"
        if ': ' in k and ': ' in v:
            a, b = k.split(': ', 1); c, e = v.split(': ', 1)
            if b and e and not SLOT.search(a) and '{' not in c and len(a) < 40 and '. ' not in a:
                ekle(a, c, 3); ekle(b, e, d + 1)
        a, c = cumle(k), cumle(v)
        if len(a) > 1 and len(a) == len(c):
            for x, y in zip(a, c):
                if x and y: ekle(x, y, 3)
            for i in range(2, len(a)):
                ekle(bas(k, a[-1]), bas(v, c[-1]), 3); break
    for k, v in zip(src, V):
        if v == '': continue
        q = []; o, eski = q, o
        ekle(k, v)
        o = eski; o += q[1:]
        if len(k.strip()) > 2:
            if k[0] in ' :,;' : o.append((chr(0xE15A) + k, '{90}' + v))
            if k[-1] == ' ': o.append((k + chr(0xE15B), v + '{91}'))
    # yuvası karşılığında olmayan ya da fazla olan atılır
    r = []
    for k, v in o:
        a = {ord(c) & 0xFF for c in SLOT.findall(k)}; b = {int(x) for x in re.findall(r'\{(\d+)', v)}
        if b <= a and re.search('[a-zçğıöşü]', k, re.I): r.append((k, v))
    return r
def yaz(ad, L):
    b = brotli.compress('\n'.join(L).encode(), quality=11, lgwin=22)
    open(H + ad + '.br', 'wb').write(b); return len(b)
if __name__ == '__main__':
    os.makedirs(H, exist_ok=True)
    src, adli = kaynak(); I = sorted(src); S = [src[i] for i in I]; var = set(S); E = []; D = {}
    for d in sorted(x for x in os.listdir(K) if os.path.isdir(K + '/' + x) and x != '__pycache__'):
        t = oku(d); L = []; yok = 0
        if len(t) < len(I) * .95: print(d, 'daha bitmedi', len(t)); continue
        for i in I:
            s = t.get(i, '-')
            if i not in t: yok += 1
            for a, n in adli.get(i, {}).items(): s = s.replace('{%s}' % a, '{%d}' % n)
            L.append('' if s == '-' else s)
        ek = {}
        for k, v in turet(S, L):
            if k in var: continue
            if k not in ek: ek[k] = v
        D[d] = (L, ek); print(d, 'eksik', yok, 'türetilen', len(ek))
    # türetilen kaynaklar bütün dillerin birleşimidir, karşılığı olmayan boş kalır
    for L, ek in D.values():
        for k in ek:
            if k not in var: var.add(k); E.append(k)
    print('tr', len(S) + len(E), yaz('tr', S + E))
    for d, (L, ek) in D.items(): print(d, yaz(d, L + [ek.get(k, '') for k in E]))
