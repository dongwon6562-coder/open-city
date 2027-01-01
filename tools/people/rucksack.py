"""주인공의 배낭: 몸통(천 판, 파이핑, 지퍼, 주머니, 옆 끈, 손잡이)과 어깨끈. bake.py의 gear와 hoodie가 부른다.
점마다 색 = (그늘, 재질 번호/16, 바느질 골에 가까운 정도), UV = (길이 m, 폭 -1..1). 재질: 0 겉천 1 밑판 2 끈 3 지퍼 4 플라스틱 5 쇠 6 등판 7 그물 8 가죽 표 9 끈 고리"""
import numpy as np
from scipy.spatial import cKDTree
ss=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((np.asarray(x,float)-a)/(b-a),0,1))
O=np.array([0,1.037,.0307]) # figure.gd의 Rig.gear 자리(기본 자세)
Y0,MID,ARC=1.012,1.315,.142; WID=.143
def prof(s):
    """s 0..1: 밑에서 꼭대기까지 [높이, 반폭, 뒤 z, 앞 z]"""
    s=np.asarray(s,float); k=.60; lo=np.clip(s/k,0,1); up=np.clip((s-k)/(1-k),0,1)*np.pi/2
    y=np.where(s<k,Y0+(MID-Y0)*lo,MID+ARC*np.sin(up)); e=1-np.clip(1-(y-Y0)/.034,0,1)**2.4; r=np.sqrt(np.clip(e,0,1))
    w=np.where(s<k,WID*(.955+.045*np.sin(lo*2.4)),WID*(.955+.045*np.sin(2.4))*np.cos(up)**.72)*(.80+.20*r); zb=-.089-.030*ss(1.33,1.47,y)
    D=(.158-.030*ss(1.10,1.42,y)+.012*np.exp(-((y-1.10)/.07)**2))*(.72+.28*r)*(1-.52*np.sin(up)**4); return y,np.maximum(w,.004),zb,zb-D
def S(th,s):
    """th: 0 = +x 옆, 90 = 바깥 앞판, 180 = -x 옆, 270 = 등판 (도)"""
    th=np.radians(np.asarray(th,float)); y,w,zb,zf=prof(s); c,n=np.cos(th),np.sin(th); p=np.where(n>0,2/4.2,2/6.)
    x=np.sign(c)*abs(c)**p*w; h=(zb-zf)/2; z=(zb+zf)/2-np.sign(n)*abs(n)**p*h; front=np.clip(n,0,1)
    fold=.0030*np.sin(y*52+x*21+1.3)*np.sin(x*31-y*14)+.0022*np.sin(y*97-x*44+np.sin(x*40)*1.5); side=np.clip(abs(c),0,1)*.0045*np.sin(y*61+z*38)
    return np.stack([x+np.sign(c)*side*(1-front*.7),y*np.ones_like(x)+.004*np.sin(x*17+.7)*ss(1.2,1.4,y),z-fold*front*1.5-.010*front*np.sin(np.clip((y-Y0)/.3,0,1)*np.pi)],-1)
def nrm(f,a,b,da=.6,db=.006):
    u=f(a+da,b)-f(a-da,b); v=f(a,np.minimum(b+db,1))-f(a,np.maximum(b-db,0)); n=np.cross(u,v); return n/np.maximum(np.linalg.norm(n,axis=-1,keepdims=True),1e-9)
