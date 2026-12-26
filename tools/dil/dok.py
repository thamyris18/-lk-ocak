import json,re
t=json.load(open('liste.json'))
src=open('/home/user/-lk-ocak/godot/scripts/kisi.gd').read()
adlar=set()
for v in ('M','F'):
    m=re.search(r'const %s := \[(.*?)\]'%v,src,re.S); adlar|=set(re.findall(r'"([^"]+)"',m.group(1)))
json.dump(sorted(adlar),open('adlar.json','w'),ensure_ascii=False)
out=[];i=0;ids={}
cak=[]
for s,e in t.items():
    if s in adlar and all(y.startswith('kisi') for y in e['y']): continue
    if s in adlar: cak.append((s,e['y']))
    k=[0]
    def f(m):
        k[0]+=1; return '{%d}'%k[0]
    g=re.sub(r'%[-+0-9.]*[sdf]',f,s).replace('%%','%')
    a=[re.sub(r'\s+',' ',x)[:34] for x in (e['a'] or [])]
    ids[i]=s
    out.append(f"{i}|{g}".replace('\n','\\n')+(('  «'+'; '.join(a)+'»') if a else ''))
    i+=1
json.dump(ids,open('ids.json','w'),ensure_ascii=False,indent=0)
f=None;son='';L=[]
for i,s in ids.items():
    d=t[s]['y'][0].split(':')[0]
    if d!=son: L.append('== '+d); son=d
    L.append(out[int(i)] if False else out[i])
open('kaynak.txt','w').write('\n'.join(L)); print(len(out),sum(map(len,L)),cak)
