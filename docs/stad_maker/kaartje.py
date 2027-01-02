"""Kaart voor in het spel, 1 beeldpunt = 2 m, plus de rand (ringweg en doorlopend water)"""
import pickle,numpy as np
from PIL import Image,ImageDraw
from basis import *
R=np.load('uit/R.npy',mmap_mode='r'); K=np.array([[96,92,84],[150,150,148],[52,92,120],[120,66,52],[112,110,104],[58,78,42],[70,62,58],[50,70,38],[84,92,52]],np.uint8)
h,w=R.shape; a=np.stack([K[np.minimum(R[j::4,i::4][:h//4,:w//4],8)].astype(np.uint16) for j in(0,2) for i in(0,2)]).mean(0).astype(np.uint8); im=Image.fromarray(a).resize((w//4*2,h//4*2),Image.BICUBIC); d=ImageDraw.Draw(im); T=lambda p:[((x-GX0),(z-GZ0)) for x,z in p]
NET=pickle.load(open('uit/net.pkl','rb'))
for g in REG:
    for u in pickle.load(open(f'uit/huis_{g}.pkl','rb')): d.polygon(T(u['pol']),fill={'woon':(128,84,66),'flat':(124,88,72),'kerk':(170,120,60),'loods':(92,96,108),'kantoor':(110,96,96)}.get(u['soort'],(100,82,72)))
for e in NET['E']:
    k=(196,190,168) if e['frc']<=4 or e.get('syn') else (172,170,164); d.line(T(e['p']),fill=k,width=max(2,int(e['w']*(1.0 if e['frc']>4 else 1.3))))
im=im.resize((im.width//2,im.height//2),Image.LANCZOS); im.quantize(200,dither=0).save('/home/claude/gfx/assets/kaart/kaart.png',optimize=True); print(im.size)
