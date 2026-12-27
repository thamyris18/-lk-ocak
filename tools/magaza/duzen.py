# [DIL=en] duzen.py [no…]: mağaza vitrini düzeni (1920x1080). Dilin taşları t_<dil>/, oyun ekranları s_<dil>/ klasöründe
import sys, os, numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageEnhance
from diller import B, YAZI
V='/tmp/olc/vit/'; F='/home/user/-lk-ocak/godot/assets/yazi/baslik.ttf'
L={1:('s/kur.png','Altı kişi, bir ateş ve yaklaşan ilk kış'),
   2:('tel:bh:gun','Kulübeler, tarlalar, ustalar ve yeni doğanlar'),
   3:('s/av.png','Mamutların dolaştığı yabanda avın peşine düş'),
   4:('s/kis.png','Odununu yar, ambarını doldur, ateşi söndürme'),
   5:('tel:ag:aksam','Beş çağ boyunca yeni buluşlar öğren'),
   6:('s/savun.png','Akıncılara karşı köyünün başında dur'),
   7:('tel:hik:aksam','Seçimlerine göre değişen hikâyeler'),
   8:('s/buyuk.png','Küçük bir ateşten koca bir köye')}
D=os.environ.get('DIL','tr'); EK='' if D=='tr' else '_'+D
if D in YAZI: F=os.environ.get('YM','/tmp/olc/yazi_m')+'/'+YAZI[D]
ARAP={'direction':'rtl','language':'ar'} if D=='ar' else {}
if D!='tr': L={n:(k,B[D][1][n-1]) for n,(k,_) in L.items()}
def ac(p): return Image.open(p).convert('RGB')
def yaz(im,t,y,b=50):
    b=round(b*{'ar':1.3,'zh':1.12,'ko':1.12,'ja':1.05}.get(D,1))      # küçük görünen alfabeler
    f=ImageFont.truetype(F,b); w=f.getlength(t,**ARAP)
    if w>1640: b=int(b*1640/w); f=ImageFont.truetype(F,b); w=f.getlength(t,**ARAP)      # uzun dillerde küçülür
    y+={'ar':46}.get(D,54)-f.getmetrics()[0] if D in YAZI else 0
    g=Image.new('L',im.size); d=ImageDraw.Draw(g); x=(1920-w)/2
    d.text((x,y+4),t,font=f,fill=255,stroke_width=5,**ARAP); g=g.filter(ImageFilter.GaussianBlur(5)).point(lambda v:min(255,int(v*1.5)))
    im.paste((22,12,7),(0,0),g); ImageDraw.Draw(im).text((x,y),t,font=f,fill=(255,236,200),stroke_width=2,stroke_fill=(44,24,12),**ARAP)
def telefon(im,ek,W=1310):
    kal=20; iw=W-2*kal; ih=round(iw*9/16); H=ih+2*kal; x,y=(1920-W)//2,1080-H-28; S=3
    def m(w,h,r):
        q=Image.new('L',(w*S,h*S)); ImageDraw.Draw(q).rounded_rectangle((0,0,w*S-1,h*S-1),r*S,fill=255); return q.resize((w,h),Image.LANCZOS)
    g=Image.new('L',im.size); g.paste(m(W,H,64),(x,y+22)); g=g.filter(ImageFilter.GaussianBlur(26)).point(lambda v:int(v*.75)); im.paste((10,6,4),(0,0),g)
    im.paste((104,92,82),(x-3,y-3),m(W+6,H+6,67)); im.paste((16,13,12),(x,y),m(W,H,64)); im.paste(ek.resize((iw,ih),Image.LANCZOS),(x+kal,y+kal),m(iw,ih,46)); return y
for n in map(int,sys.argv[1:] or L):
    k,alt=L[n]
    try:
        if k.startswith('tel:'):
            _,e,b=k.split(':'); p=V+f's{EK}/{e}.png'; p=p if os.path.exists(p) else f'/tmp/olc/tam/mags/{e}.png'
            z=V+f'm/{b}_v.png'; im=ac(z).filter(ImageFilter.GaussianBlur(5)); im=ImageEnhance.Brightness(im).enhance(.82); ek=ac(p); ek=ek.crop({'hik':(310,175,1610,906),'ag':(0,0,1250,703)}.get(e,(0,0,1920,1080)))
        else: im=ac(V+k); ek=None
        t=Image.open(V+f't{EK}/{n}.png').convert('RGBA')
    except FileNotFoundError as h: print('eksik',n,h.filename); continue
    a=np.asarray(im).astype(float); yy=np.arange(1080)[:,None,None]; a*=1-.34*np.clip(1-yy/360,0,1)**.8; im=Image.fromarray(a.astype('uint8'))
    if n==4:      # kar: uzak, orta, yakın taneler
        r=np.random.default_rng(4)
        for adet,b0,b1,al,bl in ((520,1.2,2.4,.75,.6),(230,2.6,4.4,.85,1.0),(46,6,10,.6,2.6)):
            g=Image.new('L',im.size); d=ImageDraw.Draw(g)
            for _ in range(adet):
                x,y,b=r.random()*1920,r.random()*1080,r.uniform(b0,b1); d.ellipse((x-b,y-b,x+b,y+b),fill=int(255*al))
            im.paste((250,252,255),(0,0),g.filter(ImageFilter.GaussianBlur(bl)))
    if ek: telefon(im,ek)
    o=min(1180/t.width,(168 if ek else 215)/ (t.height)*1.0); o=min(.95,max(o,.84)) if not ek else o
    if D not in ('tr','en'): o=min((1400 if ek else 1500)/t.width,(180 if ek else 225)/t.height)
    t=t.resize((round(t.width*o),round(t.height*o)),Image.LANCZOS); y=10 if ek else 34
    im.paste(t,((1920-t.width)//2,y),t); yaz(im,alt,y+t.height-(6 if ek else 16),44 if ek else 54)
    im.save(V+f'son{EK}/{n}.jpg',quality=93,subsampling=0); print(n,'tamam')
