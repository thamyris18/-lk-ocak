# bütün yazı parçalarını sırasıyla çıkarır: dosya:satır TAB yazı
import re,glob,os,json,collections
K='/home/user/-lk-ocak/godot/scripts/'
def parca(src):
    i=0;n=len(src);ln=1
    while i<n:
        c=src[i]
        if c=='\n': ln+=1;i+=1
        elif c=='#':
            while i<n and src[i]!='\n': i+=1
        elif c in '"\'':
            onceki=src[i-1] if i else ''
            uc=src[i:i+3]==c*3; q=c*3 if uc else c; j=i+len(q); l0=ln; b=''
            while j<n and src[j:j+len(q)]!=q:
                if src[j]=='\\': b+=src[j:j+2]; j+=2; continue
                if src[j]=='\n': ln+=1
                b+=src[j]; j+=1
            j+=len(q)
            if onceki not in '&^$' : yield l0,b.replace('\\n','\n').replace('\\"','"').replace("\\t",'\t').replace("\\'","'"),src[max(0,i-60):i],src[j:j+40]
            i=j
        else: i+=1
def goster(s,once,son):
    if not re.search(r'[A-Za-zçğıöşüÇĞİÖŞÜ]',s): return False
    if re.search(r'(preload|load|has_method|call|get_node|print|printerr|push_error|push_warning|get_environment|has_meta|get_meta|set_meta|has_feature|eval|add_theme_\w+|get_theme_\w+|has_theme\w*)\($',once.rstrip()): return False
    if s.startswith(('res://','user://','http')): return False
    if re.search(r'[çğıöşüÇĞİÖŞÜ]',s): return True
    t=re.sub(r'%[-+0-9.]*[sdfx%]','',s)
    if re.search(r'[a-zA-Z]',t)is None: return False
    if ' ' in s.strip() and re.search('[a-z]{2}',t): return True
    if re.match(r'^[A-ZÇĞİÖŞÜ][a-zçğıöşü]{1,}[.!?…]?$',s): return True
    return False
if __name__=='__main__':
    top=collections.OrderedDict(); bak={}
    for f in sorted(glob.glob(K+'*.gd')):
        for ln,s,a,b in parca(open(f,encoding='utf-8').read()):
            if goster(s,a,b): top.setdefault(s,[]).append(f'{os.path.basename(f)}:{ln}')
            elif re.search('[a-z]{3}',s): bak.setdefault(s,f'{os.path.basename(f)}:{ln}')
    json.dump(top,open('/tmp/olc/dil/ham.json','w'),ensure_ascii=False,indent=0)
    json.dump(bak,open('/tmp/olc/dil/disi.json','w'),ensure_ascii=False,indent=0)
    print(len(top),sum(len(s.split()) for s in top),sum(len(s) for s in top)); c=collections.Counter(v[0].split(':')[0] for v in top.values()); print(c.most_common(50))
