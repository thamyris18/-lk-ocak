import re,json,sys,glob
d=sys.argv[1]
src={}
for l in open('kaynak.txt',encoding='utf8'):
    l=l.rstrip('\n')
    m=re.match(r'(\d+)\|(.*)$',l)
    if m:
        t=m.group(2); t=re.sub(r'  «.*$','',t); src[int(m.group(1))]=t
EN={}
for f in glob.glob('en/*.txt'):
    for l in open(f,encoding='utf8'):
        m=re.match(r'(\d+)\|(.*)$',l.rstrip('\n'))
        if m: EN[int(m.group(1))]=m.group(2)
out={}
for f in sorted(glob.glob(d+'/*.txt')):
    for n,l in enumerate(open(f,encoding='utf8')):
        l=l.rstrip('\n')
        if not l: continue
        m=re.match(r'(\d+)\|(.*)$',l)
        if not m: print('BOZUK',f,n+1,l[:60]);continue
        i=int(m.group(1))
        if i in out: print('ÇİFT',i)
        out[i]=m.group(2)
S=lambda t:sorted(set(re.findall(r'\{(\w+)',t)))
for i,t in src.items():
    if i not in out:
        if EN.get(i)!='-': print('YOK',i,t[:50])
        continue
    if '◄' in out[i]: print('YUVA',i,'ipucu kalmış')
    o=out[i]
    if o=='-' :continue
    if S(t)!=S(o): print('YUVA',i,t[:80],'=>',o[:80])
    if (t[:1]==' ')!=(o[:1]==' ') or (t[-1:]==' ')!=(o[-1:]==' '): print('BOŞLUK',i,repr(t[:50]),repr(o[:50]))
    if t.count('\\n')!=o.count('\\n'): print('SATIR',i,t[:50],o[:50])
print(len(src),len(out))
