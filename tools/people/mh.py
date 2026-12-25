"""MakeHuman의 CC0 자료(몸, 변형, 옷)를 읽는 도구. 자료는 files.makehumancommunity.org에서 받아 $MH 폴더에 푼다(저장소에는 넣지 않음)."""
import numpy as np, gzip, glob, os, json, re, sys, warnings
warnings.filterwarnings('ignore')
MH=os.environ.get('MH','/tmp/mh'); D=MH+'/mp/mpfb/data/'; X=MH+'/x/'; A=X+'makehuman_system_assets/'
def obj(p):
    v=[];t=[];f=[];g=[];cur=''
    for l in open(p,errors='ignore'):
        s=l.split()
        if not s: continue
        if s[0]=='v': v.append([float(x) for x in s[1:4]])
        elif s[0]=='vt': t.append([float(x) for x in s[1:3]])
        elif s[0]=='g': cur=s[1]
        elif s[0]=='f': f.append([tuple(int(y or 0)-1 for y in (x.split('/')+['0'])[:2]) for x in s[1:]]); g.append(cur)
    return np.array(v),np.array(t),f,g
BV,BT,BF,BG=obj(D+'3dobjs/base.obj'); _c={}
def tgt(n):
    if n not in _c:
        a=np.loadtxt(gzip.open(D+'targets/'+n+'.target.gz','rt'),comments='#',ndmin=2); _c[n]=(a[:,0].astype(int),a[:,1:]) if a.size else (np.zeros(0,int),np.zeros((0,3)))
    return _c[n]
def shape(sex=1.,race=(1,0,0),old=0.,muscle=.5,weight=.5,height=.5,ideal=.6,detail={}):
    V=BV.copy()
    def add(n,w):
        if abs(w)>1e-4: i,d=tgt(n); V[i]+=d*w
    G=[('male',sex),('female',1-sex)]; O=[('young',1-old),('old',old)]
    M=[('maxmuscle',max(0,muscle*2-1)),('averagemuscle',1-abs(muscle*2-1)),('minmuscle',max(0,1-muscle*2))]; W=[('maxweight',max(0,weight*2-1)),('averageweight',1-abs(weight*2-1)),('minweight',max(0,1-weight*2))]
    for g,a in G:
        for o,b in O:
            for r,c in zip(('caucasian','asian','african'),race): add(f'macrodetails/{r}-{g}-{o}',a*b*c)
            for m,c in M:
                for w,d in W:
                    k=a*b*c*d
                    if k<1e-4: continue
                    add(f'macrodetails/universal-{g}-{o}-{m}-{w}',k)
                    add(f'macrodetails/height/{g}-{o}-{m}-{w}-'+('maxheight' if height>.5 else 'minheight'),k*abs(height*2-1))
                    add(f'macrodetails/proportions/{g}-{o}-{m}-{w}-idealproportions',k*ideal)
    for n,w in detail.items():
        if '/l-' in n: add(n,w); add(n.replace('/l-','/r-'),w)
        else: add(n,w)
    return V
def fit(folder,V):
    p=folder if folder.endswith('.mhclo') else glob.glob(folder+'/*.mhclo')[0]; folder=os.path.dirname(p); sc=[1,1,1]; rows=[]; on=False; dele=[]; mode=''; ob=None
    for l in open(p,errors='ignore'):
        s=l.split()
        if not s or s[0]=='#': continue
        if s[0] in('x_scale','y_scale','z_scale'): i='xyz'.index(s[0][0]); a,b=V[int(s[1])],V[int(s[2])]; sc[i]=abs(a[i]-b[i])/float(s[3])
        elif s[0]=='obj_file': ob=s[1]
        elif s[0]=='verts': mode='v'
        elif s[0]=='weights': mode=''
        elif s[0]=='delete_verts': mode='d'
        elif mode=='v' and re.match(r'^-?\d',s[0]): rows.append([float(x) for x in s])
        elif mode=='d' and re.match(r'^\d',s[0]):
            q=l.replace(' - ','-').split()
            for x in q: a=x.split('-'); dele+=range(int(a[0]),int(a[-1])+1)
    out=np.zeros((len(rows),3)); src=[]
    for k,r in enumerate(rows):
        if len(r)==1: out[k]=V[int(r[0])]; src.append(([int(r[0])],[1.]))
        else: i=[int(x) for x in r[:3]]; w=np.array(r[3:6]); out[k]=w@V[i]+np.array(r[6:9])*sc if len(r)>6 else w@V[i]; src.append((i,w))
    v,t,f,g=obj(os.path.join(folder,ob)); return out,t,f,src,dele
def normals(V,F):
    N=np.zeros_like(V)
    for q in F:
        i=[c[0] for c in q]; n=np.cross(V[i[1]]-V[i[0]],V[i[2]]-V[i[0]])+(np.cross(V[i[2]]-V[i[0]],V[i[3]]-V[i[0]]) if len(i)>3 else 0)
        for j in i: N[j]+=n
    return N/np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-9)
def tri(V,T,F,N=None):
    if N is None: N=normals(V,F)
    m={};P=[];Q=[];U=[];I=[]
    for q in F:
        k=[]
        for c in q:
            if c not in m: m[c]=len(P); P.append(V[c[0]]); Q.append(N[c[0]]); U.append((T[c[1]][0],1-T[c[1]][1]) if len(T) else (0,0))
            k.append(m[c])
        for a in range(1,len(k)-1): I+=[k[0],k[a+1],k[a]]   # Godot은 시계 방향
    return np.array(P),np.array(Q),np.array(U),np.array(I)
