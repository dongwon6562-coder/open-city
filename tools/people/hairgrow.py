"""머리카락 다발: 머리 덮개(자료의 그물) 위에 결을 따라 눕는 얇은 다발을 수백 장 심는다. bake.py가 부른다.
좌표는 머리 관절 기준(m). 결의 쪽은 머리 모양마다 flow()가 정한다: 가마에서 퍼짐, 뒤로 빗음, 아래로 떨어짐, 묶은 자리로 모임"""
import numpy as np
from scipy.spatial import cKDTree
ss=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((np.asarray(x,float)-a)/(b-a),0,1))
unit=lambda v:v/np.maximum(np.linalg.norm(v,axis=-1,keepdims=True),1e-9)
# 모양: 결, 장 수, 길이(m), 폭(m), 뜨는 높이(m), 흐트러짐, 마디 수, 남길 조각(all 모두 / big 가장 큰 덮개만)
STYLE=dict(
 short01=dict(flow='up',n=760,ln=(.026,.044),wd=(.009,.015),lift=(.004,.011),mess=.38,seg=3,keep='big'),
 short02=dict(flow='crown',n=720,ln=(.036,.062),wd=(.011,.018),lift=(.002,.007),mess=.30,seg=4,keep='all'),
 short04=dict(rim=260,flow='back',n=560,ln=(.045,.075),wd=(.010,.016),lift=(.0008,.003),mess=.10,seg=4,keep='all'),
 side=dict(flow='part',n=760,ln=(.032,.056),wd=(.010,.016),lift=(.002,.008),mess=.26,seg=4,keep='all'),
 bangs=dict(flow='down',thin=1,n=300,ln=(.07,.12),wd=(.012,.020),lift=(.0008,.003),mess=.07,seg=5,keep='all'),
 blunt=dict(flow='down',thin=1,n=300,ln=(.07,.12),wd=(.012,.020),lift=(.0008,.003),mess=.05,seg=5,keep='all'),
 curlbob=dict(flow='down',thin=1,n=360,ln=(.06,.11),wd=(.012,.020),lift=(.0010,.005),mess=.14,seg=5,keep='all'),
 long01=dict(rim=300,flow='down',thin=1,n=420,ln=(.12,.20),wd=(.013,.022),lift=(.0010,.005),mess=.07,seg=6,keep='all'),
 waves=dict(rim=240,flow='down',thin=1,n=460,ln=(.10,.16),wd=(.013,.022),lift=(.0015,.007),mess=.22,seg=6,keep='all',wave=.006),
 pony=dict(rim=420,flow='tie',thin=1,n=340,ln=(.05,.09),wd=(.010,.016),lift=(.0006,.002),mess=.05,seg=4,keep='all',tie=(0,.085,-.115)),
 bun=dict(rim=420,flow='tie',thin=1,n=300,ln=(.05,.09),wd=(.010,.016),lift=(.0006,.002),mess=.05,seg=4,keep='all',tie=(0,.085,-.110)),
 braid=dict(flow='tie',thin=1,n=260,ln=(.05,.09),wd=(.011,.018),lift=(.0008,.003),mess=.07,seg=4,keep='all',tie=(0,-.055,-.10)))
def smooth(q): return np.sin(q@np.array([31.,17.,23.])+1.3*np.sin(q@np.array([-19.,37.,11.])))
def flow(k,p,c):
    """자리 p에서 머리카락이 눕는 쪽(아직 겉면에 눕히기 전)"""
    dn=np.array([0,-1.,0]); cr=np.array([.012,.168,-.045]); y,z=p[:,1],p[:,2]
    if k in('crown','up','part'):
        d=unit(p-cr+np.array([0,.0,.0])); t=ss(.10,.02,y)[:,None]; d=d*(1-t)+dn*t
        if k=='up': f=(ss(-.01,.05,z)*ss(.085,.13,y))[:,None]; d=d*(1-f)+np.array([.25,.55,.35])*f # 앞머리는 위로 세워 옆으로 넘긴다
        if k=='part': f=(ss(-.02,.04,z)*ss(.07,.12,y))[:,None]; d=d*(1-f)+np.array([-.9,-.1,-.15])*f # 한쪽으로 넘긴 머리
        return unit(d)
    if k=='back': return unit(np.array([0,-.25,-1.])+dn*ss(-.03,-.09,z)[:,None]*1.6)
    if k=='tie': o=np.array(c['tie']); f=ss(o[2]+.02,o[2]-.005,z)[:,None]*(1 if k!='bun' else 0); return unit(unit(o-p)*(1-f)+dn*f)
    o=p*[1,0,1]; f=ss(.10,.15,y)[:,None]; return unit(dn*(1-f*.85)+unit(o*[1,0,.35]+1e-6)*f) # 가르마에서 양옆으로 갈라져 아래로
