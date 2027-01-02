"""Alle echte adressen (BAG) en gebouwomtrekken voor de kaart en de navigatie. Uitvoer gfx/assets/kaart/adres.res.dat: [u32 lengte json][u32 gepakt][json zstd][adressen][gebouwen]"""
import json,struct,pickle,re,shapely,numpy as np
from collections import defaultdict
from lagen import deel
from basis import *
import zstandard
st={}; pc={}; tv={'':0}; A=[]; P=defaultdict(list)
for g in REG:
    x0,z0,x1,z1=vlak(g)
    for f in json.load(open(f'ruw/vbo_{g}.json')):
        p=f['p']; x,z=plan(g,*f['g']['coordinates'][:2])
        if not(x0<x<x1 and z0<z<z1) or not p['openbare_ruimte']: continue
        s=(p['openbare_ruimte'],p.get('woonplaats') or ''); t=((p.get('huisletter') or '')+(('-'+str(p['toevoeging'])) if p.get('toevoeging') else '')).strip(); A.append((st.setdefault(s,len(st)),int(p['huisnummer']),tv.setdefault(t,len(tv)),pc.setdefault(p.get('postcode') or '',len(pc)),float(x),float(z)))
sl=sorted(st,key=st.get); W={'Kampen':'Kampfen','IJsselmuiden':'Iesselmuden','Zwolle':'Bolle'}; o=sorted(range(len(sl)),key=lambda i:(sl[i][0].lower(),sl[i][1])); nr={k:i for i,k in enumerate(o)}
A=sorted((nr[a[0]],a[1],a[2],a[3],a[4],a[5]) for a in A); a=np.array([(q[0],q[1],q[2],q[3]) for q in A],'<u2'); xy=np.array([(q[4],q[5]) for q in A],'<f4')
# gebouwen: omtrek in decimeters, per vak van 240 m
GB=[]; n=0
for g in REG:
    for u in pickle.load(open(f'uit/huis_{g}.pkl','rb')):
        q=shapely.Polygon(u['pol']).buffer(0).simplify(.35); q=max(deel(q),key=lambda b:b.area,default=None)
        if q is None or q.area<9: continue
        c=np.array(q.exterior.coords)[:-1]
        if len(c)<3 or len(c)>250: continue
        GB.append((int(np.floor(c[:,0].mean()/240)),int(np.floor(c[:,1].mean()/240)),c,u['soort']))
GB.sort(key=lambda q:(q[0],q[1])); idx={}; b=b''; L=[]
for i,(kx,kz,c,s) in enumerate(GB):
    k=f'{kx},{kz}'; 
    if k not in idx: idx[k]=[sum(map(len,L)) if False else n,0]
    r=struct.pack('<BB',len(c),{'woon':0,'flat':0,'schuur':1,'loods':2,'kantoor':3,'kerk':4}.get(s,0))+np.round((c-np.array([kx*240,kz*240]))*20).clip(-32767,32767).astype('<i2').tobytes(); L.append(r); n+=len(r); idx[k][1]+=1
j=json.dumps(dict(straat=[[sl[i][0],W.get(sl[i][1],sl[i][1])] for i in o],post=sorted(pc,key=pc.get),toev=sorted(tv,key=tv.get),n=len(A),vak=idx),ensure_ascii=False,separators=(',',':')).encode()
raw=struct.pack('<III',len(j),len(a.tobytes()),len(xy.tobytes()))+j+a.tobytes()+xy.tobytes()+b''.join(L); c=zstandard.ZstdCompressor(level=19).compress(raw)
open('/home/claude/gfx/assets/kaart/adres.res.dat','wb').write(struct.pack('<I',len(raw))+c); print('adressen',len(A),'straten',len(sl),'gebouwen',len(GB),'ruw %.1f MB gepakt %.2f MB'%(len(raw)/1e6,len(c)/1e6))