class Bag:
    def __init__(s): s.V=[];s.N=[];s.C=[];s.U=[];s.F=[];s.n=0
    def grid(s,P,mat,seam=None,uv=None,out=None,shut=False):
        A,B=P.shape[:2]; V=P.reshape(-1,3); q=np.arange(A*B).reshape(A,B); a,b,c,d=q[:-1,:-1].ravel(),q[:-1,1:].ravel(),q[1:,1:].ravel(),q[1:,:-1].ravel(); F=np.r_[np.c_[a,b,c],np.c_[a,c,d]]
        fn=np.cross(V[F[:,1]]-V[F[:,0]],V[F[:,2]]-V[F[:,0]]); N=np.zeros_like(V)
        for k in range(3): np.add.at(N,F[:,k],fn)
        if shut: M=N.reshape(A,B,3); M[:,0]=M[:,-1]=M[:,0]+M[:,-1]
        N/=np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-12)
        if out is not None and (N*(out.reshape(-1,3))).sum()<0: N=-N; F=F[:,[0,2,1]]
        m=np.broadcast_to(mat,(A,B)).ravel(); se=np.zeros(A*B) if seam is None else np.broadcast_to(seam,(A,B)).ravel(); U=np.zeros((A*B,2)) if uv is None else uv.reshape(-1,2)
        s.V.append(V);s.N.append(N);s.C.append(np.c_[np.ones(len(V)),m/16,se]);s.U.append(U);s.F.append(F+s.n);s.n+=len(V)
    def strip(s,P,N,w,t,mat,lift=0.,tip=True):
        """P 길을 따라가는 납작한 끈: N 바깥, w 반폭, t 두께"""
        n=len(P); w=np.broadcast_to(w,n); T=np.gradient(P,axis=0); T/=np.linalg.norm(T,axis=1,keepdims=True)+1e-12; B=np.cross(T,N); B/=np.linalg.norm(B,axis=1,keepdims=True)+1e-12; N=np.cross(B,T); L=np.r_[0,np.cumsum(np.linalg.norm(np.diff(P,axis=0),axis=1))]
        sec=[(-1,0),(-1,.7),(-.86,1),(0,1.06),(.86,1),(1,.7),(1,0)]; G=np.array([[P[i]+B[i]*a*w[i]+N[i]*(lift+h*t) for a,h in sec] for i in range(n)]); s.grid(G,mat,uv=np.array([[(L[i],a) for a,_ in sec] for i in range(n)]),out=np.array([[N[i]*.8+B[i]*a*.6 for a,_ in sec] for i in range(n)]))
    def tube(s,P,r,mat,seg=8):
        T=np.gradient(P,axis=0); T/=np.linalg.norm(T,axis=1,keepdims=True)+1e-12; a=np.array([.13,.97,.2]); X=np.cross(T,a); X/=np.linalg.norm(X,axis=1,keepdims=True); Z=np.cross(T,X); an=np.linspace(0,2*np.pi,seg+1); D=np.array([[X[i]*np.cos(q)+Z[i]*np.sin(q) for q in an] for i in range(len(P))]); L=np.r_[0,np.cumsum(np.linalg.norm(np.diff(P,axis=0),axis=1))]
        s.grid(P[:,None]+D*np.broadcast_to(r,len(P))[:,None,None],mat,uv=np.array([[(l,q/np.pi-1) for q in an] for l in L]),out=D,shut=True)
    def box(s,c,X,Y,Z,hw,mat):
        c,X,Y,Z=map(np.asarray,(c,X,Y,Z)); k=np.linspace(0,2*np.pi,17); e=.55; cx=np.sign(np.cos(k))*abs(np.cos(k))**e; cy=np.sign(np.sin(k))*abs(np.sin(k))**e
        R=np.array([[c+X*a*hw[0]*f+Y*b*hw[1]*f+Z*h*hw[2] for a,b in zip(cx,cy)] for f,h in((1,-1),(1,.55),(.86,1),(.0,1))]); s.grid(R,mat,out=R-c+Z*.0)
def along(f,pts,n):
    """(th,s) 꺾은선을 따라 고르게: 자리와 법선"""
    pts=np.array(pts,float); d=np.r_[0,np.cumsum(np.hypot(*(np.diff(pts,axis=0)*[1/60,1]).T))]; t=np.linspace(0,d[-1],n); a=np.interp(t,d,pts[:,0]); b=np.interp(t,d,pts[:,1]); P=f(a,b); N=nrm(f,a,b)
    for _ in range(2): P[1:-1]=(P[:-2]+2*P[1:-1]+P[2:])/4; N[1:-1]=(N[:-2]+2*N[1:-1]+N[2:])/4
    return P,N/np.linalg.norm(N,axis=1,keepdims=True)
