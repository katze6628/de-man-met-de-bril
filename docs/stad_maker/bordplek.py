"""Verkeersborden: op de echte bordpalen uit de BGT waar die er zijn, en verder waar de verkeersregels ze eisen (eenrichting uit het NWB, voorrang, rotondes, zones, erven, doodlopend, parkeren). Uitvoer uit/bordplek.json: [x,z,yaw,[borden van boven naar onder]]"""
import pickle,json,math
from collections import defaultdict,Counter
from scipy.spatial import cKDTree
from basis import *
N=pickle.load(open('uit/net.pkl','rb')); E=N['E']; kn=N['kn']; R=np.load('uit/R.npy',mmap_mode='r'); VRI={m for q in json.load(open('uit/stoplicht.json')) for m in q[4]}
def code(x,z): i=int((x-GX0)*2); j=int((z-GZ0)*2); return int(R[j,i]) if 0<=j<R.shape[0] and 0<=i<R.shape[1] else 1
bij=defaultdict(list)
for i,e in enumerate(E): bij[e['a']].append((i,0)); bij[e['b']].append((i,1))
def rk(e): return 9 if e['bst'] in('ERF','PAR','PP') else (e['frc'] if not e.get('syn') else 3)
# ---- rotondes: een rondje van eenrichtingsstukken
RING=set()
for i,e in enumerate(E):
    if e['r']!=1 or i in RING: continue
    l=[i]; L=e['L']; k=e['b']
    while L<230 and len(l)<14:
        if k==e['a']: 
            p=np.concatenate([E[j]['p'] for j in l]); m=p.mean(0); d=np.hypot(*(p-m).T)
            if d.min()>.62*d.max(): RING.update(l)
            break
        q=E[l[-1]]['p']; t=q[-1]-q[-2]; t=t/max(1e-6,np.hypot(*t)); v=[]
        for j,z in bij[k]:
            if z==0 and E[j]['r']==1 and j!=l[-1]: u=E[j]['p'][1]-E[j]['p'][0]; u=u/max(1e-6,np.hypot(*u)); v.append((math.atan2(t[0]*u[1]-t[1]*u[0],t@u),j))
        if not v: break
        j=min(v)[1]; l.append(j); L+=E[j]['L']; k=E[j]['b']      # steeds zo ver mogelijk linksaf
RK={k for i in RING for k in(E[i]['a'],E[i]['b'])}
B=[]; tel=Counter()
def zet(i,kant,s,borden,rechts=1,heen=True):
    """bord langs tak i, s meter van knoop (kant 0 = a, 1 = b). heen: voor wie van die knoop af rijdt, anders voor wie ernaartoe rijdt"""
    e=E[i]; p=e['p'] if kant==0 else e['p'][::-1]; c=np.r_[0,np.cumsum(np.hypot(*np.diff(p,axis=0).T))]
    if c[-1]<4: return
    for ds in(0,2,-2,4,-3,7,10):
        s_=min(max(s+ds,2.5),c[-1]*.6+1); x=np.array([np.interp(s_,c,p[:,0]),np.interp(s_,c,p[:,1])]); j=min(len(p)-2,max(0,int(np.searchsorted(c,s_))-1)); t=p[j+1]-p[j]; t=t/max(1e-6,np.hypot(*t)); t=t if heen else -t; n=np.array([-t[1],t[0]])*rechts
        for o in np.arange(e['w']/2+.55,e['w']/2+4.6,.35):
            q=x+n*o
            if code(*q) in(1,2,3,6) or code(*(q-n*.35)) in(2,6): continue
            if any(abs(b[0]-q[0])<1.2 and abs(b[1]-q[1])<1.2 for b in B[-400:]): continue
            B.append([q[0],q[1],math.atan2(-t[0],-t[1]),list(borden)]); [tel.update([b]) for b in borden]; return
    tel['geen plek']+=1