def grain(im):
    """가닥 그림에서 결의 쪽(그림 좌표의 두 배 각)을 읽는다"""
    from scipy.ndimage import gaussian_filter as G
    L=im[...,:3].mean(2)*im[...,3]; a=im[...,3]; ok=(G(a,4)>.9)*1.; gx=G(L,1.2,order=(0,1))*ok; gy=G(L,1.2,order=(1,0))*ok; xx,yy,xy=G(gx*gx,14),G(gy*gy,14),G(gx*gy,14)
    return np.stack([yy-xx,-2*xy],-1)/np.maximum(xx+yy,1e-9)[...,None] # 기울기에 수직인 쪽
def grow(nm,v,f,N,skin,t=None,al=None):
    """[(가운데 길 k×3, 폭 쪽, 법선, 폭, 결 번호, 밝기)…]"""
    c=STYLE[nm]; r=np.random.default_rng(sum(map(ord,nm))*7+3); tri=np.array([(q[0][0],q[x][0],q[x+1][0]) for q in f for x in range(1,len(q)-1)])
    a=v[tri]; ar=np.linalg.norm(np.cross(a[:,1]-a[:,0],a[:,2]-a[:,0]),axis=1); k=r.choice(len(tri),60000,p=ar/ar.sum()); u=r.random((60000,2)); u=np.where(u.sum(1,keepdims=True)>1,1-u,u); P=a[k,0]+(a[k,1]-a[k,0])*u[:,:1]+(a[k,2]-a[k,0])*u[:,1:]; M=N[tri[k]].mean(1)
    if al is not None: # 그림이 비치는 자리에는 심지 않는다
        tt=np.asarray(t)[np.array([(q[0][1],q[x][1],q[x+1][1]) for q in f for x in range(1,len(q)-1)])]; uv=tt[k,0]+(tt[k,1]-tt[k,0])*u[:,:1]+(tt[k,2]-tt[k,0])*u[:,1:]; im=al; al=im[...,3]; H,W=al.shape; iy,ix=np.clip(((1-uv[:,1]%1)*H).astype(int),0,H-1),np.clip((uv[:,0]%1*W).astype(int),0,W-1); ok=al[np.clip(((1-uv[:,1]%1)*H).astype(int),0,H-1),np.clip((uv[:,0]%1*W).astype(int),0,W-1)]>.6
        if c.get('thin'): # 긴 머리의 결은 그림에서: 그림의 쪽을 그물 위로 옮기고, 앞뒤는 flow()와 같은 쪽으로
            g=grain(im)[iy,ix]; an=np.arctan2(g[:,1],g[:,0])/2 if nm!='long01' else np.full(len(g),np.pi/2); du,dv=np.cos(an),-np.sin(an); e1,e2=a[k,1]-a[k,0],a[k,2]-a[k,0]; q1,q2=tt[k,1]-tt[k,0],tt[k,2]-tt[k,0]; dt=q1[:,0]*q2[:,1]-q1[:,1]*q2[:,0]; dt=np.where(abs(dt)<1e-12,1e-12,dt)[:,None]
            F=unit(((e1*q2[:,1:]-e2*q1[:,1:])*du[:,None]+(e2*q1[:,:1]-e1*q2[:,:1])*dv[:,None])/dt); h=flow(c['flow'],P,c); F*=np.where((F*h).sum(1)<0,-1,1)[:,None]; print('결',nm,round(float(abs((F*h).sum(1)).mean()),2)); F=F[ok]
        P,M=P[ok],M[ok]
    sv,sn=skin; cen=np.array([0,.06,-.005])
    # 덮개가 빈 자리(뒤통수)는 살에서 조금 띄운 자리로 메운다
    h=sv[(sv[:,1]>-.035)&(sv[:,2]<-.035)&(abs(sv[:,0])<.072)]; hn=sn[(sv[:,1]>-.035)&(sv[:,2]<-.035)&(abs(sv[:,0])<.072)]; d,_=cKDTree(P).query(h); q=d>.009
    if nm in('side',) and q.any(): i=r.choice(np.where(q)[0],int(min(9000,q.sum()*60))); j=cKDTree(h).query(h[i],7)[1][np.arange(len(i)),r.integers(1,7,len(i))]; u=r.random((len(i),1)); hh=h[i]*(1-u)+h[j]*u; P=np.r_[P,hh+hn[i]*.006+r.normal(0,.0012,(len(i),3))]; M=np.r_[M,hn[i]]
    # 겉에 드러난 면만: 같은 쪽에서 더 바깥에 있는 것이 이긴다
    if c.get('thin'): F=unit(F)
    M=unit(M); M=np.where((M*(P-cen*[1,0,1]-np.c_[np.zeros(len(P)),np.clip(P[:,1],-9,.06),np.zeros(len(P))]*[0,1,0])).sum(1,keepdims=True)<0,-M,M); T=cKDTree(P); nn=T.query(P,24)[1]; out=((P[nn]-P[:,None])*M[:,None]).sum(2); top=(out>.004).mean(1)<.25
    P,M=P[top],M[top]; T=cKDTree(P); nn=T.query(P,20)[1]
    if c.get('thin'): F=F[top]; F=unit(F[nn].mean(1))
    M=unit(M[nn].mean(1)); order=r.permutation(len(P)); G=[]; taken=[]; rad=c.get('gap',.0) ; n=c['n']
    # 고르게 심기: 후보 여럿 가운데 이미 심은 자리에서 가장 먼 것
    w=np.ones(len(P)); w*=np.where((P[:,1]<-.10),.6,1); cand=r.choice(len(P),n*9,p=w/w.sum()); S=P[cand]; D=np.full(len(S),9.); i=0; pick=[]
    for _ in range(n): pick.append(i); D=np.minimum(D,np.linalg.norm(S-S[i],axis=1)); i=int(np.argmax(D*(.75+.25*r.random(len(D)))))
    st0=[(P[i],M[i],0) for i in cand[pick]]
    if c.get('rim'): # 이마와 관자놀이, 목덜미: 살에서 돋아 머리 위로 빗겨 올라가는 성긴 가닥으로 가장자리를 푼다
        i=r.integers(0,len(sv),90000); j=cKDTree(sv).query(sv[i],7)[1][np.arange(len(i)),r.integers(1,7,len(i))]; u=r.random((len(i),1)); h=sv[i]*(1-u)+sv[j]*u; hn=unit(sn[i]*(1-u)+sn[j]*u); d=T.query(h)[0]; ear=(abs(h[:,0])>.066)&(h[:,1]<.062)&(h[:,2]<.02)&(h[:,2]>-.045)
        q=np.where((d>.0025)&(d<.0085)&~ear&(h[:,1]>-.02)&((h[:,1]>.03)|(h[:,2]<-.03))&(h[:,2]<.12)&((h[:,1]>.045)|(h[:,2]<-.03)))[0]; q=q[r.random(len(q))<1-d[q]/.0105]
        if len(q): st0+=[(h[x]+hn[x]*.0004,hn[x],1) for x in r.choice(q,c['rim'])]
    for p,m,rim in st0:
        p,m=p.copy(),m.copy(); ln=r.uniform(*c['ln']); off=0; short=c['flow'] in('crown','up','part','back')
        if short: ln*=1-.5*ss(.02,.05,p[2])*ss(.095,.07,p[1]) # 구레나룻은 짧게
        sg=c['seg']; st=ln/sg; lf=r.uniform(*c['lift']);
        if rim: ln=r.uniform(.026,.042); st=ln/sg; lf=.0016
        ang=c['mess']*(.8*smooth(p)+.6*r.normal()); way=[]; ph=r.uniform(0,6.3); d=None
        for j in range(sg+1):
            t=j/sg; g=F[T.query(p)[1]]+(0 if j else .4*r.normal(0,1,3)*rim) if c.get('thin') else flow(c['flow'],p[None],c)[0]; g=g-m*(g@m); g=unit(g); b=np.cross(m,g); g=unit(g*np.cos(ang)+b*np.sin(ang)); d=g if d is None else unit(d*.45+g*.55); way.append((p+m*(.0006+lf*t**1.5)+(np.cross(m,d)*c.get('wave',0)*np.sin(ph+t*7)*t),np.cross(d,m),m))
            e=p+d*st; dd,ii=T.query(e,8); s=P[ii].mean(0); mm=unit(M[ii].mean(0))
            if dd[0]<(.018 if c.get('thin') else .009): e=e-mm*((e-s)@mm); m=unit(m*.3+mm*.7)
            else:
                e=e+np.array([0,-.12,0])*st; off+=1 # 덮개 밖으로 나간 끝은 그대로 떨어진다
                if off==1: st=min(st,(.012 if short else .008)/max(1,sg-j))
            p=e
        if c.get('thin') and unit(way[1][0]-way[0][0])@unit(way[-1][0]-way[-2][0])<.25: continue
        if short: # 이마로 눕는 옆머리, 귓바퀴를 파고드는 다발은 버린다
            e=way[-1][0]
            if c['flow']=='up' and off and e[2]>.03 and e[1]>.06: continue
            if abs(e[0])>.064 and e[1]<.05 and -.045<e[2]<.016: continue
        if (c.get('thin') or rim or c['flow']=='back' and p[1]>.05) and off and p[1]>P[:,1].min()+(.10 if c['flow']=='down' else -9): continue # 이마나 관자놀이 밖으로 삐져나간 다발은 버린다
        G.append((np.array([w_[0] for w_ in way]),np.array([w_[1] for w_ in way]),np.array([w_[2] for w_ in way]),r.uniform(*c['wd'])*(.7 if rim else 1),int(r.integers(8 if not(c.get('thin') or rim) else 4))+4*bool(c.get('thin') or rim),.35+.35*r.random() if c.get('thin') else r.random()))
    return G
