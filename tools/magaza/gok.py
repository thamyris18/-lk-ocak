# gok.py: manzaraya gök (gun_v, kis_v) ve akşam manzarasından 16:9 parça
import sys, numpy as np, os
from PIL import Image
from scipy import ndimage as nd
M='/tmp/olc/vit/m/'
def fbm(sd,W,H,sx,sy):
    r=np.random.default_rng(sd);t=np.zeros((H,W));a=1.
    for _ in range(7):
        n=nd.zoom(r.random((max(4,int(H/sy)+4),max(4,int(W/sx)+4))),(sy,sx),order=3)[:H,:W];t+=(n-.5)*a;a*=.52;sx=max(2,sx/2);sy=max(2,sy/2)
    return t
T={'gun':([(0,(58,122,190)),(.55,(120,176,216)),(1,(214,230,226))],(255,254,250),(150,176,204),.05,[60,46,16]),
   'kis':([(0,(96,124,158)),(.6,(160,182,204)),(1,(224,226,226))],(240,243,247),(146,160,182),-.02,[40,34,20])}
for k in sys.argv[1:]:
    im=Image.open(M+f'manzara_v_{k}.png').convert('RGBA');W,H=im.size;a=np.asarray(im).astype(float);al=a[...,3:]/255
    uf=np.argmax(al[:,W//2,0]>.5);yy,xx=np.mgrid[0:H,0:W].astype(float);t=np.clip(yy/(uf*1.08),0,1);D,B,G,es,I=T[k]
    c=np.stack([np.interp(t,[d[0] for d in D],[d[1][q] for d in D]) for q in range(3)],-1)
    d=np.hypot(xx-W*.62,(yy-uf*.8)*1.2);c+=np.exp(-d/420)[...,None]*np.array(I)
    n=fbm(23,W,H,520,120);den=np.clip((n-es)*3.,0,1)*np.clip(1.25-np.abs(yy/uf-.5)*1.1,0,1)
    li=np.clip(.6+(n-nd.shift(n,(-14,6),mode='nearest'))*-3.,0,1)[...,None]
    c=c*(1-den[...,None]*.9)+(np.array(B)*li+np.array(G)*(1-li))*den[...,None]*.9
    o=a[...,:3]*al+np.clip(c,0,255)*(1-al);o*=(1-.22*np.clip((yy-H*.8)/(H*.2),0,1)**1.5)[...,None]
    Image.fromarray(np.clip(o,0,255).astype('uint8')).save(M+k+'_v.png');print(k,uf)
i=Image.open('/home/user/-lk-ocak/godot/assets/manzara/acilis.png').convert('RGB');w=round(1170*16/9);i.crop((0,0,w,1170)).resize((1920,1080),Image.LANCZOS).save(M+'aksam_v.png')