for i,e in enumerate(E):
    if e.get('syn') or i in RING: continue
    for kant,k in((0,e['a']),(1,e['b'])):
        an=[(j,z) for j,z in bij[k] if j!=i]; dg=len(an)+1; rr=e['w']/2; mn=min([rk(E[j]) for j,_ in an],default=9); br=max([E[j]['w'] for j,_ in an],default=6)/2; s=br+3.2
        fiets=['uitgf'] if rk(e)>=6 else []
        in_=[]      # wat je ziet als je de straat in rijdt
        if e['r']==1 and dg>=3:
            if kant==1: 
                if any(E[j]['r']==0 or z==1 for j,z in an): in_=['C2']+fiets
            else: in_=['C3']
        if kant==0 and e['r']==0 or kant==1 and e['r']==0 or (e['r']==1 and kant==0):
            if e['bst']=='ERF' and any(E[j]['bst']!='ERF' for j,_ in an): in_=['G5']+in_
            elif e['bst'] in('PAR','PP') and any(E[j]['bst'] not in('PAR','PP') for j,_ in an): in_=['E4']+in_
            elif rk(e)==6 and mn<=5 and an: in_=['A30']+in_
            ov=e['b'] if kant==0 else e['a']
            if len(bij[ov])==1 and e['L']<320 and e['L']>18 and rk(e)>=6 and e['bst']!='PAR': in_=in_+['L8']
        if in_: zet(i,kant,s+1.5,in_)
        # wat je ziet als je de straat uit komt
        if e['r']==1 and kant==0 or not an or k in VRI: continue
        if k in RK: zet(i,kant,s+.8,['B6','D1'],heen=False); continue
        uit_=[]
        if dg>=3 and mn<rk(e) and mn<=5: uit_=['B6']
        if rk(e)==6 and mn<=5: uit_=uit_+['A30e']
        if e['bst']=='ERF' and any(E[j]['bst']!='ERF' for j,_ in an): uit_=['G6']+uit_
        if uit_: zet(i,kant,s-.6,uit_,heen=False)
    if rk(e)<=4 and e['L']>70:      # voorrangsweg, na het kruispunt en dan om de zoveel honderd meter
        for kant,k in((0,e['a']),(1,e['b'])):
            if kant==1 and e['r']==1 or len(bij[k])<3: continue
            zet(i,kant,24,['B1'])
        for s in np.arange(300,e['L']-120,300): zet(i,0,s,['B1'])
# ---- de echte palen: een bord dat er vlakbij staat verhuist erheen; een paal die overblijft krijgt een parkeerverbod
pal=[]
for g in REG:
    for c in('paal','bord'):
        for f in json.load(open(f'ruw/bgt_{g}_{c}.json')):
            t=' '.join(str(f['p'].get(k)) for k in('plus_type','type','bgt_type'))
            if 'verkeersbord' in t: x=np.array(f['g']['coordinates'] if f['g']['type']=='Point' else np.array(f['g']['coordinates']).reshape(-1,2).mean(0))[:2]; pal.append(plan(g,x[0],x[1]))
pal=np.array(pal,float).reshape(-1,2); T=cKDTree(np.array([b[:2] for b in B])); vol=set(); over=0; mid=np.concatenate([np.c_[e['p'],np.full(len(e['p']),i),np.arange(len(e['p']))] for i,e in enumerate(E)]); TM=cKDTree(mid[:,:2])
for x in pal:
    l=[j for j in T.query_ball_point(x,14) if j not in vol]
    if l: j=min(l,key=lambda j:np.hypot(*(np.array(B[j][:2])-x))); vol.add(j); B[j][0],B[j][1]=x; tel['op echte paal']+=1; continue
    d,k=TM.query(x)
    if d<16: e=E[int(mid[k,2])]; m=min(int(mid[k,3]),len(e['p'])-2); t=e['p'][m+1]-e['p'][m]; t=t/max(1e-6,np.hypot(*t)); t=t if (x-e['p'][m])@np.array([-t[1],t[0]])>0 or e['r'] else -t; B.append([x[0],x[1],math.atan2(-t[0],-t[1]),['E1']]); over+=1
B=[[round(float(b[0]),2),round(float(b[1]),2),round(b[2],3),b[3]] for b in B]; json.dump(B,open('uit/bordplek.json','w')); print('borden',len(B),'rotondes',len(RING),'palen',len(pal),'over',over,dict(tel))
import struct
VOLG=['C2','C3','B1','B6','D1','E1','E4','G5','G6','A30','A30e','L8','uitgf']
with open('/home/claude/gfx/assets/kaart/borden.res.dat','wb') as f:
    f.write(struct.pack('<I',len(B)))
    for b in B: c=[VOLG.index(q)+1 for q in b[3]][:4]; f.write(struct.pack('<fff4B',b[0],b[1],b[2],*(c+[0]*(4-len(c)))))
