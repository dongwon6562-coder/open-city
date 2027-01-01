"""실사 사람 굽기: MakeHuman(CC0) 몸과 옷 → 게임 뼈대에 맞춘 부품(머리, 윗옷, 아래옷, 머리카락)과 텍스처 묶음.
python3 tools/people/bake.py [mesh] [cloth] [skin] [hair]  → 그다음 godot -s tools/people/pack.gd"""
import sys, os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import rucksack,hairgrow
from mh import *
from PIL import Image, ImageFilter
from scipy.spatial import cKDTree
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
import meshoptimizer as mo
OUT=os.environ.get('MHOUT','/tmp/mh/bake')+'/'; HERE=os.path.dirname(os.path.abspath(__file__)); DST=HERE+'/../../assets/people/'
os.makedirs(OUT,exist_ok=True); os.makedirs(DST,exist_ok=True); C=A+'clothes/'; g1=lambda p:glob.glob(X+p)[0]
SKIN,TOP,LEGS,SHOES,INNER,ASIS,EYE,TEETH,HAIR,BROW=range(10)
ss=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
# ---------- 뼈 ----------
SD='rl' # 0 = x가 음수인 쪽
BONES={'Root':0,'pelvis':0,'spine_01':13,'spine_03':1,'neck_01':14,'head':2}
for q,s in enumerate(SD):
    BONES|={f'thigh_{s}':3+q*2,f'calf_{s}':4+q*2,f'upperarm_{s}':7+q*2,f'lowerarm_{s}':8+q*2,f'foot_{s}':11+q,f'clavicle_{s}':15+q,f'hand_{s}':17+q,f'ball_{s}':23+q}
    for f in ('index','middle','ring','pinky'): BONES|={f'{f}_01_{s}':19+q,f'{f}_02_{s}':21+q,f'{f}_03_{s}':21+q}
    for k in (1,2,3): BONES[f'thumb_0{k}_{s}']=17+q
NB=27; WT=np.zeros((len(BV),NB)); _w=json.load(open(D+'rigs/standard/weights.game_engine.json')); _w=_w.get('weights',_w)
for b,l in _w.items():
    i=np.array([x[0] for x in l],int); w=np.array([x[1] for x in l],float)
    if b=='spine_02': WT[i,13]+=w*.5; WT[i,1]+=w*.5
    else: WT[i,BONES[b]]+=w
_miss=np.where(WT.sum(1)<1e-4)[0]; _ok=np.where(WT.sum(1)>=1e-4)[0]; WT[_miss]=WT[_ok[cKDTree(BV[_ok]).query(BV[_miss])[1]]]; WT/=WT.sum(1,keepdims=True)
_j={}
for q,g in zip(BF,BG):
    if g.startswith('joint'): _j.setdefault(g,set()).update(c[0] for c in q)
_rig=json.load(open(D+'rigs/standard/rig.game_engine.json')); _rig=_rig.get('bones',_rig)
def jt(V,b,e='head'):
    r=_rig[b][e]
    return V[list(_j[r['cube_name']])].mean(0) if 'cube_name' in r else V[r['vertex_indices']].mean(0)
def rotd(d): # (0,-1,0)을 d로 보내는 가장 작은 회전
    d=d/np.linalg.norm(d); a=np.array([0,-1.,0]); v=np.cross(a,d); c=a@d; K=np.array([[0,-v[2],v[1]],[v[2],0,-v[0]],[-v[1],v[0],0]]); return np.eye(3)+K+K@K/(1+c)
def rig(V):
    """몸 V(m, 발바닥 0)의 관절 자리와 기준 자세"""
    R={}; h=(jt(V,'thigh_l')+jt(V,'thigh_r'))/2; P=h+[0,.03,0]; B=np.zeros((NB,3,4))
    def put(i,M,o): B[i,:,:3]=M; B[i,:,3]=o
    I=np.eye(3); put(0,I,P); s1=jt(V,'spine_01'); s2=jt(V,'spine_02'); nk=jt(V,'neck_01'); hd=jt(V,'head'); put(13,I,s1); put(1,I,s2); put(14,I,nk); put(2,I,hd)
    R|=dict(hip=P[1],waist=(s1-P),chest=(s2-s1),neck=nk-s2,head=hd-nk)
    for q,s in enumerate(SD):
        a,b,c,t=[jt(V,x+s) for x in('thigh_','calf_','foot_','ball_')]; M=rotd(b-a); put(3+q*2,M,a); M2=M@rotd(M.T@(c-b)); put(4+q*2,M2,b)
        fy=np.arctan2(t[0]-c[0],t[2]-c[2]); F=np.array([[np.cos(fy),0,np.sin(fy)],[0,1,0],[-np.sin(fy),0,np.cos(fy)]]); put(11+q,F,c); put(23+q,F,t)
        cl,u,l,w=[jt(V,x+s) for x in('clavicle_','upperarm_','lowerarm_','hand_')]; put(15+q,I,cl); M=rotd(l-u); put(7+q*2,M,u); M2=M@rotd(M.T@(w-l)); put(8+q*2,M2,l); put(17+q,M2,w)
        k=[jt(V,f'{f}_01_{s}') for f in('index','pinky','middle')]; k2=[jt(V,f'{f}_02_{s}') for f in('index','pinky','middle')]
        ax=(k[1]-k[0])/np.linalg.norm(k[1]-k[0]); put(19+q,M2,(k[0]+k[1]+k[2]*2)/4); put(21+q,M2,(k2[0]+k2[1]+k2[2]*2)/4)
        ey=np.array([V[i] for g,f in zip(BG,BF) if g==f'helper-{s}-eye' for i,_ in f]).mean(0); put(25+q,I,ey)
        R|={f'hip{q}':a-P,f'knee{q}':np.linalg.norm(b-a),f'shin{q}':np.linalg.norm(c-b),f'toe{q}':F.T@(t-c),f'clav{q}':cl-s2,f'arm{q}':u-cl,f'upper{q}':np.linalg.norm(l-u),f'fore{q}':np.linalg.norm(w-l),f'k1{q}':M2.T@(B[19+q,:,3]-w),f'k2{q}':M2.T@(B[21+q,:,3]-B[19+q,:,3]),f'kax{q}':M2.T@ax,f'eye{q}':ey-hd}
    R['ank']=(jt(V,'foot_l')[1]+jt(V,'foot_r')[1])/2
    return R,B
# ---------- 몸과 얼굴 ----------
def ground(V): i=[c[0] for q,g in zip(BF,BG) if g=='body' for c in q]; V=V-[0,V[i][:,1].min(),0]; return V*.1
BODY={'m':dict(sex=1,race=(.55,.25,.2),muscle=.62,weight=.5,height=.56,ideal=.7),'f':dict(sex=0,race=(.55,.25,.2),muscle=.5,weight=.46,height=.6,ideal=.75)}
FAT={'m':dict(weight=.88,muscle=.5),'f':dict(weight=.88,muscle=.45)}
S={}
def al(V,ref): return V+(jt(ref,'head')-jt(V,'head')) # 머리 관절을 맞춤
def relax(V):
    """기본 자세의 벌어진 손가락을 모으고, 새끼손가락 쪽일수록 조금 더 굽힌다. 엄지는 검지 쪽으로 붙인다"""
    V=V.copy()
    for s in SD:
        mid=jt(V,f'middle_03_{s}')-jt(V,f'middle_01_{s}'); mid/=np.linalg.norm(mid); ax=jt(V,f'pinky_01_{s}')-jt(V,f'index_01_{s}'); ax/=np.linalg.norm(ax); pn=np.cross(ax,mid); pn/=np.linalg.norm(pn); up=1. if s=='r' else -1.; J={f:jt(V,f'{f}_01_{s}') for f in('index','middle','ring','pinky','thumb')}; E={f:jt(V,f'{f}_03_{s}')-J[f] for f in J}
        for f,fan,curl in (('index',-.02,-.10),('middle',0,0),('ring',.025,.07),('pinky',.06,.15),('thumb',0,0)):
            m=np.zeros(len(V))
            for k in((1,2,3) if f!='thumb' else (1,2,3)):
                l=_w.get(f'{f}_0{k}_{s}',[])
                if len(l): m[np.array([x[0] for x in l],int)]+=[x[1] for x in l]
            m=np.clip(m,0,1); d=E[f]-pn*(E[f]@pn); a=np.arctan2(np.cross(mid,d)@pn,mid@d); th=(fan*np.sign(a) if f!='thumb' else a*.62)-a
            def rot(k,t,m,o):
                t=(t*m)[:,None]; q=V-o; return o+q*np.cos(t)+np.cross(k,q)*np.sin(t)+k*(q@k)[:,None]*(1-np.cos(t))
            i=m>0; W2=rot(pn,th,m,J[f]); V[i]=W2[i]
            if curl: W2=rot(ax,curl*up,m,J[f]); V[i]=W2[i]
    return V
