import json,re,sys,os
sys.argv[1]=os.path.abspath(sys.argv[1]); os.chdir(os.path.dirname(os.path.abspath(__file__)))
ids=json.load(open('ids.json')); var={v:k for k,v in ids.items()}
n=max(map(int,ids))+1; src=[];en=[]
for l in open(sys.argv[1],encoding='utf8'):
    a,b=l.rstrip('\n').split('|',1)
    a2=a.replace('\\n','\n')
    if a2 in var: continue
    ids[str(n)]=a2; var[a2]=str(n)
    k=[0]
    def f(m): k[0]+=1; return '{%d}'%k[0]
    src.append(f'{n}|'+re.sub('%[ds]',f,a)); k[0]=0
    en.append(f'{n}|'+b); n+=1
json.dump(ids,open('ids.json','w'),ensure_ascii=False,indent=0)
if src:
    open('kaynak.txt','a',encoding='utf8').write('\n'.join(src)+'\n'); open('en/8.txt','a',encoding='utf8').write('\n'.join(en)+'\n')
print(len(src),'eklendi, son',n-1)
