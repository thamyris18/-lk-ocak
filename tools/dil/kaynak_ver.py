"""Çevirmene verilecek kaynak: <klasör>/1.txt…8.txt, satır başı "id|İngilizce   ◄ipuçları" (bkz. CEVIRMEN.md). python3 kaynak_ver.py <klasör>"""
import json, re, sys, os
import paketle as p
K = p.K; H = sys.argv[1]; os.makedirs(H, exist_ok=True)
ids = json.load(open(K + '/ids.json', encoding='utf8')); kay = {}
for l in open(K + '/kaynak.txt', encoding='utf8'):
    m = re.match(r'(\d+)\|(.*)$', l.rstrip('\n'))
    if m: kay[int(m[1])] = m[2]
for n in range(1, 9):
    o = []
    for l in open(f'{K}/en/{n}.txt', encoding='utf8'):
        m = re.match(r'(\d+)\|(.*)$', l.rstrip('\n'))
        if not m or m[2] == '-': continue
        i = int(m[1]); t = ids[str(i)]; ek = ''
        sl = [x for x in re.findall(r'%%|%[-+0-9.]*[sdf]|\{[a-z]\w*\}', t) if x != '%%']
        num = [str(k + 1) for k, x in enumerate(sl) if x[-1] in 'df']
        tr = re.sub(r'  «.*$', '', kay.get(i, '')); c = re.search(r'  «(.*)»$', kay.get(i, ''))
        if len(tr) <= 26: ek += ' TR:' + tr
        if c and len(sl) > len(num) and len(c[1]) < 90: ek += ' SLOTS:' + c[1]
        if num: ek += ' NUM:' + ','.join(num)
        o.append(f'{i}|{m[2]}' + (f'   ◄{ek.strip()}' if ek else ''))
    open(f'{H}/{n}.txt', 'w', encoding='utf8').write('\n'.join(o) + '\n')