for s in 'mf':
    V=relax(ground(shape(**BODY[s]))); z=jt(V,'thigh_l')[2]; V=V-[0,0,z]; H=relax(ground(shape(**(BODY[s]|FAT[s])))); H=H-[0,0,jt(H,'thigh_l')[2]]
    R,B=rig(V); N=normals(V,BF); S[s]=dict(V=V,R=R,B=B,N=N,H=H)
# 얼굴: 이름 → (성별, 인종, 나이, 근육, 무게, 세부, 피부 층)
E_='expression/units/caucasian/'
U_='faceunits/'; two=lambda n,w=1.:{U_+n+q:w for q in('Left','Right')} # 표정 단위: faceunits01 묶음(CC0). people.gd의 _mood와 같은 차례
EXPR={'blink':two('eyeBlink'),'jaw':{U_+'jawOpen':.85}|two('mouthLowerDown',.3),'smile':two('mouthSmile',.95)|two('cheekSquint',.95)|two('eyeSquint',.35)|two('mouthDimple',.45)|two('mouthUpperUp',.45),'brow':{U_+'browInnerUp':1.45}|two('browOuterUp',1.35)|two('eyeWide',.75),
 'anger':{U_+'browInnerUp':-1.1}|two('browDown',1.9)|two('noseSneer',1.05)|two('eyeSquint',.55)|two('mouthPress',.3),'sad':{U_+'browInnerUp':2.0,U_+'mouthShrugLower':.6}|two('browOuterUp',-.35)|two('mouthFrown',1.4)|two('eyeSquint',.3),'round':{U_+'mouthFunnel':.65,U_+'mouthPucker':.75},'bare':two('mouthUpperUp',.95)|two('mouthLowerDown',.95)|two('mouthStretch',.8)|two('noseSneer',.7)|two('cheekSquint',.5)}
NORM=('jaw','smile','brow','anger','sad','bare') # 주름이 빛을 받게 법선까지 굽는 표정
def delta(d):
    O=np.zeros_like(BV)
    for n,w in d.items(): i,x=tgt(n); O[i]+=x*w*.1
    return O
REST={E_+f'eyebrows-{q}-inner-up':.45 for q in('left','right')}|{E_+'mouth-corner-puller':.1} # 가만히 있을 때 화나 보이지 않게
BR=A+'eyebrows/'
DX={k:delta(v) for k,v in EXPR.items()}
exec(open(HERE+'/cast.py').read()) # SKINS, FACES, TOPS, BOTTOMS, HAIRS
# ---------- 구석의 그늘 ----------
def shade(P,N,G,far=.3,n=128):
    """점 P에서 사방으로 빛줄기를 쏘아 주변 덩어리 G=[(점, 세모꼴)…]에 얼마나 가려지는지: 1 = 트임, 0 = 막힘"""
    from embreex import rtcore_scene as rs; from embreex.mesh_construction import TriangleMesh
    sc=rs.EmbreeScene()
    for v,i in G: TriangleMesh(sc,np.ascontiguousarray(v[i.reshape(-1,3)],dtype='f4'))
    k=np.arange(n)+.5; r=np.sqrt(k/n); a=k*2.399963; d=np.stack([r*np.cos(a),r*np.sin(a),np.sqrt(1-r*r)],1); N=N/np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-9)
    x=np.cross(N,np.where(np.abs(N[:,:1])>.8,[[0,1.,0]],[[1.,0,0]])); x/=np.linalg.norm(x,axis=1,keepdims=True); y=np.cross(N,x); D=(d[None,:,:1]*x[:,None]+d[None,:,1:2]*y[:,None]+d[None,:,2:]*N[:,None]).reshape(-1,3); O=np.repeat(P+N*.0025,n,0)
    t=sc.run(O.astype('f4'),D.astype('f4'),query='DISTANCE').reshape(len(P),n); return 1-(np.clip(1-t/far,0,1)**1.5).mean(1)
def flat(V,F): return V,np.array([(q[0][0],q[x][0],q[x+1][0]) for q in F for x in range(1,len(q)-1)])
# ---------- 부품 만들기 ----------
def weld(P): return np.unique(np.round(P,5),axis=0,return_inverse=True)[1].ravel()
def edges(I,g):
    """모서리마다 (이은 점 짝, 원래 점 짝, 세모)"""
    T=I.reshape(-1,3); a=np.concatenate([T[:,[0,1]],T[:,[1,2]],T[:,[2,0]]]); k=np.sort(g[a],1); return a,k[:,0].astype('i8')*(g.max()+1)+k[:,1],np.tile(np.arange(len(T)),3)
def sew(P,I,L,g,U):
    """옷의 끝단(열린 모서리)과 옷본이 만나는 선(그림 좌표가 갈리는 모서리)"""
    a,k,t=edges(I,g); c=(L[a[:,0],1]>=TOP)&(L[a[:,0],1]<=INNER)&(g[a[:,0]]!=g[a[:,1]]); a,k=a[c],k[c]; u,inv,n=np.unique(k,return_inverse=True,return_counts=True); w=np.take_along_axis(a,np.argsort(g[a],1),1); f=np.full(len(u),-1,'i8'); f[inv[::-1]]=np.arange(len(k))[::-1]; r=w[f[inv]]; split=np.zeros(len(u),bool); np.logical_or.at(split,inv,(np.linalg.norm(U[r]-U[w],axis=2)>2e-3).all(1)); open_=n==1
    return u[open_],u[split&~open_]
