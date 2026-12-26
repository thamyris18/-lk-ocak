import re,glob,os,json,collections,sys
sys.path.insert(0,'/tmp/olc/dil'); from cikar import parca,goster,K
def argum(b,src_after):
    m=re.match(r'\s*\)?\s*%\s*',src_after)
    if not m: return None
    s=src_after[m.end():]
    if s[:1]=='[':
        d=0;o=[];c='';q=None
        for ch in s:
            if q:
                c+=ch
                if ch==q:q=None
                continue
            if ch in '"': q=ch;c+=ch;continue
            if ch in '([{':
                d+=1
                if d==1: continue
            if ch in ')]}':
                d-=1
                if d==0: break
            if ch==',' and d==1: o.append(c.strip());c='';continue
            c+=ch
        o.append(c.strip()); return o
    m=re.match(r'[\w.\[\]"]+(\([^()]*\))?',s); return [m.group(0)] if m else ['?']
def tara():
    top=collections.OrderedDict()
    for f in sorted(glob.glob(K+'*.gd')):
        src=open(f,encoding='utf-8').read(); ad=os.path.basename(f)
        # konumla birlikte
        i=0;n=len(src);ln=1
        while i<n:
            c=src[i]
            if c=='\n': ln+=1;i+=1;continue
            if c=='#':
                while i<n and src[i]!='\n': i+=1
                continue
            if c in '"\'':
                uc=src[i:i+3]==c*3;q=c*3 if uc else c;j=i+len(q);l0=ln;b=''
                while j<n and src[j:j+len(q)]!=q:
                    if src[j]=='\\': b+=src[j:j+2];j+=2;continue
                    if src[j]=='\n': ln+=1
                    b+=src[j];j+=1
                j+=len(q); o=src[i-1] if i else ''
                t=re.sub(r'\\u([0-9a-fA-F]{4})',lambda m:chr(int(m.group(1),16)),b).replace('\\n','\n').replace('\\"','"').replace("\\t",'\t').replace("\\'","'").replace('\\\\','\\')
                if o not in '&^$' and goster(t,src[max(0,i-60):i],src[j:j+40]):
                    yaz=re.search(r'%[-+0-9.]*[sdf]',t)
                    e=top.setdefault(t,{'y':[],'a':None}); e['y'].append(f'{ad}:{l0}')
                    if yaz and not e['a']: e['a']=argum(t,src[j:j+400])
                i=j;continue
            i+=1
    return top
if __name__=='__main__':
    t=tara(); json.dump(t,open('/tmp/olc/dil/liste.json','w'),ensure_ascii=False,indent=0)
    print(len(t),sum(1 for e in t.values() if e['a']),sum(1 for s,e in t.items() if re.search(r'%[-+0-9.]*[sdf]',s) and not e['a']))
    print([ (s,e['y'][0]) for s,e in t.items() if re.search(r'%[-+0-9.]*[sdf]',s) and not e['a']][:60])