def bag():
    b=Bag(); s=np.r_[np.linspace(0,.07,6)[:-1],np.linspace(.07,.6,15)[:-1],np.linspace(.6,1,16)]; th=np.r_[np.linspace(0,180,27)[:-1],np.linspace(180,360,17)]; A,B=np.meshgrid(th,s); P=S(A,B); mid=P.mean((0,1)); up=P-mid
    mat=np.where((A>198)&(A<342),6.,np.where(B<.105,1.,0.)); cr=lambda c,w:np.exp(-((A-c)/w)**2); seam=np.clip(cr(41,7)+cr(139,7)+np.exp(-((B-.105)/.018)**2)*(A<190),0,1); b.grid(P,mat,seam,out=up,shut=True)
    c=P[0].mean(0); R=np.array([P[0]*(1-k)+c*k+[0,-.004*k,0] for k in(0,.5,1)]); b.grid(R,1,out=np.broadcast_to([0,-1.,0],R.shape))
    for a,z in((41,139),): # 앞판 테두리를 두른 파이핑
        Q,N=along(S,[(a,.03),(a,.97),(z,.97),(z,.03)],110); b.tube(Q+N*.0006,.0026,2,7)
    Q,N=along(S,[(8,.30),(10,.90),(40,.985),(140,.985),(170,.90),(172,.30)],120); b.strip(Q,N,.0125,.0018,3,.0006) # 큰 지퍼
    for i,sd in((34,1),(41,-1)): # 지퍼 손잡이: 쇠 고리와 짧은 끈
        o,n=Q[i],N[i]; T=Q[i+1]-Q[i]; T/=np.linalg.norm(T); X=np.cross(T,n); b.box(o+n*.0045,X,T,n,(.0042,.0065,.0028),5); d=np.array([0,-1.,0]); d-=n*(d@n); d/=np.linalg.norm(d); t=np.linspace(0,1,7)[:,None]; b.strip(o+n*(.006+.003*np.sin(t*3))+d*t*.034+T*sd*.004*t,np.repeat(n[None],7,0),.0034,.002,9)
    # 앞주머니: 도톰하게 나온 판, 위쪽에 지퍼
    def pock(t0,t1,s0,s1,h,puff):
        def f(u,v): # u, v 0..1
            e=np.minimum(np.minimum(u,1-u)*(t1-t0)/60,np.minimum(v*1.1,(1-v)*1.5)*(s1-s0)*1.0); rn=np.minimum(1,.55+2.2*np.minimum(np.minimum(u,1-u),.25)); a=t0+(t1-t0)*u; q=s0+(s1-s0)*v; k=ss(0,.030,e); return S(a,q)+nrm(S,a,q,2.5,.02)*(h*k+puff*np.sin(np.pi*u)**.6*np.sin(np.pi*np.clip(v,0,1))**.7*(1-.45*v)+.0016*np.sin(u*23+v*9)*np.sin(v*17-u*5)*k)[...,None]
        return f
    for t0,t1,s0,s1,h,pf,zv in((50,130,.075,.400,.017,.012,.84),(54,126,.455,.690,.007,.007,.80)):
        f=pock(t0,t1,s0,s1,h,pf); u=np.r_[0,.012,.03,.055,np.linspace(.09,.91,25),.945,.97,.988,1]; v=np.r_[0,.02,.05,.09,np.linspace(.15,.70,8),*(zv+np.array([-.055,-.025,0,.025,.055])),.925,.95,.98,1]; U,V=np.meshgrid(u,v); P=f(U,V); edge=np.exp(-(np.minimum(np.minimum(U,1-U)*1.2,np.minimum(V,1-V))/.035)**2); b.grid(P,0,edge,out=np.broadcast_to([0,0,-1.],P.shape))
        g=lambda a,q,f=f:f(a,q); t=np.linspace(.055,.945,44); Q=g(t,np.full(44,zv)); N=nrm(g,t,np.full(44,zv),.01,.02); N=N*.3+[0,0,-.7]; [Q.__setitem__(slice(1,-1),(Q[:-2]+2*Q[1:-1]+Q[2:])/4) for _ in range(6)]; b.strip(Q,N,.0105,.0030,3,.0006); o,n=Q[6],N[6]; b.box(o+n*.004,[1,0,0],np.cross(n,[1,0,0]),n,(.0065,.0042,.0028),5); d=np.array([0,-1.,0]); d-=n*(d@n); k=np.linspace(0,1,7)[:,None]; b.strip(o+n*(.005+.003*np.sin(k*3))+d*k*.03+np.array([.003,0,0])*k,np.repeat(n[None],7,0),.0034,.002,9)
    f=pock(54,126,.455,.690,.007,.007); k=np.array([-1,-.94,-.6,-.3,0,.3,.6,.94,1]); uu=np.linspace(.2,.8,61); xs=f(uu,np.full(61,.40))[:,0]; L=[]
    for y in k: L.append([(lambda q:[x*.036,f(np.array(.5),np.array(.40+y*.115))[1],q[2]-(.0008 if abs(x)==1 or abs(y)==1 else .0030)])(f(np.array(np.interp(-x*.036,-xs,uu)),np.array(.40+y*.115))) for x in k])
    b.grid(np.array(L),8,out=np.broadcast_to([0,0,-1.],(9,9,3)),uv=np.array([[(x,y) for x in k] for y in k])) # 가죽 표(글씨 없음)
    for sg in(1,-1):
        m=lambda a:a if sg>0 else 180-a
        # 물병 주머니(그물), 윗단 고무줄
        def side(a,q): h=.0035+.010*ss(.10,.30,q)*np.sin(np.pi*np.clip((a+36)/66,0,1))**.7; aa=m(a); return S(aa,q)+nrm(S,aa,q,2,.02)*h[...,None]
        a=np.linspace(-36,30,15); q=np.linspace(.035,.315,12); AA,QQ=np.meshgrid(a,q); P=side(AA,QQ); out=np.broadcast_to([sg,0,-.2],P.shape); b.grid(P,7,np.exp(-((QQ-.035)/.02)**2),out=out,uv=np.stack([AA/60*.14,QQ*.45],-1)); Q=side(a,np.full(15,.318)); N=nrm(S,m(a),np.full(15,.318),2,.02); b.strip(Q,N,.0075,.0035,2,-.001)
        # 옆 조임 끈과 버클
        Q,N=along(S,[(m(-38),.47),(m(46),.47)],26); b.strip(Q,N,.0098,.0016,2,.0030); i=11; T=Q[i+1]-Q[i-1]; T/=np.linalg.norm(T); X=np.cross(T,N[i]); b.box(Q[i]+N[i]*.0062,X,T,N[i],(.0135,.021,.0042),4); d=np.array([0,-1.,0]); k=np.linspace(0,1,9)[:,None]; o=Q[i+3]+N[i+3]*.004; b.strip(o+d*k*.075+N[i+3]*(.006*np.sin(k*2.6))+T*.014*k**2,np.repeat(N[i+3][None],9,0),.0092,.0014,2)
    t=np.linspace(0,1,19); x=.036*np.cos(np.pi*(1-t)); h=.030*np.sin(np.pi*t)**.55; b.strip(np.stack([x,1.444+h-.004*abs(x)/.036,np.full(19,-.131)-.010*np.sin(np.pi*t)],-1),np.stack([np.cos(np.pi*(1-t))*.9,np.sin(np.pi*t)+.05,np.full(19,-.05)],-1),.0115,.0040,2) # 손잡이
    for sg in(1,-1): # 밑에서 어깨끈과 만나는 세모 판
        b.strip(np.array([[sg*(.120+.030*k),1.046+.012*k,-.108+.024*k] for k in np.linspace(0,1,6)]),np.repeat([[sg*.35,.2,-1.]],6,0),np.linspace(.026,.013,6),.004,2)
    V,N,C,U,F=(np.concatenate(x) for x in(b.V,b.N,b.C,b.U,b.F)); return V,N,C,U,F