def finer(A,I,L,g,far):
    """긴 모서리만 둥글게(PN) 나누고, 바느질 선 사이에 낀 모서리도 나눈다. A=[P,N,U,L,W,C]"""
    P,N=A[0],A[1]; nw=np.zeros((g.max()+1,3)); np.add.at(nw,g,N); nw/=np.linalg.norm(nw,axis=1,keepdims=True)+1e-9; h,s=sew(P,I,L,g,A[2]); on=np.zeros(g.max()+1,bool); M=g.max()+1
    for e in(h,s): on[e//M]=on[e%M]=True
    a,k,t=edges(I,g); cl=(L[a[:,0],1]>=TOP)&(L[a[:,0],1]<=INNER); d=np.linalg.norm(P[a[:,0]]-P[a[:,1]],axis=1); line=np.isin(k,np.concatenate([h,s])); want=cl&((d>far)|(on[g[a[:,0]]]&on[g[a[:,1]]]&~line&(d>.004))); ks=np.unique(k[want]); cut=np.isin(k,ks)
    raw=np.sort(a,1); rk=raw[:,0].astype('i8')*len(P)+raw[:,1]; ur,fi,ri=np.unique(rk[cut],return_index=True,return_inverse=True); e=raw[cut][fi]; new=np.full(len(a),-1,'i8'); new[cut]=len(P)+ri; x,y=e[:,0],e[:,1]; B=[(q[x]+q[y])/2 for q in A]; B[3]=A[3][x]
    na,nb=nw[g[x]],nw[g[y]]; D=P[y]-P[x]; B[0]=np.round((P[x]+P[y])/2-((D*na).sum(1,keepdims=True)*na-(D*nb).sum(1,keepdims=True)*nb)/8,5); B[1]/=np.linalg.norm(B[1],axis=1,keepdims=True)+1e-9
    n=len(I)//3; m=new.reshape(3,n).T; T=I.reshape(-1,3).astype('i8'); O=[]
    for (p,q,r),(pq,qr,rp) in zip(T,m):
        c=int(pq>=0)+int(qr>=0)+int(rp>=0)
        if c==0: O+=[p,q,r]; continue
        if c==3: O+=[p,pq,rp,pq,q,qr,rp,qr,r,pq,qr,rp]; continue
        while not(pq>=0 and (c==1 or rp<0)): p,q,r,pq,qr,rp=q,r,p,qr,rp,pq
        O+=[p,pq,r,pq,q,r] if c==1 else [p,pq,r,pq,qr,r,pq,q,qr]
    return [np.concatenate([q,b]) for q,b in zip(A,B)],np.array(O,'u4')
def hems(P,I,L,U):
    """점마다 (끝단까지, 바느질 선까지) 거리(m)"""
    from scipy.sparse.csgraph import dijkstra
    g=weld(P); M=g.max()+1; a,k,t=edges(I,g); cl=(L[a[:,0],1]>=TOP)&(L[a[:,0],1]<=INNER); a=a[cl]; d=np.linalg.norm(P[a[:,0]]-P[a[:,1]],axis=1)+1e-7; G=coo_matrix((d,(g[a[:,0]],g[a[:,1]])),shape=(M,M)).tocsr(); G=G.minimum(G.T)+(G-G.minimum(G.T)) if 0 else G; o=[]
    for e in sew(P,I,L,g,U): v=np.unique(np.concatenate([e//M,e%M])).astype(int); o.append(np.minimum(dijkstra(G,False,v,limit=.12,min_only=True),.12)[g] if len(v) else np.full(len(P),.12))
    return np.stack(o,1)
class Part:
    def __init__(s): s.P=[];s.N=[];s.U=[];s.L=[];s.W=[];s.C=[];s.I=[];s.n=0
    def add(s,V,N,T,F,W,cus,layer,slot,uvf=None):
        m={};a=[];b=[];I=[]
        for q in F:
            k=[]
            for c in q:
                if c not in m: m[c]=len(m); a.append(c[0]); b.append(c[1])
                k.append(m[c])
            for x in range(1,len(k)-1): I+=[k[0],k[x+1],k[x]]
        if not a: return
        a=np.array(a); U=np.array([(T[i][0],1-T[i][1]) for i in b]) if len(T) else np.zeros((len(a),2)); U=uvf(U) if uvf else U
        s.P.append(V[a]);s.N.append(N[a]);s.U.append(U);s.L.append(np.tile([layer,slot],(len(a),1)));s.W.append(W[a]);s.C.append(cus[a]);s.I.append(np.array(I)+s.n);s.n+=len(a)
    def done(s,name,surf,lods,meta,near=(),extra=None):
        if not name.startswith('face_') and not mine(name): return
        nb=s.n; ni=sum(map(len,s.I))
        if extra and extra.n:
            for a,b in zip((s.P,s.N,s.U,s.L,s.W,s.C),(extra.P,extra.N,extra.U,extra.L,extra.W,extra.C)): a+=b
            s.I+=[i+nb for i in extra.I]
        P=np.concatenate(s.P); P=np.round(P,5) if surf=='a' and not name.startswith('face_') else P;N=np.concatenate(s.N);U=np.concatenate(s.U);L=np.concatenate(s.L);W=np.concatenate(s.W);C=np.concatenate(s.C);I=np.concatenate(s.I).astype('u4'); base=ni
        if surf=='a' and not name.startswith('face_'):
            for far in(.030,.021):
                (P,N,U,L,W,C),I=finer([P,N,U,L,W,C],I,L,weld(P),far)
            C=np.c_[C,hems(P,I,L,U)]; ni=nb=len(I); nb=len(P)
        own=[(P,I[:ni].astype(int))]; ao=np.ones(len(P)) if surf=='h' and not near else shade(P,N,own+list(near),*((.12,) if surf=='h' else ())); q=(L[:,1]>=TOP)&(L[:,1]<=ASIS)
        if surf=='a' and q.any(): # 옷: 겹친 천 때문에 한 점만 까매지지 않게 이웃과 고르게
            T=I[:ni].reshape(-1,3).astype(int); e=np.concatenate([T[:,[0,1]],T[:,[1,2]],T[:,[2,0]]]); e=np.concatenate([e,e[:,::-1]]); g=np.maximum(ao,.5)
            for _ in range(3): g=.4*g+.6*np.bincount(e[:,0],g[e[:,1]],len(P))/np.maximum(np.bincount(e[:,0],minlength=len(P)),1)
            ao=np.where(q,g,ao)
        if re.search('hair_(long01|waves)',name): ao=np.maximum(ao,.7) # 겹친 긴 머리는 그늘이 네모나게 얼룩진다
        ao[nb:]=np.maximum(ao[nb:],.72) if extra else ao[nb:]; L=np.c_[L,ao]
        o=np.argsort(-W,1)[:,:4]; w=np.take_along_axis(W,o,1); w/=w.sum(1,keepdims=True)
        for k,(ratio,err) in enumerate(lods):
            J=I if k==0 else I[:ni]
            if ratio<1:
                J=np.zeros_like(I[:ni]); n=mo.simplify(J,I[:ni],P.astype('f4'),target_index_count=int(base*ratio)//3*3,target_error=err,options=0); J=J[:n]
            u,inv=np.unique(J,return_inverse=True); f=f'{name}_{surf}_{k}'
            np.concatenate([P[u],N[u],U[u],L[u],C[u],w[u]],1).astype('<f4').tofile(OUT+f+'.v'); o[u].astype('<i4').tofile(OUT+f+'.b'); inv.astype('<i4').tofile(OUT+f+'.i')
            meta.append(dict(f=f,name=name,surf=surf,lod=k,n=len(u),tris=len(J)//3,nc=C.shape[1]))
def comps(n,f):
    a=[q[0][0] for q in f for c in q[1:]]; b=[c[0] for q in f for c in q[1:]]; return connected_components(coo_matrix((np.ones(len(a)),(a,b)),shape=(n,n)),False)[1]
def skw(src,M): return np.stack([np.tensordot(w,M[i],1) for i,w in src])
# 나눠 굽기: PART=0/4 … 3/4로 네 개를 함께 돌리고 `bake.py join`으로 합친다. ONLY=이름(정규식)만 다시 굽기
PART,PARTS=map(int,os.environ.get('PART','0/1').split('/')); ONLY=os.environ.get('ONLY','.'); NTH=[0]
def mine(name): NTH[0]+=1; return NTH[0]%PARTS==PART and re.search(ONLY,name)
LAY={} # 옷감 층: 이름 → (번호, 그림 경로, 자를 자리, 방식)
def lay(key,path,box,mode='lum'):
    if key not in LAY: LAY[key]=[len(LAY),path,box,mode]
    return LAY[key]
def lengthen(v,W,V,hip,who,on=None):
    """양복 윗도리를 무릎 위까지 오는 외투로: 허리 아래를 늘이고 조금 벌리며, 늘어난 자락은 다리를 따라가게"""
    v=v.copy(); W=W.copy(); y0=hip+.045; y1=v[who,1].min(); on=who&(v[:,1]<y0)&(np.abs(v[:,0])<.30) if on is None else on; t=np.clip((y0-v[on,1])/(y0-y1),0,1); z0=(v[on,2].min()+v[on,2].max())/2
    d=v[on]; e=t**1.25; d[:,1]=y0-(y0-hip*.53)*(.45*t+.55*e); f=1+.13*e+.02*np.sin(np.arctan2(d[:,0],d[:,2]-z0)*7)*e; d[:,0]*=f; d[:,2]=z0+(d[:,2]-z0)*(f+.10*e)
    from scipy.spatial import ConvexHull # 두 다리와 바지보다 늘 바깥에 있게
    u=np.c_[d[:,0],d[:,2]-z0]; r=np.linalg.norm(u,axis=1)+1e-9; u/=r[:,None]; body=V[np.abs(V[:,0])<.30]; ys=np.linspace(hip*.45,y0+.02,16); R=[]
    for y in ys: q=ConvexHull(body[np.abs(body[:,1]-y)<.03][:,[0,2]]-[0,z0]).equations; c=u@q[:,:2].T; R.append(np.where(c>1e-6,-q[:,2]/np.maximum(c,1e-6),9).min(1))
    R=np.array(R); j=np.clip((d[:,1]-ys[0])/(ys[1]-ys[0]),0,14.999); i=j.astype(int); n=np.arange(len(d)); need=R[i,n]*(1-j+i)+R[i+1,n]*(j-i)+.012+(.017+.017*ss(.2,.9,u[:,1]))*ss(0,.4,t); r2=np.maximum(r,need); d[:,0]=u[:,0]*r2; d[:,2]=z0+u[:,1]*r2; v[on]=d
    a=.80*np.clip((hip*.98-d[:,1])/(hip*.40),0,1)**.8; L=ss(-.09,.09,d[:,0]); w=np.zeros((on.sum(),NB)); w[:,0]=1-a; w[:,3]=a*(1-L); w[:,5]=a*L; b=ss(0,.35,t)[:,None]; W[on]=W[on]*(1-b)+w*b
    return v,W,on
def garment(part,s,spec,off=0,cut=None):
    """옷 한 벌에서 덩어리 몇 개를 골라 넣기. spec=(폴더, {덩어리번호들:(부위, 층이름, 방식)})"""
    path,groups=spec[:2]; how=spec[2] if len(spec)>2 else ''; V=S[s]['V']; v,t,f,src,dele=fit(path,V*10); v=v*.1; h=fit(path,S[s]['H']*10)[0]*.1; k=comps(len(v),f); W=skw(src,WT)
    if how=='long': # 살집 있는 몸에 맞춘 것도 똑같이 늘여야 자락이 찢어지지 않는다
        who=np.isin(k,[i for q in groups if q for i in q if groups[q][1].startswith(('suit3','dbl','slick')) and groups[q][1]!='dblc']); hip=S[s]['B'][0,1,3]; W0=W; v,W,on=lengthen(v,W0,V,hip,who); h=lengthen(h,W0,S[s]['H'],hip,who,on)[0]
    N=normals(v,f)
    if off: v=v+N*off*(ss(.86,.98,v[:,1])[:,None] if off<0 else 1)
    fat=((h-v)*N).sum(1); cus=np.c_[fat,v]
    for ids,(slot,key,mode) in groups.items():
        F=[q for q in f if (ids==() or k[q[0][0]] in ids) and (cut is None or (lambda y:cut[0]<y<cut[1])(np.mean([v[c[0]][1] for c in q])))]
        u=np.array([t[c[1]] for q in F for c in q]); u=np.c_[u[:,0],1-u[:,1]]; bx=(u.min(0)-.004,u.max(0)+.004); L=lay(key,path if os.path.isdir(path) else os.path.dirname(path),bx,mode)
        part.add(v-N*.008 if key.startswith('sock') else v,N,t,F,W,cus,L[0],slot,lambda U,b=L[2]:(U-b[0])/(b[1]-b[0]))
    return set(dele)
def grid(p,P,W,layer,slot,flip=False,closed=False,T=None):
    """점 격자 P[a][b]를 천 조각으로 넣기"""
    A_,B_=P.shape[:2]; V=P.reshape(-1,3); T=np.array([(b/(B_-1)*.5+.2,a/(A_-1)*.5+.2) for a in range(A_) for b in range(B_)]) if T is None else T; F=[]
    for a in range(A_-1):
        for b in range(B_-1): q=[a*B_+b,a*B_+b+1,(a+1)*B_+b+1,(a+1)*B_+b]; F.append([(i,i) for i in (q[::-1] if flip else q)])
    N=normals(V,F)
    if closed: N=N.reshape(A_,B_,3); N[:,0]=N[:,-1]=(N[:,0]+N[:,-1]); N=N.reshape(-1,3); N/=np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-9)
    p.add(V,N,T,F,W(V),np.c_[np.zeros(len(V)),V],layer,slot)
def hoodie(p,s,strap=True,pocket=True):
    """주인공: 뒤로 늘어진 모자, 앞주머니, 끈, 배낭 끈"""
    from scipy.interpolate import LinearNDInterpolator
    G=np.concatenate(p.P); GN=np.concatenate(p.N); GW=np.concatenate(p.W); tr=cKDTree(G); W=lambda V:GW[tr.query(V)[1]]; pl=lay('plain','plain',(np.zeros(2),np.ones(2)),'plain')[0]; nk=S[s]['B'][14,:,3]; ch=np.zeros((1,NB)); ch[0,1]=1; WC=lambda V:np.repeat(ch,len(V),0)
    th=np.linspace(-.20,2*np.pi+.20,53); ph=np.linspace(0,2*np.pi,21); P=np.zeros((53,21,3)) # 앞에서 왼쪽 자락이 오른쪽 자락을 덮으며 여며진다
    for i,t in enumerate(th):
        w=(1-np.cos(t))/2; e=ss(0,.42,min(t-th[0],th[-1]-t)); fr=(1-ss(.0,.16,w)); h=.024+.070*w**1.5; k=(.0085+.031*w**.8)*(.35+.65*e); fold=1+.09*np.sin(t*7+.6)*w+.05*np.sin(t*13)*w**.5
        c=nk+np.array([np.sin(t)*(.074+.031*w),-.030+.030*w-h*.55*w-.020*fr,np.cos(t)*(.078+.006*fr)-.012*w+.012+.007*fr*(1 if t>np.pi else -.2)]); o=np.array([np.sin(t),0,np.cos(t)])
        for j,a in enumerate(ph): sag=-.35*np.sin(a)*w; lip=.0035*np.exp(-((a-1.35)/.35)**2)*(1-w*.5); P[i,j]=c+o*((k*fold)*(np.cos(a)+sag+.35)+lip)+np.array([0,(h*(.75+.25*e)*np.sin(a)+.004*np.sin(t*5+a*2)*w),0])
    for e in(0,-1): P[e]=P[e].mean(0)
    grid(p,P,WC,pl,TOP,True,True)
    fr=GN[:,2]>.15; Z=LinearNDInterpolator(G[fr][:,:2],G[fr][:,2]); y0=S[s]['B'][13,1,3]
    u=np.linspace(-1,1,17); v=np.linspace(0,1,9); Q=np.array([[(a*(.135-.05*max(0,b-.35)/.65),y0-.045+.17*b,0) for a in u] for b in v]); Q[...,2]=np.nan_to_num(Z(Q[...,0],Q[...,1]),nan=.1)+.011; Q[0,:,2]-=.012; Q[-1,:,2]-=.012; Q[:,0,2]-=.007; Q[:,-1,2]-=.007; grid(p,Q,W,pl,TOP) if pocket else None
    for sd in(-1,1):
        L=np.array([[(sd*(.022+.007*b+.0045*np.sin(b*5+sd*1.2)*b)+x*(.0024 if b<.86 else .0034),nk[1]-.045-(.125+.012*sd)*b,0) for x in(-1,0,1)] for b in np.linspace(0,1,22)]); L[...,2]=np.nan_to_num(Z(L[...,0],L[...,1]),nan=.1)+np.array([.004,.0085,.004]); grid(p,L[::-1],W,pl,INNER)
        if not strap: continue
        ly=lay('strap','strap',(np.zeros(2),np.ones(2)),'rgb')[0]; ar=GW[:,7:11].sum(1); np.savez('/tmp/mh/strap.npz',G=G,GN=GN,ar=ar,nk=nk) if os.environ.get('DUMP') else 0; P,Nn,t=rucksack.strap(G,GN,ar,sd,nk); c=int(np.argmax((P[:,2]>.05)&(P[:,1]<1.262))); n=len(P) # c: 패드가 끝나고 웨빙이 시작되는 자리
        def rib(i0,i1,w,th,u0,u1,v1,ups,ends=True): # 도톰한 띠: 그림의 u0..u1 칸을 쓴다
            q=np.arange(i0,i1); D=np.gradient(P,axis=0)[q]; D/=np.linalg.norm(D,axis=1,keepdims=True); M=Nn[q]; X=np.cross(D,M); X/=np.linalg.norm(X,axis=1,keepdims=True); M=np.cross(X,D); k=np.linspace(0,1,len(q)); wd=w(k); sec=[(-1,-.9),(-1,.45),(-.9,.86),(-.5,1),(0,1.03),(.5,1),(.9,.86),(1,.45),(1,-.9)]
            A=np.array([[P[q[i]]+X[i]*a*wd[i]+M[i]*(ups+h*th*(min(1,.3+min(i,len(q)-1-i)*.5) if ends else 1)) for a,h in sec] for i in range(len(q))]); T=np.array([(u0+(u1-u0)*(a*.5+.5),1-v1*k_) for k_ in k for a,_ in sec]); grid(p,A,W,ly,ASIS,(np.cross(A[1,4]-A[0,4],A[0,5]-A[0,4])@M[0])>0,T=T)
        rib(0,c+1,lambda k:.0205+.004*np.sin(np.pi*k)-.006*ss(.90,1,k),.0062,.02,.48,.9,.0078); rib(c-2,n,lambda k:np.full(len(k),.0112),.0016,.52,.73,.9,.0068,False); rib(c-1,c+3,lambda k:np.full(len(k),.0165),.0040,.80,.95,.9,.0105)
def rimmed(v,f,L,p):
    """한 장으로 된 머리 덮개의 끝단: 층 번호에 (가장자리에 가까운 정도)*.4를 더해 둔다. hair.gdshader가 그 끝을 가닥으로 성기게 한다"""
    k=comps(len(v),f); big=np.bincount(k).argmax(); k=np.full(len(v),big) if len(v)<1000 else k; w=np.unique(v.round(4),axis=0,return_inverse=True)[1].ravel(); c={}
    for g in f:
        if k[g[0][0]]==big:
            for a,b in zip(g,[*g[1:],g[0]]): c.setdefault(tuple(sorted((w[a[0]],w[b[0]]))),[]).append((a[0],b[0]))
    E=[q[0] for q in c.values() if len(q)==1]; Q=np.concatenate([v[[a for a,_ in E]]*(1-t)+v[[b for _,b in E]]*t for t in np.linspace(0,1,6)]); d,_=cKDTree(Q).query(p.P[0]+p.off); r=1-ss(.001,.020,d); r*=(cKDTree(v[k==big]).query(p.P[0]+p.off)[0]<1e-4); r*=1 if len(v)>=1000 else 1-ss(.125,.150,p.P[0][:,1]); L=L.astype(float).copy(); L[:,0]+=.4*r; return L
def pic(p):
    if os.path.isfile(p): return p
    q=[x for x in glob.glob(p+'/*.png')+glob.glob(p+'/*.jpg') if not re.search('(?i)norm|nrm|_ao|bump|spec|rough|height|alpha',os.path.basename(x))]; return (q+[None])[0]
def locks(nm,v,f,N,skin,t,path):
    """hairgrow.py가 심은 다발을 그물로. 층 번호의 소수(*.4)는 다발마다 다른 밝기"""
    p=Part(); vv=[];nn=[];tt=[];ff=[];ll=[]
    for C,B,M,w,k,l in hairgrow.grow(nm,v,f,N,skin,t,np.asarray(Image.open(pic(path)).convert('RGBA').resize((1024,1024)),'f4')/255):
        b=len(vv); n=len(C)-1; x=(k+np.array([.03,.97]))/8
        for j in range(n+1):
            h=w/2*(1-.25*(j/n)**2)
            for e in(0,1): vv.append(C[j]+B[j]*h*(2*e-1)); nn.append(M[j]); tt.append((x[e],1-(.01+.97*j/n))); ll.append(l)
        ff+=[[(i,i) for i in (b+j*2,b+j*2+1,b+j*2+3,b+j*2+2)] for j in range(n)]
    W=np.zeros((len(vv),NB)); W[:,2]=1; p.add(np.array(vv),np.array(nn),np.array(tt),ff,W,np.zeros((len(vv),1)),HL('lock'),HAIR); ord_={}
    for q in ff:
        for a,_ in q: ord_.setdefault(a,len(ord_))
    L=p.L[0].astype(float); L[:,0]+=.4*np.array(ll)[list(ord_)]; p.L[0]=L; print('다발',nm,len(vv),len(ff)*2); return p
def joined(a,b):
    nb=a.n
    for x,y in zip((a.P,a.N,a.U,a.L,a.W,a.C),(b.P,b.N,b.U,b.L,b.W,b.C)): x+=y
    a.I+=[i+nb for i in b.I]; a.n+=b.n; return a
def wisps(nm,v,n,f,skin=None):
    """잔머리: 머리 겉에 살짝 뜬 가는 가닥 조각"""
    r=np.random.default_rng(sum(map(ord,nm))); p=Part(); Q=[]
    def card(o,d,m,ln,wd,lift,base=-.0012): # 뿌리 자리, 결 방향, 바깥 방향, 길이, 폭, 끝이 뜨는 높이
        sd=np.cross(d,m); sd/=np.linalg.norm(sd)+1e-9; b=r.normal(0,.12); c=[]
        for k in range(4):
            t=k/3; q=o+(d*t+sd*b*t*t)*ln+m*(lift*t**1.6+base)
            c.append([q-sd*wd/2,q+sd*wd/2])
        Q.append((np.array(c),m))
    A=np.array([[v[c[0]] for c in (q if len(q)==4 else [*q,q[-1]])] for q in f]); M=np.array([n[[c[0] for c in q]].mean(0) for q in f]); M/=np.linalg.norm(M,axis=1,keepdims=True); mid=A.mean(1); ar=np.linalg.norm(np.cross(A[:,2]-A[:,0],A[:,3]-A[:,1]),axis=1)
    op=shade(mid,M,[flat(v,f)],.06,32); w=ar*(op>.75)*(mid[:,1]>-.12)*~((mid[:,2]>.045)&(mid[:,1]<.175)); curl=nm=='afro'; short=nm[:5] in('short','side')
    for i in r.choice(len(f),260 if curl else 170,p=w/w.sum()):
        u=r.random(2); o=(A[i,0]*(1-u[0])+A[i,1]*u[0])*(1-u[1])+(A[i,3]*(1-u[0])+A[i,2]*u[0])*u[1]; m=M[i]; g=np.array([0,-1.,0])+r.normal(0,.9 if curl else .28,3)+[0,0,-.5*(o[1]>.1)]; d=g-m*(g@m); d/=np.linalg.norm(d)+1e-9; card(o,d,m,r.uniform(.02,.035) if curl else r.uniform(.018,.036) if short else r.uniform(.035,.07),r.uniform(.012,.02),r.uniform(.006,.014) if curl else r.uniform(.0005,.0025) if short else r.uniform(.002,.007))
    if skin is not None and not curl: # 이마와 관자놀이: 살에서 돋아 머리카락 쪽으로 눕는 짧은 가닥. 머리가 투구처럼 끊겨 보이지 않게
        sv,sf,sn=skin; hp=np.concatenate([(A[:,0]*(1-a_)+A[:,1]*a_)*(1-b_)+(A[:,3]*(1-a_)+A[:,2]*a_)*b_ for a_ in(.1,.5,.9) for b_ in(.1,.5,.9)]); tr=cKDTree(hp)
        B=np.array([[sv[c[0]] for c in (q if len(q)==4 else [*q,q[-1]])] for q in sf]); K=np.array([sn[[c[0] for c in q]].mean(0) for q in sf]); br=np.linalg.norm(np.cross(B[:,2]-B[:,0],B[:,3]-B[:,1]),axis=1); mb=B.mean(1); br=br*(mb[:,2]>.0)*(mb[:,1]>(.095 if short else .075)); got=0
        for i in r.choice(len(sf),16000,p=br/br.sum()):
            u=r.random(2); o=(B[i,0]*(1-u[0])+B[i,1]*u[0])*(1-u[1])+(B[i,3]*(1-u[0])+B[i,2]*u[0])*u[1]; d,j=tr.query(o)
            if not(.0015<d<(.0048 if short else .0085)) or r.random()<d/.0095: continue
            m=K[i]/np.linalg.norm(K[i]); g=(hp[j]-o)/d+np.array([0,.35,-.35])+r.normal(0,.22,3); g=g-m*(g@m); g/=np.linalg.norm(g)+1e-9; card(o,g,m,d+r.uniform(.008,.018),r.uniform(.0045,.0085),r.uniform(.001,.004),.0009); got+=1
            if got>=(300 if short else 420): break
        print('잔머리',nm,got)
    vv=[];nn=[];tt=[];ff=[]
    for c,m in Q:
        b=len(vv); k=r.integers(8); x=(k+np.array([.04,.96]))/8
        for j in range(4):
            for e in(0,1): vv.append(c[j,e]); nn.append(m); tt.append((x[e],1-(.02+.96*j/3)))
        ff+=[[(i,i) for i in (b+j*2,b+j*2+1,b+j*2+3,b+j*2+2)] for j in range(3)]
    W=np.zeros((len(vv),NB)); W[:,2]=1; p.add(np.array(vv),np.array(nn),np.array(tt),ff,W,np.zeros((len(vv),1)),HL('wisp'),HAIR); return p
def bite(r):
    """이는 뼈에 박혀 있다: 윗니는 움직이지 않고, 아랫니와 혀는 턱과 함께 통째로 돈다. (이를 하나씩 얼굴 살에 맞추면 윗니까지 늘어난다)"""
    v,f,c=r[0],r[3],r[5]; k=comps(len(v),f); j=4+3*list(DX).index('jaw'); d=c[:,j:j+3].copy(); big=np.bincount(k).argmax(); m=np.array([np.abs(d[k==i]).max() for i in range(k.max()+1)]); tooth=(k!=big); low=tooth&(m[k]>.010)
    a=v[low]; b=a+d[low]; ca,cb=a.mean(0),b.mean(0); u,_,w=np.linalg.svd((a-ca).T@(b-cb)); R=(w.T@np.diag([1,1,np.sign(np.linalg.det(w.T@u.T))])@u.T); w=np.where(tooth,low,ss(.007,.012,np.abs(d).max(1)))[:,None]
    c[:,4:4+3*len(DX)]=0; c[:,j:j+3]=((v-ca)@R.T+cb-v)*w
    v[:,1]-=.0045*(1-w[:,0]); z=v[tooth,2].max(); c[:,1]=ss(z-.034,z-.006,v[:,2]) # 윗니가 윗입술 아래로 조금 보이게. 안쪽 이는 입 안 그늘에 잠긴다
HB=[] # 머리와 몸이 갈리는 선: 목 관절 높이
def zone(s):
    V=S[s]['V']; nk=S[s]['B'][14,:,3]; w=WT; hd=w[:,2]+w[:,14]; return hd
def main_mesh():
    meta=[]; rigs={}
    for s in 'mf':
        V,N,H=S[s]['V'],S[s]['N'],S[s]['H']; fat=((H-V)*N).sum(1); cus=np.c_[fat,V]; hd=zone(s); low=WT[:,[0,3,4,5,6,11,12,23,24]].sum(1)
        body=[q for q,g in zip(BF,BG) if g=='body']; isH=lambda q:np.mean([hd[c[0]] for c in q])>.5; isL=lambda q:np.mean([low[c[0]] for c in q])>.5
        HF=[q for q in body if isH(q)]; LF=[q for q in body if not isH(q) and isL(q)]; TF=[q for q in body if not isH(q) and not isL(q)]
        seam=set(c[0] for q in HF for c in q)&set(c[0] for q in TF for c in q)
        BO=flat(V,body)
        for nm,(sex,parts,hide) in TOPS.items():
            if s not in sex: continue
            p=Part(); de=set()
            for g in parts: de|=garment(p,s,g,OFF.get(nm,.003),CUT.get(nm))
            if nm in('hood','hoodp'): p.L[0]=p.L[0]+[0,.5] # 도톰한 천(골지 단)이라는 표시
            if nm in('hood','hoodp','rain'): hoodie(p,s,nm=='hood',nm!='rain')
            de|=set(np.where(hide(V,WT,S[s]))[0]) if hide else set()
            if nm=='polo': ny=jt(V,'neck_01')[1]; de-=set(np.where((V[:,1]>ny-.045)|(V[:,1]>ny-.16)*(V[:,2]>0)*(abs(V[:,0])<.045))[0]) # 벌어진 깃 안쪽의 뒷목 살은 남긴다
            p.add(V,N,BT,[q for q in TF if not all(c[0] in de for c in q)],WT,cus,0,SKIN); p.done(f'{s}_top_{nm}','a',((1,0),(.3,.02),(.07,.08)),meta,[BO])
        for nm,(sex,parts,cut,hide) in BOTTOMS.items():
            if s not in sex: continue
            p=Part(); de=set()
            for i,g in enumerate(parts): de|=garment(p,s,g,-.007 if i==0 else 0,(cut if isinstance(cut,tuple) else (cut,9)) if cut and i==0 else None)
            if cut and not isinstance(cut,tuple): de={i for i in de if V[i][1]>cut+.03 or V[i][1]<.12}
            de|=set(np.where(hide(V,WT,S[s]))[0]) if hide else set()
            p.add(V,N,BT,[q for q in LF if not all(c[0] in de for c in q)],WT,cus,0,SKIN); lift=-min(x[:,1].min() for x in p.P); p.done(f'{s}_bot_{nm}','a',((1,0),(.3,.02),(.07,.08)),meta,[BO]); rigs.setdefault('lift',{})[f'{s}_{nm}']=float(lift)
        # 머리카락이 닿는 자리(두피)와 수염 자리
        R=S[s]['R']; B=S[s]['B']; ho=B[2,:,3]; hv=np.array(sorted(set(c[0] for q in HF for c in q)))
        tr=cKDTree(fit(A+'hair/short02',V*10)[0]*.1); d,_=tr.query(V); up=ss(ho[1]+.02,ho[1]+.07,V[:,1]); scalp=(1-ss(.008,.02,d))*up; scalp*=(1-ss(.055,.075,V[:,2]-ho[2])*(1-ss(ho[1]+.135,ho[1]+.155,V[:,1])))
        scalp=np.maximum(scalp,ss(ho[1]+.165,ho[1]+.18,V[:,1]))
        scalp=np.maximum(scalp,ss(ho[1]+.015,ho[1]+.045,V[:,1])*(1-ss(-.035,-.01,V[:,2]-ho[2]))) # 뒤통수는 머리카락 사이로 살이 비치지 않게
        if 1: # 짧게 깎은 머리의 이마 선: 구레나룻에서 관자놀이를 지나 이마 위까지 매끈하게 (머리카락 그물과의 거리로 정하면 관자놀이가 얼룩진다)
            h=V[:,1]-ho[1]; zf=np.interp(h,[.02,.05,.075,.095,.11,.125,.14],[.028,.036,.054,.060,.068,.086,.115]); zf=zf-(.010 if s=='f' else 0); sc=up*(1-ss(zf-.012,zf+.008,V[:,2]-ho[2]))*(1-ss(.020,.034,d)*(h<.10)); sc=np.maximum(sc,ss(.135,.148,h)); sc=np.maximum(sc,ss(-.040,-.012,h)*(1-ss(-.060,-.030,V[:,2]-ho[2]))); scalp=sc if s=='m' else np.maximum(scalp,sc)*(1-ss(.0,.0055,cKDTree(fit(HAIRS['pony'][1],V*10)[0]*.1).query(V)[0]))*(1-(1-ss(.0,.02,h))*ss(-.085,-.06,V[:,2]-ho[2])) # 여자는 묶은 머리의 관자놀이가 비지 않게 더하기만 한다
        bt=cKDTree(fit(X+'bodyparts05/'+[os.path.relpath(p,X+'bodyparts05') for p in glob.glob(X+'bodyparts05/**/*sigmund*.mhclo',recursive=True)][0],V*10)[0]*.1); beard=1-ss(.002,.034,bt.query(V)[0])
        for nm,(sex,path,_a,_b) in HAIRS.items(): # 어느 머리를 얹어도 이마 선이 뜨거나 묻히지 않게
            if s in sex and nm not in('bangs','braid'): d=np.minimum(d,cKDTree(fit(path,V*10)[0]*.1).query(V)[0]+.004)
        ab=(1-ss(.010,.035,d))*up; lo=ss(jt(V,'neck_01')[1]+.005,jt(V,'neck_01')[1]+.085,V[:,1]); mask=(lo*(1-ab))[:,None]
        bx=(np.zeros(2),np.ones(2)); lay('eye',A+'eyes/materials/brown_eye.png',bx,'rgb'); lay('eyeb',A+'eyes/materials/blue_eye.png',bx,'rgb'); lay('teeth',A+'teeth/teeth_base',bx,'rgb')
        for fc in FACES.values():
            if fc['s']==s: HL(fc.get('brow','eyebrow001')); HL('eyelashes02')
        for nm,fc in FACES.items():
            if fc['s']!=s or not mine('face_'+nm): continue
            FV=ground(shape(**(BODY[s]|dict(race=fc['race'],old=fc.get('old',0),weight=fc.get('weight',BODY[s]['weight']))),detail={k:w*(1.8 if s=='f' and 'brow' in k else 1) for k,w in REST.items()}|fc.get('d',{}))); FV=al(FV,V); W2=V+(FV-V)*mask
            helper=np.ones(len(V),bool); helper[[c[0] for q in body for c in q]]=False # 눈, 이빨 같은 도움 점은 얼굴을 그대로 따라감
            W2[helper]=(V+(FV-V)*np.where(lo>.5,1,0)[:,None])[helper]; NN=normals(W2,BF); sm=np.array(list(seam)); NN[sm]=N[sm]
            Dd=[DX[k]*mask for k in EXPR]
            for i,k in enumerate(DX): Dd[i][helper]=DX[k][helper]
            Nd=[normals(W2+Dd[list(EXPR).index(k)],BF)-normals(W2,BF) for k in NORM]
            def cu(Dl,o,Nl=None): return np.concatenate([np.stack(o,1),*Dl,*(Nl or [np.zeros_like(Dl[0])]*len(NORM))],1)
            p=Part(); lip=np.zeros(len(V)); p.add(W2,NN,BT,HF,WT,cu(Dd,[fat,scalp,beard,lip],Nd),SKINS[fc['skin']][0],SKIN)
            def small(folder,slot,key,mode,bone=None,keep=None):
                v,t,f,src,_=fit(folder,W2*10); v=v*.1
                if bone: f=[q for q in f if not(np.mean([t[c[1]][0] for c in q])>.86 and np.mean([t[c[1]][1] for c in q])<.14)] # 투명한 각막은 뺀다
                if keep is not None: f=[q for q in f if keep(np.mean([v[c[0]] for c in q],0))]
                dl=[]
                for i,k in enumerate(DX): dl.append(fit(folder,(W2+Dd[i])*10)[0]*.1-v)
                z=np.zeros(len(v)); W=np.zeros((len(v),NB)); W[:,2]=1
                if bone: W[:]=0; W[np.arange(len(v)),np.where(v[:,0]<0,25,26)]=1; dl=[x*0 for x in dl]
                return v,normals(v,f),t,f,W,cu(dl,[z,z,z,z])
            bx=(np.zeros(2),np.ones(2)); r=small(A+'eyes/high-poly',EYE,'eye','rgb',True); L=lay('eye',A+'eyes/materials/brown_eye.png',bx,'rgb'); lay('eyeb',A+'eyes/materials/blue_eye.png',bx,'rgb'); p.add(*r[:4],r[4],r[5],L[0],EYE)
            r=small(A+'teeth/teeth_base',TEETH,'teeth','rgb',keep=lambda c:c[2]>S[s]['B'][2,2,3]+.045); bite(r); L=lay('teeth',A+'teeth/teeth_base',bx,'rgb'); p.add(*r[:4],r[4],r[5],L[0],TEETH)
            p.done(f'face_{nm}','a',((1,0),(.3,.02),(.06,.1)),meta,[flat(V,TF)])
            q=Part(); r=small(BR+fc.get('brow','eyebrow001'),BROW,'',''); q.add(*r[:4],r[4],r[5],HL(fc.get('brow','eyebrow001')),BROW); r=small(A+'eyelashes/eyelashes02',BROW,'',''); q.add(*r[:4],r[4],r[5],HL('eyelashes02'),HAIR); q.done(f'face_{nm}','h',((1,0),(.4,.02)),meta)
        for nm,(sex,path,k,_) in HAIRS.items():
            if s not in sex: continue
            v,t,f,src,_=fit(path,V*10); v=v*.1; N2=normals(v,f); ctr=ho+[0,.09,.0]; o=v-ctr; o/=np.linalg.norm(o,axis=1,keepdims=True); N2=np.where((N2*o).sum(1,keepdims=True)<0,-N2,N2); N2=N2*.45+o*.55; N2/=np.linalg.norm(N2,axis=1,keepdims=True)
            p=Part(); p.off=ho; W=np.zeros((len(v),NB)); W[:,2]=1; p.add(v-ho,N2,t,f,W,np.zeros((len(v),1)),HL(nm),HAIR); p.L[0]=rimmed(v,f,p.L[0],p) if nm in('side','short04') else p.L[0]; ex=wisps(nm,v-ho,N2,f,None if hairgrow.STYLE.get(nm,{}).get('rim') else (V-ho,HF,N))
            if nm in hairgrow.STYLE and re.search(ONLY,f'{s}_hair_{nm}'):
                ex=joined(ex,locks(nm,v-ho,f,N2,(V[hv]-ho,N[hv]),t,path))
                if hairgrow.STYLE[nm]['keep']=='big': kk=comps(len(v),f); gb=np.bincount(kk).argmax(); p=Part(); p.off=ho; p.add(v-ho,N2,t,[q for q in f if kk[q[0][0]]==gb],W,np.zeros((len(v),1)),HL(nm),HAIR)
            p.done(f'{s}_hair_{nm}','h',((1,0),(.3,.03)),meta,[flat(V-ho,HF)],ex)
        rigs[s]=dict(R={k:(float(v) if np.ndim(v)==0 else [float(x) for x in v]) for k,v in R.items()},B=B.round(6).tolist()); print(s,{k:np.round(v,3).tolist() for k,v in R.items()})
    json.dump(dict(meta=meta,rigs=rigs,layers={k:v[0] for k,v in LAY.items()},faces={k:dict(s=f['s'],skin=SKINS[f['skin']][0],tone=f['tone'],old=f.get('old',0),race=f['race']) for k,f in FACES.items()}),open(OUT+(f'meta_{PART}.json' if PARTS>1 else 'meta.json'),'w'))
    json.dump({k:[v[0],v[1],[list(map(float,b)) for b in v[2]],v[3]] for k,v in LAY.items()},open(OUT+'lay.json','w'))
    for m in meta: print(m['f'],m['n'],m['tris'])
HK=[]
def HL(k):
    if k=='lock': return 18 # 머리카락 다발(hairgrow.py)은 늘 마지막 층
    if k not in HK: HK.append(k); json.dump(HK,open(OUT+'hk.json','w'))
    return HK.index(k)
def join():
    M=[json.load(open(p)) for p in sorted(glob.glob(OUT+'meta_*.json'))]; old=json.load(open(OUT+'meta.json'))['meta'] if os.path.exists(OUT+'meta.json') else []; new=[q for m in M for q in m['meta']]; got={q['f'] for q in new}; M[0]['meta']=[q for q in old if q['f'] not in got and ONLY!='.']+new; M[0]['rigs']['lift']={k:v for m in M for k,v in m['rigs']['lift'].items()}
    json.dump(M[0],open(OUT+'meta.json','w')); print('부품',len(M[0]['meta']))
if __name__=='__main__':
    if len(sys.argv)<2 or 'mesh' in sys.argv: main_mesh()
    if 'join' in sys.argv: join()
# ---------- 그림 묶음 ----------
def crop(im,b,size):
    w,h=im.size; W,H=size; x0,y0,x1,y1=b[0][0]*w,b[0][1]*h,b[1][0]*w,b[1][1]*h; n=max(1,round((x1-x0)/W),round((y1-y0)/H))
    return im.transform((W*n,H*n),Image.AFFINE,((x1-x0)/(W*n),0,x0,0,(y1-y0)/(H*n),y0),Image.BICUBIC).resize(size,Image.BOX) if n>1 else im.transform(size,Image.AFFINE,((x1-x0)/W,0,x0,0,(y1-y0)/H,y0),Image.BICUBIC)
def lum(a): return a[...,:3]@np.array([.3,.59,.11])
def straps(Z):
    """어깨끈 그림: 왼쪽 절반 = 누빈 패드(그물 천, 테두리 띠, 실땀), .52~.73 = 짠 웨빙, .8~ = 플라스틱 버클. 제곱근 색"""
    y,x=np.mgrid[0:Z,0:Z]; u=x/Z; v=y/Z; r=np.random.default_rng(3); g=np.asarray(Image.fromarray((r.random((Z,Z))*255).astype('u1')).filter(ImageFilter.GaussianBlur(7))).astype('f4')/255; g=(g-g.mean())/g.std(); a=np.zeros((Z,Z,3)); q=(u-.02)/.46; e=np.minimum(q,1-q); base=np.array([.20,.235,.265])
    m=.90+.16*np.sin(x*2*np.pi/6)*np.sin(y*2*np.pi/6+np.pi*((x//6)%2))+.05*g; p=base*m[...,None]; bd=ss(.155,.145,e); tw=.80+.10*np.sin((x+y)*2*np.pi/5); p=p*(1-bd[...,None])+np.array([.135,.15,.165])*tw[...,None]*bd[...,None]; p*=(1-.45*np.exp(-((e-.150)/.012)**2))[...,None]; st=np.exp(-((e-.085)/.011)**2)*(((v*64)%1)<.62); p=p*(1-st[...,None])+np.array([.40,.43,.45])*st[...,None]
    qb=abs(((v*3.2)%1)-.5); p*=(1-.30*np.exp(-(qb/.018)**2)*(e>.15))[...,None]; w=(.155+.05*np.sin(y*2*np.pi/5+np.where((x//5)%2,np.pi,0))+.012*g)*(1-.35*np.exp(-((np.minimum((u-.52)/.21,1-(u-.52)/.21)-.12)/.03)**2)); a[:]=w[...,None]*np.array([1,1.06,1.12]); a=np.where((u<.5)[...,None],p,a); bk=np.array([.11,.115,.12])*(1+.05*g[...,None]); return np.where((u>.77)[...,None],bk,a)
def cloth():
    LY=json.load(open(OUT+'lay.json')); n=len(LY); Z=768; NC=6; sheet=Image.new('RGB',(Z*NC,Z*-(-n//NC)))
    for k,(i,p,b,mode) in LY.items():
        if k=='strap': sheet.paste(Image.fromarray((straps(Z)*255).clip(0,255).astype('u1')),(Z*(i%NC),Z*(i//NC))); continue
        if mode=='plain':
            r=np.random.default_rng(3); h=np.asarray(Image.fromarray((r.random((Z,Z))*255).astype('u1')).filter(ImageFilter.GaussianBlur(1.0 if mode=='plain' else 1.6))).astype('f4')/255; h=(h-h.mean())/h.std(); g_=.05 if mode=='plain' else .16; nx=.5+np.gradient(h,axis=1)*g_; ny=.5+np.gradient(h,axis=0)*g_; a=np.stack([nx,ny,.5+h*.012],-1) if mode=='plain' else np.stack([.17+h*.015,.2+h*.015,.23+h*.015],-1)
            sheet.paste(Image.fromarray((a.clip(0,1)*255).astype('u1')),(Z*(i%NC),Z*(i//NC))); continue
        d=pic(p); im=Image.open(d).convert('RGB') if d else Image.new('RGB',(Z,Z),(128,)*3); a=np.asarray(crop(im,b,(Z,Z))).astype('f4')/255
        if mode=='rgb': sheet.paste(Image.fromarray((a*255).astype('u1')),(Z*(i%NC),Z*(i//NC))); continue
        fo=p if os.path.isdir(p) else os.path.dirname(p); nf=[x for x in glob.glob(fo+'/*.png') if re.search('(?i)norm|nrm',os.path.basename(x))]; ao=[x for x in glob.glob(fo+'/*_ao*.png')]
        L=lum(a); m=np.median(L[L>.02]) if (L>.02).any() else .5
        if mode in('ao','flat'): L=np.full_like(L,.5)
        else: L=np.clip(L/m,0,2)*.5
        if ao: L=L*(.35+.65*np.asarray(crop(Image.open(ao[0]).convert('L'),b,(Z,Z))).astype('f4')/255)
        if nf and mode!='flat': q=np.asarray(crop(Image.open(nf[0]).convert('RGB'),b,(Z,Z))).astype('f4')/255; nx,ny=q[...,0],q[...,1]
        else:
            h=np.asarray(Image.fromarray((np.clip(L,0,1)*255).astype('u1')).filter(ImageFilter.GaussianBlur(1.2))).astype('f4')/255; gx=np.gradient(h,axis=1); gy=np.gradient(h,axis=0); nx=np.clip(.5-gx*4,0,1); ny=np.clip(.5+gy*4,0,1)
        sheet.paste(Image.fromarray((np.stack([nx,ny,np.clip(L,0,1)],-1)*255).astype('u1')),(Z*(i%NC),Z*(i//NC))); print(k,i,mode,bool(nf),bool(ao))
    sheet.save(DST+'cloth.webp',quality=90,method=2); print('옷감',n)
def gear():
    """머리에 쓰는 것: 모자와 안경을 머리뼈 자리(figure.gd의 Rig.hat)에 맞춰 놓고 점, 법선, 밝기, 면으로"""
    R=S['m']['R']; B=S['m']['B'][2,:,3]; e=(np.array(R['eye0'])+np.array(R['eye1']))/2-[0,.14,.078]; o={}
    for nm,(path,mode) in GEAR.items():
        v,t,f,_,_=fit(path,S['m']['V']*10); v=v*.1-B-e+[0,.014 if nm=='cloche' else 0,0]; N=normals(v,f); L=np.ones(len(v)); d=pic(path)
        if mode=='lum' and d:
            a=lum(np.asarray(Image.open(d).convert('RGB')).astype('f4')/255); h,w=a.shape; k={c[0]:c[1] for q in f for c in q}; L=np.array([a[int((1-t[k[i]][1])%1*(h-1)),int(t[k[i]][0]%1*(w-1))] if i in k else 0 for i in range(len(v))]); L=np.clip(L/max(np.median(L),.02),.25,1.3)
        tri=[(q[0][0],q[j][0],q[j+1][0]) for q in f for j in range(1,len(q)-1)]; o[nm]=[v.round(5).ravel().tolist(),N.round(4).ravel().tolist(),L.round(3).tolist(),np.array(tri).ravel().tolist()]; print(nm,len(v),len(tri))
    V,N,C,U,F=rucksack.bag(); X=S['m']['V']; body=[q for q,g in zip(BF,BG) if g=='body']; C[:,0]=shade(V,N,[(V,F),flat(X+S['m']['N']*.02,body)]); q=F.ravel(); print('배낭',len(V),len(F)); o['kit']=[(V-rucksack.O).round(5).ravel().tolist(),N.round(4).ravel().tolist(),C.round(4).ravel().tolist(),F.ravel().tolist(),U.round(4).ravel().tolist()]
    json.dump(o,open(OUT+'gear.json','w'))
HX=(.6345,.18,.9995,.8675) # 피부 그림에서 머리 자리
def skins():
    n=len(SKINS); w,h=768,1408; f=Image.new('RGB',(w*n,h)); bw,bh=512,672; bd=Image.new('RGB',(bw*n,bh)); mean=[]
    y,x=np.mgrid[0:bh,0:bw]; u=x/bw*.76; v=y/bh
    k=np.maximum(ss(.12,.17,u)*(1-ss(.60,.65,u))*ss(.13,.19,v)*(1-ss(.47,.5,v)),np.clip(ss(.1,.16,u)*(1-ss(.6,.66,u))*ss(.44,.47,v)*(1-ss(.6,.66,v)),0,1))[...,None] # 옷 밑 살은 색만 남기고 지운다
    from PIL import ImageDraw # 몸이 쓰지 않는 자리와 골반 아래도 지운다
    um=Image.new('L',(bw,bh)); dr=ImageDraw.Draw(um)
    for q,g in zip(BF,BG):
        if g=='body': dr.polygon([(BT[b][0]/.76*bw,(1-BT[b][1])*bh) for a,b in q],fill=255)
    um=np.asarray(um.filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.GaussianBlur(1.5))).astype('f4')/255; hip=ss(.22,.27,u)*(1-ss(.50,.55,u))*ss(.58,.62,v)*(1-ss(.70,.76,v))
    k=np.maximum(k,np.maximum(1-um,hip)[...,None])
    for nm,(i,p) in SKINS.items():
        im=Image.open(pic(p)).convert('RGB'); f.paste(crop(im,((HX[0],HX[1]),(HX[2],HX[3])),(w,h)),(w*i,0)); a=np.asarray(crop(im,((0,0),(.76,1)),(bw,bh))).astype('f4')
        t=a[int(.72*bh):int(.8*bh),int(.2*bw):int(.28*bw)].reshape(-1,3).mean(0); s2=a[int(.16*bh):int(.2*bh),int(.42*bw):int(.55*bw)].reshape(-1,3).mean(0); flat=s2+(t-s2)*ss(.2,.62,v)[...,None]
        bd.paste(Image.fromarray((a*(1-k)+flat*k).clip(0,255).astype('u1')),(bw*i,0)); q=a[int(.16*bh):int(.2*bh),int(.42*bw):int(.55*bw)].reshape(-1,3).mean(0); mean.append([round(float(c)/255,3) for c in q])
    f.save(DST+'face.webp',quality=90,method=2); bd.save(DST+'skin.webp',quality=88,method=2); json.dump(mean,open(OUT+'skin.json','w')); print('피부',n,mean)
def hair():
    HK=json.load(open(OUT+'hk.json')); assert len(HK)==18; HK.append('lock'); Z=1024; NC=5; sh=Image.new('RGBA',(Z*NC,Z*-(-len(HK)//NC)))
    for i,k in enumerate(HK):
        if k=='lock': # 다발 여덟 가지: 뿌리는 촘촘하고 끝으로 갈수록 갈라지고 가늘어진다
            from PIL import ImageDraw
            r=np.random.default_rng(11); a=Image.new('L',(Z*2,Z*2)); g=Image.new('L',(Z*2,Z*2),110); da,dg=ImageDraw.Draw(a),ImageDraw.Draw(g)
            for q in range(8):
                tuft=r.uniform(.2,.8,4)
                for _ in range(64 if q<4 else 26):
                    x=r.uniform(.10,.90); t=tuft[np.argmin(abs(tuft-x))]; e=x+(t-x)*r.uniform(.25,.75)+r.normal(0,.035); b=r.normal(0,.035); ln=1-.42*r.random()**1.6; l=int(np.clip(r.normal(128,34),48,225)); y=np.linspace(0,ln,40); y0=(.16 if q<4 else .34)*r.random()**1.5; X=(q+np.clip(x+(e-x)*y**1.3+b*np.sin(y*3.1),.03,.97))/8*Z*2; w0=r.uniform(4.5,9)
                    for j in range(39):
                        if y[j]<y0: continue
                        wd=max(2,round(w0*(1-(j/39)**2*.8)*min(1,.3+(y[j]-y0)*9))); s_=[(X[j],y[j]*Z*2),(X[j+1],y[j+1]*Z*2)]; da.line(s_,fill=255,width=wd); dg.line(s_,fill=l,width=wd+2)
            g=g.resize((Z,Z),Image.BOX); a=a.resize((Z,Z),Image.BOX); sh.paste(Image.merge('RGBA',(g,g,g,a)),(Z*(i%NC),Z*(i//NC))); continue
        if k=='wisp': # 잔머리 조각 여덟 가지: 뿌리(위)에서 끝(아래)으로 가늘어지는 가닥
            from PIL import ImageDraw
            r=np.random.default_rng(5); a=Image.new('L',(Z*2,Z*2)); g=Image.new('L',(Z*2,Z*2),110); da,dg=ImageDraw.Draw(a),ImageDraw.Draw(g)
            for q in range(8):
                for _ in range(15):
                    x=r.uniform(.2,.8); e=x+r.normal(0,.16); b=r.normal(0,.1); ln=r.uniform(.5,1); l=int(r.uniform(105,175)); y=np.linspace(0,ln,28); X=((q+np.clip(x+(e-x)*y+b*np.sin(y*3.1),.05,.95))/8*Z*2)
                    for j in range(27): wd=max(2,round(6.5*(1-j/27)*min(1,.35+j/7))); s_=[(X[j],y[j]*Z*2),(X[j+1],y[j+1]*Z*2)]; da.line(s_,fill=255,width=wd); dg.line(s_,fill=l,width=wd+6)
            g=g.resize((Z,Z),Image.BOX); a=a.resize((Z,Z),Image.BOX); sh.paste(Image.merge('RGBA',(g,g,g,a)),(Z*(i%NC),Z*(i//NC))); continue
        p=HAIRS[k][1] if k in HAIRS else (A+'eyelashes/'+k if 'lash' in k else BR+k); im=Image.open(pic(p)).convert('RGBA').resize((Z,Z),Image.BOX if 1 else 0); a=np.asarray(im).astype('f4')/255; Q={'short02':(.82,.96),'long01':(.82,.96),'short01':(0,.96),'afro':(0,0),'braid':(0,0),'pony':(.82,0)}.get(k)
        if Q: x,y=int(Q[0]*Z),int(Q[1]*Z); a=a.copy(); a[y:y+int(.04*Z),x:x+int(.18*Z)]=0 # 쓰이지 않는 구석의 글자
        L=lum(a)
        if k=='long01': # 양쪽 머리 사이의 새까만 바탕이 세로 틈으로 비친다: 옆의 가닥을 옮겨 메운다
            for d in(.17,-.17,.34,.5): q=L<.10; L=np.where(q,np.roll(L,int(d*Z),1),L)
        al=a[...,3]; m=np.average(L,weights=al+1e-6)
        blur=lambda q:np.asarray(Image.fromarray((np.clip(q,0,1)*255).astype('u1')).filter(ImageFilter.GaussianBlur(6))).astype('f4')/255
        sm=4 if k in('long01','pony','bun','waves') else 9 # 그림에 미리 그려진 윤기 띠는 지운다 (윤기는 셰이더가 낸다)
        big=lambda q:np.asarray(Image.fromarray((np.clip(q,0,1)*255).astype('u1')).resize((128,128),Image.BOX).filter(ImageFilter.GaussianBlur(sm)).resize((Z,Z),Image.BILINEAR)).astype('f4')/255; lo=big(L*al)/np.maximum(big(al),.03); L=np.where(al>.05,L*(m/np.maximum(lo,.02))**(.92 if sm<9 else .75),L); m=np.average(L,weights=al+1e-6) # 넓은 얼룩은 고르게
        L=np.where(al>.05,np.clip(L/max(m,.02)*.5,0,1),np.clip(blur(L/max(m,.02)*.5*al)/np.maximum(blur(al),.02),0,1)); sh.paste(Image.fromarray((np.stack([L,L,L,al],-1)*255).astype('u1')),(Z*(i%NC),Z*(i//NC)))
    sh.save(DST+'hair.webp',quality=88,method=2,exact=True); print('머리',HK)
if __name__=='__main__':
    for k,f in (('gear',gear),('cloth',cloth),('skin',skins),('hair',hair)):
        if k in sys.argv: f()
