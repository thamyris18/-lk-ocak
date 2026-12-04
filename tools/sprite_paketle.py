"""Kaynak görselleri (assets/kaynak) keser, arka planı temizler ve assets/atlas.* sprite sayfasını üretir.
Görseller oyundaki boyutun 4 katı çözünürlükte saklanır (kaynak izin verdiği kadar).
Çalıştır: python3 tools/sprite_paketle.py  (numpy, scipy, pillow gerekir)
Sonra atlas.webp base64 olarak index.html içindeki ATLAS_SRC satırına konur."""
import numpy as np, json, base64, io
from PIL import Image
import sys; IMG=sys.argv[1] if len(sys.argv)>1 else 'assets/kaynak/'
def load(n,key=False):
  im=np.array(Image.open(IMG+NAMES[n]+'.webp').convert('RGBA')).astype(float)
  lo,hi=(110,240) if key else (40,190)
  im[:,:,3]=np.clip((im[:,:,3]-lo)/(hi-lo),0,1)*255
  im[:,:,:3]*=(im[:,:,3:]>0)
  return im
NAMES={1: '1-ikonlar', 2: '2-hayvanlar', 3: '3-koyluler', 4: '4-ates-cit', 5: '5-binalar', 6: '6-zemin', 7: '7-doga'}
out={}
def take(name,im,box,scale=None,fit=None,anchor='band',exact=None):
  x0,y0,x1,y1=[int(round(v)) for v in box]
  c=im[y0:y1,x0:x1]
  a=c[:,:,3]>30
  if not a.any(): print('empty',name);return
  ys=np.where(a.any(1))[0];xs=np.where(a.any(0))[0]
  c=c[ys[0]:ys[-1]+1,xs[0]:xs[-1]+1];a=a[ys[0]:ys[-1]+1,xs[0]:xs[-1]+1]
  h,w=a.shape
  K=4
  if exact: tw,th=exact;Ks=K
  else:
    if fit: scale=min(fit/w,fit/h)/K
    Ks=min(K,1/scale)
    tw,th=max(1,round(w*scale*Ks)),max(1,round(h*scale*Ks))
    Ks=tw/(w*scale)
  if anchor=='center': ax,ay=w/2,h/2
  else:
    band=a[int(h*0.88):]
    cols=np.where(band.any(0))[0]
    bw=cols[-1]-cols[0]+1; ax=(cols[0]+cols[-1])/2; ay=h-bw*0.25
  img=Image.fromarray(c.astype(np.uint8),'RGBA').convert('RGBa').resize((tw,th),Image.LANCZOS).convert('RGBA')
  out[name]=(img,ax*tw/w,ay*th/h,Ks)
# 1 icons
im=load(1,True);cw,ch=1125/4,844/3
for k,n in enumerate(['wood','stone','berry','pot','people','happy','wheat','meat','fish','rain','snow','dust']):
  r,c=divmod(k,4);take('ic_'+n,im,(c*cw,r*ch,(c+1)*cw,(r+1)*ch),fit=88,anchor='center')
# 2 animals
im=load(2);rows=['deer_graze','deer_walk','wolf_walk','wolf_run','wolf_atk','wolf_eye']
RB=[0,295,600,835,1036,1290,1536]
for r,n in enumerate(rows):
  for c in range(4):take(f'{n}{c}',im,(c*256,RB[r],(c+1)*256,RB[r+1]),scale=0.13)
# 3 villagers
im=load(3);cw,ch=1402/5,1122/4
names=['walk0','walk1','walk2','walk3','child','build','chop','grind','craft','elder','fish0','fish1','c_wood','c_stone','c_berry','c_meat','c_fish','c_grain','c_pot','hunter']
for k,n in enumerate(names):
  r,c=divmod(k,5);take('v_'+n,im,(c*cw,r*ch,(c+1)*cw,(r+1)*ch),scale=0.135)
# 4 fire + fence
im=load(4)
for c in range(4):take(f'fire{c}',im,(c*443.5,0,(c+1)*443.5,440),scale=0.09)
take('fence_post',im,(130,445,260,887),scale=0.085)
take('fence_a',im,(390,445,830,887),scale=0.085,anchor='center')
take('fence_b',im,(870,445,1315,887),scale=0.085,anchor='center')
# 5 buildings
im=load(5);cw,ch=843/4,818/4
bn=['b_fire','b_hut','b_store','b_lodge','s_fire','s_hut','s_store','s_lodge','b_fish','b_pottery','s_fish','s_pottery','f_empty','f_grow','f_ripe','b_wattle']
for k,n in enumerate(bn):
  r,c=divmod(k,4);take(n,im,(c*cw,r*ch,(c+1)*cw,(r+1)*ch),scale=0.3)
# 6 tiles
im=load(6);cw,ch=1774/4,887/4
for r,t in enumerate(['g','s','d','w']):
  for c in range(4):take(f't_{t}{c}',im,(c*cw,r*ch,(c+1)*cw,(r+1)*ch),exact=(272,140),anchor='center')
# 7 trees
im=load(7);tn=['pine','oak0','oak1','oak2','oak3','stump','rock','rock2','bush1','bush0']
for k,n in enumerate(tn):
  r,c=divmod(k,5);take('r_'+n,im,(c*300,r*300,(c+1)*300,(r+1)*300),scale=0.21)
# pack
items=sorted(out.items(),key=lambda kv:-kv[1][0].size[1])
W=2048;x=y=sh=0;pos={}
for n,(img,ax,ay,Ks) in items:
  w,h=img.size
  if x+w>W:x=0;y+=sh+6;y+=y%2;sh=0
  pos[n]=(x,y);x+=w+6;x+=x%2;sh=max(sh,h)
H=y+sh
atl=Image.new('RGBA',(W,H))
M={}
for n,(img,ax,ay,Ks) in out.items():
  px,py=pos[n];atl.paste(img,(px,py));M[n]=[px,py,img.size[0],img.size[1],round(ax,1),round(ay,1),round(Ks,3)]
atl.save('assets/atlas.png',optimize=True)
atl.save('assets/atlas.webp',quality=90,method=6)
json.dump(M,open('assets/atlas.json','w'),separators=(',',':'))
print(W,H,len(M))