def strap(G,GN,arm,sd,nk):
    """어깨끈의 길: 등 위 → 어깨 → 가슴 → 겨드랑이 밑 → 배낭 밑. [자리, 법선, 반폭, 두께, 재질(0 패드 1 웨빙 2 버클), 길이 비율]"""
    k=(arm<.45)&(abs(G[:,0])<.24); Q=G[k]; ar_=arm[k]; cy=nk[1]-.16; out=[]
    def polar(a,x): # 어깨를 넘는 부분: 옆에서 본 단면에서 가장 바깥
        m=abs(Q[:,0]-sd*x)<.024; yz=Q[m][:,1:]-[cy,.02]; an=np.arctan2(yz[:,0],yz[:,1]); d=abs((an-a+np.pi)%(2*np.pi)-np.pi)<.17; r=np.hypot(*yz[d].T).max() if d.any() else np.nan; return [sd*x,cy+np.sin(a)*r,.02+np.cos(a)*r]
    def cyl(f,y): # 가슴에서 옆구리로
        m=(ar_<.2)&(Q[:,0]*sd<.215)&(abs(Q[:,1]-y)<.10); c=np.array([0,.03]); xz=Q[m][:,[0,2]]-c; an=np.arctan2(xz[:,0]*sd,xz[:,1]); w=np.exp(-((an-f)/.16)**2-((Q[m][:,1]-y)/.035)**2); r=(np.hypot(*xz.T)*w).sum()/w.sum()+.002 if w.sum()>1e-4 else np.nan; return [sd*np.sin(f)*r,y,.03+np.cos(f)*r]
    a=np.linspace(np.pi*.90,-.10,24); up=[polar(q,np.interp(q,[-.1,1.2,2.8],[.116,.104,.082])) for q in a]; f=np.linspace(.86,2.30,22); dn=[cyl(q,np.interp(q,[.86,1.15,1.7,2.3],[1.262,1.185,1.095,1.055])) for q in f]; P=np.array(up+dn)
    for c in range(3): ok=~np.isnan(P[:,c]); P[:,c]=np.interp(np.arange(len(P)),np.where(ok)[0],P[ok,c])
    for _ in range(3): P[1:-1]=(P[:-2]+2*P[1:-1]+P[2:])/4
    L=np.r_[0,np.cumsum(np.linalg.norm(np.diff(P,axis=0),axis=1))]; n=72; t=np.linspace(0,L[-1],n); P=np.stack([np.interp(t,L,P[:,c]) for c in range(3)],1); N=GN[k][cKDTree(Q).query(P,14)[1]].mean(1); ax=np.array([0,0,.02]); 
    for _ in range(6): N[1:-1]=(N[:-2]+N[1:-1]+N[2:])/3
    N/=np.linalg.norm(N,axis=1,keepdims=True); N=N+0; return P,N,t/t[-1]
