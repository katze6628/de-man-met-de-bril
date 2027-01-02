"""Alles in een bestand voor het spel. Per vak drie los ingepakte delen (A natuurkunde, B bouw, C verte)."""
import pickle,json,struct,brotli,glob,re,sys,numpy as np
from multiprocessing import Pool
from collections import defaultdict
from opp import oppervlak
from basis import *
Q=int(sys.argv[1]) if len(sys.argv)>1 else 9
def br(b): return brotli.compress(b,quality=Q,lgwin=22)
def een(f):
    b=open(f,'rb').read(); a,c,d=struct.unpack('<III',b[:12]); A=b[12:12+a]; B=b[12+a:12+a+c]; C=b[12+a+c:]; return re.findall(r'(-?\d+)_(-?\d+)\.bin',f)[0],[(len(x),br(x)) for x in(A,B,C)]
if __name__=='__main__':
    NET=pickle.load(open('uit/net.pkl','rb')); PAD,LK=pickle.load(open('uit/pad.pkl','rb')); namen=json.load(open('uit/namen.json')); ni={n:i for i,n in enumerate(namen)}; SP=pickle.load(open('uit/spul.pkl','rb'))
    def snel(e):
        if e['g']=='r': return (13.5 if e['b'] else 12.5,2,'polder')
        v=e['w']; a=e['m']=='asfalt'
        if e['beh'] in('P','R'): return (14.5 if e['r'] else 15.0,4,'weg')
        if e['bst'] in('HR',): return (16,4,'weg')
        if e['bst'] in('ERF','PAR','PP'): return (4.5,0,'hof')
        if a and e['frc']<=5 and v>=5.2: return (12.5,3,'weg')
        if a and v>=5: return (10.5,2,'straat')
        return (7.5 if v>=4 else 6.0,1,'straat' if v>=4.4 else 'oud')
    pts=[]; E_=[]; n=0
    for e in NET['E']:
        v,r,k=snel(e); p=e['p']; pts.append(p); E_.append([int(e['a']),int(e['b']),n,len(p),round(float(min(e['w'],10)),2),v,r,e['r'],ni.get(e['n'],-1),k,1 if e['niv']>0 else 0]); n+=len(p)
    pp=[]; Pd=[]
    for p in PAD: Pd.append([n,len(p)]); pp.append(p); n+=len(p)
    FE,FK=pickle.load(open('uit/fiets.pkl','rb')); fq=[]; fe=[]
    for e in FE: fe.append([int(e['a']),int(e['b']),n,len(e['p']),round(e['w'],2),1 if e['fp'] else 0]); fq.append(e['p']); n+=len(e['p'])
    P=np.concatenate(pts+pp+fq).astype('<f4').tobytes()
    fs=sorted(glob.glob('uit/v/*.bin')); print(len(fs),'vakken')
    with Pool(2) as po: L=po.map(een,fs,chunksize=16)
    body=b''; idx={}; parts=[]; o=0; tot=[0,0,0]
    for (x,z),d in L:
        q=[]
        for i,(raw,c) in enumerate(d): q+=[o,raw,len(c)]; parts.append(c); o+=len(c); tot[i]+=len(c)
        idx[f'{x},{z}']=q
    # bomen voor de verte
    B=defaultdict(list)
    for q in SP['boom']: B[(round(q[1]/60)+100,round(q[2]/120))].append(q[1:4])
    H=np.load('uit/H2.npy'); Hr=Rooster(H,GX0,GZ0,STAP); bi={}; bl=[]; n=0
    for k,l in B.items(): bi[f'{k[0]},{k[1]}']=[n,len(l)]; bl+=[(x,float(Hr(x,z)),z,h) for x,z,h in l]; n+=len(l)
    # grove grond voor de verte
    R=np.load('uit/R.npy',mmap_mode='r'); KL={0:(.20,.17,.15),1:(.10,.10,.105),2:(.055,.075,.085),3:(.20,.09,.07),4:(.24,.235,.22),5:(.085,.115,.038)}; S=10; ver=[]
    for x0 in range(GX0,GX1,600):
        for z0 in range(GZ0,GZ1,600):
            nx=min(600,GX1-x0)//S+1; nz=min(600,GZ1-z0)//S+1; X,Z=np.meshgrid(x0+np.arange(nx)*S,z0+np.arange(nz)*S,indexing='ij'); i=np.clip((X-GX0)*2,0,R.shape[1]-1).astype(int); j=np.clip((Z-GZ0)*2,0,R.shape[0]-1).astype(int); c=R[j,i]; nat=(c==2)
            for a in(-12,0,12):
                for b in(-12,0,12): nat|=R[np.clip(j+b,0,R.shape[0]-1),np.clip(i+a,0,R.shape[1]-1)]==2
            y=np.min([Hr(X+a,Z+b) for a in(-9,-4.5,0,4.5,9) for b in(-9,-4.5,0,4.5,9)],0); y=np.where(Hr(X,Z)-y>.5,y-.2,Hr(X,Z))-np.where(nat,1.9,.55); V=np.c_[(X-x0).ravel(),y.ravel(),(Z-z0).ravel()]; K=np.array([(*KL.get(int(k),KL[0]),1) for k in c.ravel()]); I=[]
            a=(np.arange(nx-1)[:,None]*nz+np.arange(nz-1)[None]).ravel(); I=np.stack([a,a+nz,a+1,a+1,a+nz,a+nz+1],1).ravel(); ver.append((x0,z0,oppervlak(V,np.tile([0,1.,0],(len(V),1)),np.tile([1.,0,0],(len(V),1)),np.zeros((len(V),2)),K,None,I)))
    vb=struct.pack('<I',len(ver))+b''.join(struct.pack('<iiI',a,b,len(c))+c for a,b,c in ver)
    j=dict(fijn=[[int(k[0])+100,int(k[1])] for k in pickle.load(open('uit/fijn.pkl','rb'))],vri=json.load(open('uit/stoplicht.json')),trein=json.load(open('uit/trein.json')),fE=fe,fkn=[[round(float(a),2),round(float(b),2)] for a,b in FK],E=E_,kn=[[round(float(a),2),round(float(b),2)] for a,b in NET['kn']],pad=Pd,link=LK,namen=namen,idx=idx,bi=bi,hoog=[GX0,GZ0,STAP,H.shape[0],H.shape[1]],gr=[GX0,GZ0,GX1,GZ1],npt=len(P)//8)
    hoofd=[json.dumps(j,separators=(',',':'),ensure_ascii=False).encode(),np.round(np.clip(H,-30,300)*100).astype('<i2').tobytes(),P,np.array(bl,'<f4').tobytes(),vb]; h=b''
    for b in hoofd: c=br(b); h+=struct.pack('<II',len(b),len(c))+c; print('kop',len(b),len(c))
    with open('/home/claude/gfx/assets/kaart/stad.res.tmp','wb') as f:
        f.write(struct.pack('<I',4+len(h))); f.write(h); [f.write(c) for c in parts]
    print('vakdelen MB',[round(t/1e6,1) for t in tot],'totaal MB %.1f'%((o+len(h))/1e6))
os.replace('/home/claude/gfx/assets/kaart/stad.res.tmp','/home/claude/gfx/assets/kaart/stad.res.dat')
