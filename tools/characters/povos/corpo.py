"""Arte em T (frente e costas) -> corpo 3D fechado, com textura propria.
uso: corpo.py <raca> <M|F>   le q/, base_*.npz; grava out/<raca>_<sexo>.npz e textura."""
import sys,json,os,numpy as np,cv2
from scipy import ndimage as nd
from scipy.sparse import coo_matrix
from scipy.sparse.linalg import spsolve
import fast_simplification,xatlas
from skimage.measure import marching_cubes
from numba import njit
from povos import POVOS
import perfil
from aparencia import OLHOS
R=627
# ponta do nariz e queixo (y, na arte ampliada); os olhos estao em aparencia.OLHOS
FACE={'humano_M':(143,184),'velyriano_M':(120,157),'elfa_noturna_M':(135,176),'vampiro_M':(137,177),'elfo_claro_M':(143,181),'anao_M':(163,204),'atlante_M':(134,172),'driade_M':(158,196),'golem_M':(122,162),'vampiro_F':(136,172),'elfo_claro_F':(128,164),'anao_F':(167,213),'atlante_F':(126,165),'orc_F':(130,181),'golem_F':(117,152),'driade_F':(153,187)}
REF={}
def reference(n,s):
    """curvas de lado + medidas da frente do mesmo desenho"""
    if (n,s) not in REF:
        A=mask(f'{n}_{s}_f')[0]; m=big(cv2.resize(A.astype('f4'),(R,R),interpolation=cv2.INTER_AREA)>.5); J,run=joints(m,{}); H,cx=J['H'],J['cx']; hw=np.zeros(561)
        for i in range(561):
            y=int(np.clip(J['y1']-i/560*H,0,R-1)); l=m[y]&(abs(np.arange(R)-cx)<min(J['axL'],J['axR'])); 
            if y>J['cr']: l=l&(np.arange(R)>cx)
            q=run(l,cx+(.1*H if y>J['cr'] else 0)); hw[i]=(len(q)/2 if q is not None else 0)/H
        k=f'{n}_{s}'; hy=lambda v:(J['y1']-v/2)/H; e=OLHOS[k] if k in OLHOS else None; c=perfil.corpo(n,s)
        REF[n,s]=dict(h=c[0],F=c[1],B=c[2],Ff=c[3],Bf=c[4],hw=nd.gaussian_filter1d(hw,4),cr=(J['y1']-J['cr'])/H,sh=(J['y1']-J['ya'])/H,face=[hy((e[1]+e[3])/2),*[hy(v) for v in FACE[k]]] if e and k in FACE else None)
    return REF[n,s]
blur=lambda a,s:cv2.GaussianBlur(a.astype('f4'),(0,0),s)
def inside(a,m,s): return blur(a*m,s)/np.maximum(blur(m.astype('f4'),s),1e-4)
import orelha
def spread(a,m):
    i=nd.distance_transform_edt(~m,return_distances=False,return_indices=True); return a[i[0],i[1]]
def big(m):
    m=nd.binary_fill_holes(m) if False else m; l,k=nd.label(m); z=nd.sum(m,l,range(1,k+1)); return l==1+int(np.argmax(z))
def mask(n):
    """recorte fino: rede + diferenca para o fundo liso"""
    a=cv2.imread(f'q/{n}_mask.png',0)/255.; im=cv2.imread(f'q/{n}_2x.png').astype('f4'); lab=cv2.cvtColor(im/255,cv2.COLOR_BGR2LAB)
    far=(a<.05); far&=nd.distance_transform_edt(a<.3)>14; bg=np.stack([inside(lab[...,i],far,60) for i in range(3)],-1); d=np.linalg.norm(lab-bg,axis=-1)
    near=nd.distance_transform_edt(a<.5)<14; m=(a>.5)|((d>11)&near&(nd.distance_transform_edt(a<.5)<9)); m=nd.binary_opening(m,iterations=1)
    # entre os dedos a rede deixa fundo: ali vale a cor
    xs=np.where(big(m).any(0))[0]; w=xs.max()-xs.min(); X=np.arange(m.shape[1])
    if w>.8*np.ptp(np.where(big(m).any(1))[0]):
        for z in(X<xs.min()+.145*w,X>xs.max()-.145*w):
            z=np.repeat(z[None],m.shape[0],0)&m; lum=lab[...,0]; L0=np.median(bg[...,0][z]); sk=np.percentile(lum[z],70)
            if sk-L0<14: continue
            t=(lum>L0+.42*(sk-L0))|(d>.55*np.median(d[z])+6); ok_=nd.binary_opening((lum<L0-9)&z&(m|(d>11)),iterations=1); t|=ok_&(nd.distance_transform_edt(~nd.binary_opening(t&z,iterations=2))<16); xo=(X<xs.min()+.082*w)|(X>xs.max()-.082*w); ym=np.array([np.median(np.where(c)[0]) if c.any() else 0 for c in (m&z).T]); ym=np.median(ym[(z.any(0))&~xo]) if (z.any(0)&~xo).any() else 0; t|=m&~xo[None]&(np.arange(m.shape[0])[:,None]>ym-.006*w); t&=z; t=nd.binary_fill_holes(nd.binary_closing(nd.binary_opening(t,iterations=1),iterations=2))&z
            if t.sum()>.62*z.sum(): m=(m&~z)|(t&(m|(nd.distance_transform_edt(~m)<14)))
    m=big(m); k=n[:-2]
    if k=='velyriano_M': # o vao do chifre e igual dos dois lados
        y=slice(0,165); x=np.where(m[60])[0]; c2=x.min()+x.max(); q=np.clip(c2-np.arange(m.shape[1]),0,m.shape[1]-1); m[y]&=cv2.dilate(m[y][:,q].astype('u1'),np.ones((7,7),'u1'))>0; m=big(m)
    if k in orelha.FRENTE and n[-1] in 'fc': m,im=orelha.limpa(n,m,im); m=big(m); lab=cv2.cvtColor(im/255,cv2.COLOR_BGR2LAB)
    return m,im,lab
def poisson(m):
    H,W=m.shape; idx=-np.ones(m.shape,int); ys,xs=np.where(m); n=len(ys); idx[ys,xs]=np.arange(n); r=[np.arange(n)];c=[np.arange(n)];v=[np.full(n,4.)]
    for dy,dx in((0,1),(0,-1),(1,0),(-1,0)):
        j=idx[np.clip(ys+dy,0,H-1),np.clip(xs+dx,0,W-1)]; k=j>=0; r.append(np.arange(n)[k]);c.append(j[k]);v.append(np.full(k.sum(),-1.))
    f=spsolve(coo_matrix((np.concatenate(v),(np.concatenate(r),np.concatenate(c))),(n,n)).tocsc(),np.full(n,2.)); o=np.zeros(m.shape,'f4'); o[ys,xs]=f; return np.sqrt(np.maximum(o,0))
def joints(m,cfg):
    ys,xs=np.where(m); y1=ys.max(); y0=ys.min()+cfg.get('chifre',0); H=float(y1-y0); J=dict(y0=y0,y1=y1,H=H)
    row=m[int(y0+.5*H)]; J['cx']=cx=float(np.where(row)[0].mean()); lim=xs.min(),xs.max()
    def run(line,c):
        """trecho preenchido que contem c (ou o mais perto)"""
        i=np.where(line)[0]
        if not len(i): return None
        g=np.split(i,np.where(np.diff(i)>1)[0]+1); return min(g,key=lambda t:0 if t[0]<=c<=t[-1] else min(abs(t[0]-c),abs(t[-1]-c)))
    col=[int(cx+s*.33*H) for s in(-1,1)]; J['ya']=ya=float(np.mean([run(m[:,c],y0+.2*H).mean() for c in col]))
    for s,t in((-1,'R'),(1,'L')):
        tip=lim[0] if s<0 else lim[1]; L=abs(tip-cx); prof=[]
        for k in np.arange(int(.06*H),int(L)-2):
            r=run(m[:,int(cx+s*k)],ya); prof.append((k,r[0],r[-1]))
        prof=np.array(prof,float); w=prof[:,2]-prof[:,1]; a=prof[(prof[:,2]<ya+.075*H)][:,0]; J['ax'+t]=arm=float(a.min()); 
        z=(prof[:,0]>arm+.60*(L-arm))&(prof[:,0]<arm+.84*(L-arm)); ww=nd.uniform_filter1d(w,9); wr=float(prof[z][np.argmin(ww[z])][0]); wr=cfg['punho']*H if cfg.get('punho') else wr; J['wr'+t]=wr; sh=arm-.012*H; J['sh'+t]=sh; J['el'+t]=sh+(wr-sh)*.52; J['tip'+t]=L
        J['yy'+t]={p:float(nd.median(prof[abs(prof[:,0]-J[p+t])<4][:,1:])) for p in('sh','el','wr')}; J['yy'+t]['sh']=J['yy'+t]['el']-.004*H
    c=int(cx); y=int(y1-.1*H)
    while y>y0 and not m[y,c-1:c+2].any(): y-=1
    J['cr']=cr=float(cfg.get('virilha',y)); leg=y1-cr
    for s,t in((-1,'R'),(1,'L')):
        q=lambda yy:float(run(m[int(yy)]&((np.arange(R)-cx)*s>0),cx+s*.1*H).mean()-cx)*s
        J['leg'+t]=[q(cr+.10*leg)*.92,q(cr+.46*leg),q(y1-.10*leg)]
    J['neck']=ya-.045*H; J['chin']=y0+(ya-y0)*.60; return J,run
def profile(tag):
    """curva de frente e de costas do corpo bom, por altura"""
    b=np.load(f'base_{tag}.npz',allow_pickle=True); zf,zb,S,lo=b['zf'],b['zb'],float(b['S']),b['lo']; j=dict(zip(b['jn'],b['joints'])); h=zf.shape[0]; T=float(b['top']); out=[]
    for z in np.linspace(0,T,241):
        y=int(np.clip(h-1-(z-lo[1])*S,0,h-1)); ok=np.isfinite(zf[y]); x=(np.arange(zf.shape[1])+.5)/S+lo[0]; lim=j['LeftUpperArm'][0]*(1.0 if z>j['Chest'][2] else 9)
        ok&=(x>.004) if z<j['LeftUpperLeg'][2]-.07*T else (abs(x)<lim); i=np.where(ok)[0]
        if len(i)<4: out.append([np.nan]*5); continue
        k=np.array_split(i,20); c=np.concatenate(k[5:15]); e=np.concatenate([k[1],k[-2]]); out.append([z/T,np.percentile(zf[y][c],25),np.percentile(zb[y][c],70),np.nanmedian((zf[y][e]+zb[y][e])/2),len(i)/S/2])
    o=np.array(out); o=o[np.isfinite(o[:,0])]; o[:,1:]=nd.gaussian_filter1d(o[:,1:],2.5,axis=0); o[:,1:4]*=-1/T; o[:,4]/=T
    crz=(j['LeftUpperLeg'][2]-.07*T)/T; return o,dict(cr=crz,sh=j['LeftUpperArm'][2]/T)
def match_back(A,B):
    """encaixa a silhueta das costas (ja espelhada) na da frente"""
    box=lambda m:(np.where(m)[1].min(),np.where(m)[1].max(),np.where(m)[0].min(),np.where(m)[0].max()); a,b=box(A),box(B); H,W=A.shape; yy,xx=np.mgrid[:H,:W].astype('f4'); mx=((xx-a[0])*(b[1]-b[0])/(a[1]-a[0])+b[0]).astype('f4'); my=((yy-a[2])*(b[3]-b[2])/(a[3]-a[2])+b[2]).astype('f4')
    def field(m): i=np.clip(nd.distance_transform_edt(m)/40,0,1); o=np.clip(nd.distance_transform_edt(~m)/40,0,1); return ((np.clip((i-o)*.5+.5,0,1))*255).astype('u1')
    F=field(A)
    for s in(24,16,11,7,5):
        cur=cv2.remap(B.astype('f4'),mx,my,1)>.5; d=cv2.DISOpticalFlow_create(2); d.setFinestScale(1); fl=cv2.GaussianBlur(d.calc(F,field(cur),None),(0,0),s); px,py=(xx+fl[...,0]).astype('f4'),(yy+fl[...,1]).astype('f4'); mx=cv2.remap(mx,px,py,1,borderMode=1); my=cv2.remap(my,px,py,1,borderMode=1)
    cur=cv2.remap(B.astype('f4'),mx,my,1)>.5; return mx,my,cur,(cur&A).sum()/(cur|A).sum()
def close_neck(A,J):
    """fecha as frestas finas entre cabelo, pescoco e ombro"""
    k=cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(25,25)); c=cv2.morphologyEx(A.astype('u1'),cv2.MORPH_CLOSE,k)>0; y,x=np.mgrid[:A.shape[0],:A.shape[1]]/2; return A|(c&(y>J['chin']-.01*J['H'])&(y<J['ya'])&(abs(x-J['cx'])<.17*J['H']))
def other_hands(A,I,A0,I0,mirror,pulso=None):
    """desenho com a palma para baixo nao mostra os dedos: usa as maos abertas de outro corpo, na cor deste"""
    def info(M): m=big(cv2.resize(M.astype('f4'),(R,R),interpolation=cv2.INTER_AREA)>.5); return joints(m,{})[0]
    J,K=info(A),info(A0); J.update({'wrR':pulso,'wrL':pulso} if pulso else {}); H2,W2=A.shape; yy,xx=np.mgrid[:H2,:W2].astype('f4'); out,img=A.copy(),I.copy(); k=J['H']/K['H']; tone=lambda M,G,Q:np.median(G[int(2*(Q['y1']-.28*Q['H'])):int(2*(Q['y1']-.12*Q['H']))][M[int(2*(Q['y1']-.28*Q['H'])):int(2*(Q['y1']-.12*Q['H']))]],0); I0=spread(I0,core_of(A0)); lab=lambda g:cv2.cvtColor((np.clip(g,0,255)/255).astype('f4'),cv2.COLOR_BGR2LAB); La,Lb=lab(tone(A,I,J)[None,None])[0,0],lab(tone(A0,I0,K)[None,None])[0,0]; G0=lab(I0); G0=(G0-Lb)*[1,.6,.6]+La; I0=cv2.cvtColor(G0.astype('f4'),cv2.COLOR_LAB2BGR)*255; gain=1
    for s,t in((-1,'R'),(1,'L')):
        x0,y0=2*(J['cx']+s*(J['wr'+t]+.012*J['H'])),2*J['yy'+t]['wr']; u0,v0=2*(K['cx']+s*(K['wr'+t]+.004*K['H'])),2*K['yy'+t]['wr']; zone=(xx-x0)*s>0; zone&=abs(yy-y0)<.14*2*J['H']; mx,my=((xx-x0)/k+u0).astype('f4'),((yy-y0)/k+v0).astype('f4'); M=cv2.remap(A0.astype('f4'),mx,my,1)>.5; G=cv2.remap(I0.astype('f4'),mx,my,cv2.INTER_CUBIC)*gain
        out=np.where(zone,M,out); w=np.clip(((xx-x0)*s)/10,0,1)[...,None]*zone[...,None]; img=img*(1-w)+np.clip(G,0,255)*w
    return big(nd.binary_closing(out,iterations=3)|out),img.astype('f4')
def volume(n,sex,cfg):
    f=f'{n}_{sex}_f'; c=f'{n}_{sex}_c'; A2,IF,LF=mask(f); B2,IC,LC=mask(c); B2=B2[:,::-1]; IC=IC[:,::-1].copy()
    if cfg.get('mao_de'):
        o=cfg['mao_de']; af,jf,_=mask(f'{o}_f'); ac_,jc,_=mask(f'{o}_c'); A2,IF=other_hands(A2,IF,af,jf,False,cfg.get('pulso')); B2,IC=other_hands(B2,IC,ac_[:,::-1],jc[:,::-1].copy(),True,cfg.get('pulso'))
    mx,my,cur2,iou=match_back(A2,B2)
    A=cv2.resize(A2.astype('f4'),(R,R),interpolation=cv2.INTER_AREA); m=big(A>.5); J,run=joints(m,cfg); H,cx=J['H'],J['cx']; A2o=A2; A2=close_neck(A2,J); A=cv2.resize(A2.astype('f4'),(R,R),interpolation=cv2.INTER_AREA); m=big(A>.5); yy,xx=np.mgrid[:R,:R].astype('f4'); print(n,sex,'encaixe %.3f'%iou,{k:(np.round(v,1).tolist() if not isinstance(v,dict) else {a:round(b) for a,b in v.items()}) for k,v in J.items()},flush=True)
    small=lambda a:cv2.resize(a,(R,R),interpolation=cv2.INTER_AREA)
    dep=small(np.load(f'q/{f}_dL.npy')*.65+np.load(f'q/{f}_dS.npy')*.35); dbk=(np.load(f'q/{c}_dL.npy')*.6+np.load(f'q/{c}_dS.npy')*.4)[:,::-1]; dbk=small(cv2.remap(dbk.astype('f4'),mx,my,1)); okb=small(cur2.astype('f4'))>.9
    infl=poisson(m); own=f'{n}_{sex}' in perfil.PROPRIO; key_=f'{n}_{sex}'
    if key_ in perfil.OLHO_LADO: o_=OLHOS[key_]; ml=cv2.imread(f'q/{key_}_d_mask.png',0)>128; perfil.ALT[key_]=(np.where(ml.any(1))[0].max()-perfil.OLHO_LADO[key_])/((J['y1']-(o_[1]+o_[3])/4)/H)
    Q=reference(n,sex) if own else reference(*(('elfa_noturna','M') if sex=='M' else ('elfo_claro','F')))
    crh=(J['y1']-J['cr'])/H; shh=(J['y1']-J['ya'])/H; hn=(J['y1']-yy[:,0])/H; dh_=np.zeros(R)
    if own and key_ in FACE: # o nariz da vista de lado e o da frente ficam na mesma altura
        h1=(J['y1']-FACE[key_][0]/2)/H; z_=abs(Q['h']-h1)<.022; h2=Q['h'][z_][np.argmax(Q['Ff'][z_])]; shh_=(J['y1']-J['ya'])/H; dh_=(h2-h1)*np.clip((hn-shh_)/(.05),0,1); print('nariz',key_,round(h2-h1,4))
    hn=hn+dh_; t=hn if own else np.interp(hn,[0,.06,crh,shh,1],[0,.06,Q['cr'],Q['sh'],1]); at=lambda c:np.interp(t,Q['h'],c); P=[at(Q['F']),at(Q['B']),(at(Q['F'])+at(Q['B']))/2,at(Q['hw'])]
    if cfg.get('pe') is not None: w=np.clip(1-hn/.07,0,1); P[0]=P[0]*(1-w)+np.minimum(P[0],cfg['pe'])*w
    bicho=cfg.get('focinho',0)>0
    # metade da largura por linha: tronco e cada perna
    half=np.zeros((R,R),'f4'); cen=np.zeros((R,R),'f4'); axm=min(J['axL'],J['axR'])
    bw=np.zeros(R)
    for y in range(int(J['y0']),J['y1']+1):
        if y<J['cr']:
            l=m[y]&(abs(xx[0]-cx)<axm); r=run(l,cx)
            if r is None: continue
            bw[y]=(r[-1]-r[0])/2+1; half[y]=bw[y]; cen[y]=(r[-1]+r[0])/2
            if r[-1]>=cx+axm-2 and r[0]<=cx-axm+2: half[y]=axm*1.30; cen[y]=cx; bw[y]=axm
        else:
            for s in(-1,1):
                r=run(m[y]&((xx[0]-cx)*s>0),cx+s*.1*H); k=(xx[0]-cx)*s>0
                if r is not None: half[y][k]=(r[-1]-r[0])/2+1; cen[y][k]=(r[-1]+r[0])/2; bw[y]=half[y][k][0]
    for o in(half,cen):
        z=o>0; o[:]=np.where(z,nd.gaussian_filter1d(np.where(z,o,0),3.5,axis=0)/np.maximum(nd.gaussian_filter1d(z.astype('f4'),3.5,axis=0),1e-3),0)
    bc=np.zeros((3,R)); lx=np.clip(int(cx+.12*H),0,R-1); bc[0]=np.minimum(half[:,int(cx)],axm); bc[1]=half[:,lx]; bc[2]=abs(cen[:,lx]-cx)
    for i in range(3): bc[i]=nd.gaussian_filter1d(bc[i],2)
    ac=np.zeros(R)+J['ya']; ah=np.zeros(R)+.04*H
    for x_ in range(R):
        if abs(x_-cx)>.045*H:
            q=run(m[:,x_],J['ya'])
            if q is not None:
                lim=.04*H if abs(x_-cx)<axm else 999; ah[x_]=min(len(q)/2,lim); ac[x_]=q[0]+ah[x_]
    ac=nd.gaussian_filter1d(ac,4); ah=nd.gaussian_filter1d(ah,4)
    ax0=abs(xx-cx); u=np.clip(abs(xx-cen)/np.maximum(half,1),0,1); k=np.ones(R) if own else np.clip(nd.gaussian_filter1d(bw,9)/H/np.maximum(P[3],1e-3),.55,2.2)**cfg.get('fundo',.70); k=np.where(hn<.07,1,k)
    exp=np.where(yy<J['cr'],2.5,2.05); S=(1-u**exp)**(1/2.05); S=np.maximum(S,0); tt=np.clip((yy-J['cr'])/(.06*H),0,1); S=np.where(yy>=J['cr'],np.maximum(S,np.sqrt(np.maximum(1-(ax0/(.15*H))**2,0))*(1-tt)**2),S); col=lambda a:np.repeat(np.asarray(a,'f4')[:,None],R,1)
    legz=np.clip((yy-J['cr'])/12+.5,0,1); midb=col(P[2]); thick=cfg.get('grosso',1.0); zf=midb+(col(P[0]*1)-midb)*col(k)*S*thick*(1+.0*S); zb=midb+(col(P[1])-midb)*col(k)*S*thick
    # costura da virilha: as duas formas se encontram macias
    for _ in range(3):
        b=np.clip(1-abs(yy-J['cr'])/(.035*H),0,1); zf=zf*(1-b)+inside(zf,m,.012*H)*b; zb=zb*(1-b)+inside(zb,m,.012*H)*b
    hi=infl/H; ax=abs(xx-cx); side=np.where(xx>cx,1,0); arm=np.where(side,J['axL'],J['axR']); wr=np.where(side,J['wrL'],J['wrR'])
    hand=np.clip((ax-wr)/(.03*H)+.5,0,1); cap=cfg.get('palma',.0100); ha=hi*(1-hand)+hand*cap*np.tanh(hi/cap); mida=-.010
    wa=np.clip((ax-arm)/(.11*H)+.55,0,1); wa=wa*wa*(3-2*wa)*(yy<J['cr']-.1*H); zf=zf*(1-wa)+(mida+ha*.97)*wa; zb=zb*(1-wa)+(mida-ha*.97)*wa
    # cabeca
    hh=J['ya']-J['y0']; wh=np.clip((J['ya']-.30*hh-yy)/(.16*hh)+.5,0,1)*(ax<.24*H); wh=blur(wh,2)
    hc=(abs(xx-cx)<.095*H)&(yy<J['chin'])&(yy>J['y0'])&m; hw=.062*cfg.get('cabeca',1); core=hc; lo,hi2=np.percentile(dep[core],4),np.percentile(dep[core],99); dn=np.clip((dep-lo)/(hi2-lo),-.1,1.05); midh=.006+cfg.get('cabeca_z',0)
    hr=np.zeros(R); hc2=np.zeros(R)+cx
    for y in range(int(J['y0']),int(J['ya'])):
        q=run(m[y]&(abs(xx[0]-cx)<cfg.get('cabeca_larga',.105)*H),cx)
        if q is not None: hr[y]=(q[-1]-q[0])/2+1; hc2[y]=(q[-1]+q[0])/2
    ok=hr>0; hr=np.where(ok,nd.gaussian_filter1d(hr,3)/np.maximum(nd.gaussian_filter1d(ok*1.,3),1e-3),0); uh=np.clip(abs(xx-col(nd.gaussian_filter1d(hc2,5)))/np.maximum(col(hr),2),0,1); top=np.clip((yy-J['y0'])/(.07*H),0,1); dome=np.sqrt(1-(1-top)**2); ball=(1-uh**2.1)**.5*(.06+.94*dome)*np.clip(hi/.012,0,1)**.5
    fz=cfg.get('focinho',0); hfront=hw*1.02*ball+fz*np.clip((dn-cfg.get('foc0',.45))/(1-cfg.get('foc0',.45)),0,1)**1.1*np.clip(hi/.03,0,1); dd=inside(dep,m,1.0)-inside(dep,m,.045*H); hfront+=np.clip(dd/(hi2-lo),-.3,.3)*cfg.get('rosto',.062)*np.clip(hi/.02,0,1); hback=hw*1.22*ball
    if not bicho: # rosto humano: perfil de lado no centro e profundidade da cabeca nas laterais
        key=f'{n}_{sex}'; yE=(OLHOS[key][1]+OLHOS[key][3])/4; yN,yC=[v/2 for v in FACE[key]]; hE,hN,hC=Q['face']; ry=yy[:,0]; lm=[J['y0'],yE,yN,yC,yC+.045*H,J['ya']]; tm=[1,hE,hN,hC,hC-.045*(1 if own else (yC-yE)/H/(hE-hC)),Q['sh']]; th=hn if own else np.interp(ry,lm,tm); scl=1 if own else float(np.clip((yC-yE)/H/(hE-hC),.8,1.5)); Fh=np.interp(th,Q['h'],Q['Ff']); Bh=np.interp(th,Q['h'],Q['Bf']); Fh=midh+(Fh-.006)*scl; Bh=midh+(Bh-.006)*scl*cfg.get('nuca',1.0)
        q=np.load(f'q/{key}_cab.npz'); gx,gy=(xx*2+.5-float(q['x'])).astype('f4'),(yy*2+.5-float(q['y'])).astype('f4'); dh=cv2.remap(q['d'],gx,gy,1,borderMode=1); dh=inside(dh,m,.7); c0=np.median(dh[:,int(round(cx))-2:int(round(cx))+3],1); span=(ry>yE-.03*H)&(ry<yC+.030*H); c1=c0[span]-c0[span].mean(); f1=Fh[span]-Fh[span].mean(); sc=float((c1*f1).sum()/max((c1*c1).sum(),1e-9)); face=(ax<.05*H)&(yy>yE-.02*H)&(yy<yC-.01*H); drop=float(np.percentile((col(c0)-dh)[face&m],88)); sc=float(np.clip(sc,.030*scl/max(drop,1e-4),.062*scl/max(drop,1e-4)))
        if cfg.get('barba') and not own: Fh=np.where(ry>yN,np.maximum(Fh,np.interp(ry,[yN,yC,J['ya']],[Fh[int(yN)],midh+.085,midh+.075])),Fh)
        Fh=nd.gaussian_filter1d(Fh,1.1); c0=nd.gaussian_filter1d(c0,1.1); dh=blur(dh,1.0); rel=col(Fh)-sc*(col(c0)-dh); rel=np.maximum(rel,midh-.030+hi*.5); cl=np.sqrt(np.maximum(1-(1-np.clip(hi/.016,0,1))**2,0)); mb=midh-.012; hfront=(mb+(rel-mb)*cl)-midh; bl=(1-uh**2.3)**.5; hback=-(mb+(col(Bh)-mb)*bl-midh); rt=np.clip((yy-J['y0']+.5)/(.030*H),0,1); rt=.12+.88*np.sqrt(1-(1-rt)**2); ct=(hfront-hback)/2; ht=(hfront+hback)/2; hfront,hback=ct+ht*rt,-ct+ht*rt; print('rosto',key,'escala %.2f queda %.3f'%(scl,drop*sc))
    if bicho and own: # cabeca de animal com a vista de lado: testa, focinho, orelhas e juba seguem o desenho
        Fh=nd.gaussian_filter1d(np.interp(hn,Q['h'],Q['Ff']),1.1)-.006; Bh=nd.gaussian_filter1d(np.interp(hn,Q['h'],Q['Bf']),1.5)-.006; ic=int(round(cx)); mid_=m[:,ic]; yE=(OLHOS[f'{n}_{sex}'][1]+OLHOS[f'{n}_{sex}'][3])/4; ry=yy[:,0]; cf=np.median(hfront[:,ic-2:ic+3],1); sg=np.interp(ry,[yE-.03*H,yE+.005*H,yE+.055*H,yE+.085*H],[.060,.030,.030,.075])*H
        df=nd.gaussian_filter1d(np.where(mid_,Fh-cf,0),1.2); hfront=hfront+col(df)*np.exp(-(ax/col(sg))**2); e_=np.clip((float(ry[mid_].min())+.012*H-yy)/(.02*H)+.5,0,1); cl=np.sqrt(np.maximum(1-(1-np.clip(hi/.014,0,1))**2,0)); cz=(Fh+Bh)/2; hz_=np.minimum((Fh-Bh)/2,.018) if cfg.get('chifre') else (Fh-Bh)/2; hfront=hfront*(1-e_)+(col(cz)+col(hz_)*cl)*e_; bl=(1-uh**2.3)**.5; hback=-col(Bh)*bl*(1-e_)-(col(cz)-col(hz_)*cl)*e_
    far=np.clip((ax-.105*H)/(.02*H)+.5,0,1)*(1 if bicho else .0)+(0 if bicho else 1)*np.clip((ax-np.maximum(col(hr),.05*H))/(.012*H)+.3,0,1); ear=np.zeros_like(far); thin=hi*.9
    if cfg.get('orelha'): e0=col(hr); reach=max(float(((ax-e0)*(wh>.5)*m).max()),1.); ear=-cfg['orelha']*np.clip((ax-e0)/reach,0,1)**.9; thin=.011*np.tanh(hi/.011)
    hfront=hfront*(1-far)+(thin+ear)*far; hback=hback*(1-far)+(thin-ear)*far; zf=zf*(1-wh)+(midh+hfront)*wh; zb=zb*(1-wh)+(midh-hback)*wh
    # alisa as emendas da base e fecha redondo na silhueta
    md=(zf+zb)/2; E=np.sqrt(np.maximum(1-(1-np.clip(hi/.030,0,1))**2,0)); tb=np.clip(1-hand-wh*.6,0,1)*cfg.get('liso',1); iv=lambda a:cv2.GaussianBlur((a*m).astype('f4'),(0,0),.005*H,sigmaY=.014*H)/np.maximum(cv2.GaussianBlur(m.astype('f4'),(0,0),.005*H,sigmaY=.014*H),1e-4); f2=iv(zf); b2=iv(zb); ms=iv(md); zf=zf*(1-tb)+(ms+(f2-ms)*E)*tb; zb=zb*(1-tb)+(ms+(b2-ms)*E)*tb
    low=hi*.62*(1-hand); mc=(zf+zb)/2; zf=np.maximum(zf,mc+low); zb=np.minimum(zb,mc-low)
    # relevo fino da arte
    def fine(d,ok,s,a):
        g=inside(d,ok,1.2)-inside(d,ok,s*H); q=np.percentile(abs(g[ok&(ax<arm)&(wh<.1)&(yy<J['cr']+.2*H)]),80); e=np.clip(hi/.022,0,1); return np.clip(g/max(q,1e-5)*a,-3.2*a,3.2*a)*e
    am=cfg.get('relevo',.0085 if sex=='F' else .0065); zf+=fine(dep,m,.05 if sex=='F' else .035,am)*(1-wh*(.75 if bicho else 1))*(1-hand*.7); zb-=fine(dbk,m&okb,.035,am*.8)*(1-wh*.5)*(1-hand*.8)*okb
    # pes: a frente avanca junto ao chao
    if cfg.get('cabelo')=='longo': # cabelo solto nas costas: camada propria sobre o corpo
        tmp=dict(J=J,cfg=cfg,IF=IF,IC=IC,A2o=A2o,B2=B2,sex=sex); hm=small(cv2.remap(hair(tmp,'c')[...,2].astype('f4'),mx,my,1))/255*m; hm=blur(hm,2); dz_=at(Q['Bf'])-at(Q['B']) if own else -.024*np.ones(R); zb+=col(np.minimum(nd.gaussian_filter1d(dz_,4),-.012))*hm*np.exp(-(ax/(.090*H))**6)*(1-wh)*np.clip(S*1.6,0,1)
    zf,zb=spread(zf,m),spread(zb,m); q=np.clip(1.2-nd.distance_transform_edt(m)/7,0,1)*(1-hand); q=blur(q,1.5); g=lambda a:cv2.GaussianBlur(a.astype('f4'),(0,0),1.0,sigmaY=5); g2=lambda a:cv2.GaussianBlur(a.astype('f4'),(0,0),5,sigmaY=1.0); w2=np.clip(wa*1.5-.3,0,1); h=lambda a:blur(a*(1-q)+(g(a)*(1-w2)+g2(a)*w2)*q,.9); zf,zb=h(zf),h(zb); return dict(dh=dh_,cap=cap,far=far*(wh>.5)*(f'{n}_{sex}' not in perfil.PROPRIO),own=own,sex=sex,cfg=cfg,B2=B2,bc=bc,ac=ac,ah=ah,hr=nd.gaussian_filter1d(hr,4),hc=nd.gaussian_filter1d(hc2,5),A2=A2,A2o=A2o,IF=IF,IC=IC,mx=mx,my=my,cur2=cur2,m=m,A=A,zf=zf*H,zb=zb*H,J=J,hi=infl,wh=wh,cen=cen,half=half,wa=wa,yy=yy,xx=xx,run=run,hand=hand)
def solid(V,K,x_lo,x_hi,finger):
    """volume fechado entre duas colunas da arte, na resolucao K"""
    A2=V['A2']; n=int(R*K); up=lambda a:cv2.resize(a.astype('f4'),(n,n),interpolation=cv2.INTER_CUBIC)
    sd=nd.distance_transform_edt(A2)-nd.distance_transform_edt(~A2); sd=blur(np.clip(sd,-12,12),.7 if finger else 3.0); A=cv2.resize(sd.astype('f4'),(n,n),interpolation=cv2.INTER_AREA if K<2 else cv2.INTER_CUBIC)*K/2
    gx=np.arange(n)/K; A=np.minimum(A,np.minimum(gx-x_lo,x_hi-gx)[None]*K).astype('f4'); zf,zb=up(V['zf'])*K,up(V['zb'])*K
    ys,xs=np.where(A>0); y0,y1,x0,x1=max(0,ys.min()-3),min(n,ys.max()+4),max(0,xs.min()-3),min(n,xs.max()+4); ok=A>0; lo=int(np.floor(zb[ok].min()))-3; hi=int(np.ceil(zf[ok].max()))+4
    a=A[y0:y1,x0:x1]; f,b=zf[y0:y1,x0:x1],zb[y0:y1,x0:x1]; mid=(f+b)/2; th=np.maximum(f-b,.9)/2
    if finger: # dedo redondo: a espessura acompanha a largura do proprio dedo
        d=np.maximum(a,0); w=cv2.dilate(d,cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(int(9*K)|1,)*2)); w=blur(w,1.5*K); rr=np.minimum(w,V['cap']*V['J']['H']*K); th=rr*np.sqrt(np.clip(1-(1-np.clip(d/np.maximum(rr,.5),0,1))**2,0,1))*1.05+.3; wm=(a>0).astype('f4')+1e-4; G_=lambda u:cv2.GaussianBlur(u.astype('f4'),(0,0),4.5*K); mid=G_(mid*wm)/G_(wm)
    z=np.arange(lo,hi,dtype='f4'); phi=np.empty((*a.shape,len(z)),'f4'); edge=a*1.6
    for i,q in enumerate(z): np.clip(np.minimum(th-abs(q-mid),edge),-3,3,out=phi[...,i])
    for ax_ in range(3): nd.gaussian_filter1d(phi,.65,axis=ax_,output=phi)
    v,t,_,_=marching_cubes(phi,0.0); v=(v+[y0,x0,lo])/K; return np.c_[v[:,1],v[:,0],v[:,2]],t
def shrink(p,t,g,faces):
    """simplifica gastando mais triangulos onde g amplia a peca"""
    from scipy.spatial import cKDTree
    w_,t_=g.astype('f4'),t.astype('i4')
    for g_ in(5,7,8):
        if len(t_)>faces*1.05: w_,t_=fast_simplification.simplify(w_,t_,target_count=int(faces),agg=g_)
    d,i=cKDTree(g).query(w_,k=3); wgt=1/np.maximum(d,1e-5); wgt/=wgt.sum(1,keepdims=True); return keep((w_-((g[i]-p[i])*wgt[...,None]).sum(1)).astype('f4'),t_)
def mesh(V,faces):
    J=V['J']; cx=J['cx']; xr,xl=cx-J['wrR'],cx+J['wrL']; p,t=solid(V,1.6,xr-7,xl+7,False)
    face=np.clip((J['ya']-p[:,1])/20,0,1)*np.clip(p[:,2]/6,0,1)*np.clip(1.6-abs(p[:,0]-cx)/(.036*J['H']),0,1); q=smooth(p,t,3); qq=smooth(q,t,40); p=q*face[:,None]+qq*(1-face[:,None])
    hd=np.clip((J['chin']+10-p[:,1])/16,0,1)[:,None]; c=np.array([cx,J['chin']+10,0]); P=[];T=[];off=0
    parts=[shrink(p,t,p+(p-c)*hd*1.5,faces-7600)]
    for a,b in((0,xr+1),(xl-1,R)): h,u=solid(V,3.4,a,b,True); h=smooth(h,u,8); parts.append(shrink(h,u,h,3800))
    sgn=lambda p,t:np.sign(np.einsum('ij,ij->i',p[t[:,0]],np.cross(p[t[:,1]],p[t[:,2]])).sum()); g0=sgn(*parts[0]); parts=[(p,t if sgn(p,t)==g0 else t[:,::-1]) for p,t in parts]; E=[np.full((sum(len(p) for p,_ in parts),3),-1.)]; key=f"{V['nome']}_{V['sex']}"
    if key in orelha.LADO:
        for l_ in 'de': a,b,c=orelha.peca(V,key,l_,perfil.lado(V['nome'],V['sex'],l_)[3]); parts.append((a,b if g0>0 else b[:,::-1])); E.append(np.c_[c,np.full(len(c),1. if l_=='d' else 2.)])
    V['orelha']=np.concatenate(E)
    for p,t in parts: P.append(p); T.append(t+off); off+=len(p)
    return np.concatenate(P),np.concatenate(T)
def keep(p,t):
    from scipy.sparse.csgraph import connected_components as cc
    n=len(p); g=coo_matrix((np.ones(len(t)*2),(np.r_[t[:,0],t[:,1]],np.r_[t[:,1],t[:,2]])),(n,n)); k,l=cc(g,False); b=np.bincount(l).argmax(); ok=l==b; i=np.cumsum(ok)-1; t=i[t[ok[t].all(1)]]; return p[ok],t
def smooth(p,t,it):
    n=len(p); e=np.r_[t[:,[0,1]],t[:,[1,2]],t[:,[2,0]]]; g=coo_matrix((np.ones(len(e)),(e[:,0],e[:,1])),(n,n)).tocsr(); g=g+g.T; d=np.asarray(g.sum(1)).ravel()
    for i in range(it):
        for l in(.5,-.52): p=p+l*((g@p)/d[:,None]-p)
    return p
def normals(p,t):
    n=np.zeros_like(p); f=np.cross(p[t[:,1]]-p[t[:,0]],p[t[:,2]]-p[t[:,0]]); [np.add.at(n,t[:,i],f) for i in range(3)]; return n/np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-9)
@njit(cache=True)
def raster(uv,t,pos,nor,N):
    o=np.zeros((N,N,6),np.float32); ok=np.zeros((N,N),np.uint8)
    for k in range(len(t)):
        a,b,c=uv[t[k,0]],uv[t[k,1]],uv[t[k,2]]; d=(b[0]-a[0])*(c[1]-a[1])-(c[0]-a[0])*(b[1]-a[1])
        if abs(d)<1e-9: continue
        for y in range(max(0,int(min(a[1],b[1],c[1])-1)),min(N,int(max(a[1],b[1],c[1])+2))):
            for x in range(max(0,int(min(a[0],b[0],c[0])-1)),min(N,int(max(a[0],b[0],c[0])+2))):
                px,py=x+.5,y+.5; v=((px-a[0])*(c[1]-a[1])-(c[0]-a[0])*(py-a[1]))/d; w=((b[0]-a[0])*(py-a[1])-(px-a[0])*(b[1]-a[1]))/d; q=1-v-w; e=-.02
                if v<e or w<e or q<e: continue
                for i in range(3): o[y,x,i]=q*pos[t[k,0],i]+v*pos[t[k,1],i]+w*pos[t[k,2],i]; o[y,x,3+i]=q*nor[t[k,0],i]+v*nor[t[k,1],i]+w*nor[t[k,2],i]
                ok[y,x]=1
    return o,ok
def core_of(m):
    """miolo da pintura: tira a borda clara, mas poupa dedos e orelhas"""
    d=nd.distance_transform_edt(m); fat=cv2.dilate(d.astype('f4'),np.ones((41,41),'u1')); return d>np.clip(fat*.22,2.5,9)
def hair(V,side):
    """mapa das partes: vermelho = cabelo, verde = pele ou pelagem (o resto e roupa)"""
    J,cfg=V['J'],V['cfg']; I=V['IF'] if side=='f' else V['IC']; A=V['A2o'] if side=='f' else V['B2']; H2,W2=A.shape; yy,xx=np.mgrid[:H2,:W2]/2.; cx,H=J['cx'],J['H']; u8=np.clip(I,0,255).astype('u1'); hsv=cv2.cvtColor(u8,cv2.COLOR_BGR2HSV).astype('f4'); lab=cv2.cvtColor(u8.astype('f4')/255,cv2.COLOR_BGR2LAB)
    trunk=(abs(xx-cx)<.17*H); pel=trunk&(yy>J['cr']-.17*H)&(yy<J['cr']+.10*H); top=trunk&(yy>J['ya']-.03*H)&(yy<J['ya']+.16*H)
    dark=(lab[...,0]<36)&(np.hypot(lab[...,1],lab[...,2])<11); cloth=dark&(pel|(top if V['sex']=='F' and not(side=='c' and cfg.get('cabelo')) else pel)); cloth=nd.binary_dilation(nd.binary_opening(cloth,iterations=1),iterations=1)
    h=np.zeros(A.shape,bool)
    if cfg.get('cabelo'):
        hz=A&(abs(xx-cx)<cfg.get('cab_larg',.16)*H)&(yy<(J['ya']+.20*H if cfg['cabelo']=='longo' else J['ya']-.012*H)); y0=J['y0']; ey=y0+(J['ya']-y0)*.52; face=(((xx-cx)/(.034*H))**2+((yy-ey-.012*H)/(.046*H))**2<1); ax=abs(xx-cx)
        seed=A&(ax<.05*H)&(yy<y0+.022*H) if side=='f' else A&(ax<.045*H)&(yy>y0+.02*H)&(yy<y0+.10*H)
        if cfg.get('barba') and side=='f': seed|=A&(ax<.03*H)&(yy>J['chin'])&(yy<J['ya']+.02*H)
        flesh=A&(ax>.20*H)&(ax<.42*H)&(yy<J['ya']+.1*H); flesh|=A&(yy>J['cr']+.14*H)&(yy<J['cr']+.36*H)
        if side=='f' and not cfg.get('barba'): flesh|=face
        def pal(m,k): q=lab[m][::3].astype('f4'); cv2.setRNGSeed(2); return cv2.kmeans(q,k,None,(3,30,.5),2,cv2.KMEANS_PP_CENTERS)[2]
        w=np.array([.75,1.3,1.3]); dist=lambda P:np.min([np.linalg.norm((lab-c)*w,axis=-1) for c in P],0); ph,ps=pal(seed,5),pal(flesh,7); bias=7.*((ax>.040*H)&(ax<.085*H)&(yy>ey-.01*H)&(yy<J['ya']-.012*H)) if side=='f' and cfg['cabelo']=='longo' else 0; bias=bias+(9.*((yy<y0+.042*H)|((ax<.045*H)&(yy>ey+.022*H)&(yy<J['chin']+.03*H))) if cfg.get('barba') else 0); vc=cfg.get('cab_vies',0); bias=bias+(vc*((ax>.036*H)|(yy<y0+.045*H)) if side=='f' else vc*(yy<J['ya'])); hz=hz&((yy<J['ya'])|(ax<.10*H)|(side=='f')); hz&=~((side=='f')&(vc>0)&(((yy>J['ya']-.02*H)&(ax<.075*H))|(yy>J['ya']+.01*H))); h=hz&(blur(dist(ps)-dist(ph)+bias,2.2)>0)&~(cloth&(yy>J['ya']))
        if side=='f': h&=~(face&(yy<ey-.002*H)&(yy>y0+.042*H) if cfg.get('barba') else face)
        h=nd.binary_opening(h,iterations=2); l,k=nd.label(h); z=nd.sum(h,l,range(1,k+1)) if k else []; big_=np.asarray(z); h=np.isin(l,1+np.where(big_>max(500,.06*big_.max()))[0]) if k else h; h=nd.binary_closing(h,iterations=3)&A
    skin=A&~cloth&~h; o=np.zeros((H2,W2,3),'f4'); o[...,2]=blur(h,1.0)*255; o[...,1]=blur(skin|~A,1.0)*(1-blur(h,1.0))*255; return o
EARS=orelha.LADO
# olho do desenho de lado: o olho que vale e o da frente
ESC=2
OLHO_D={'anao_F':(693,133),'anao_M':(704,131),'felino_M':(681,85),'felino_F':(674,94),'kitsune_F':(670,134),'dragonide_M':(704,125),'dragonide_F':(712,155),'corvo_F':(674,152)}
def no_ear(I,nm,t):
    o=OLHO_D.get(nm)
    if o:
        ex=o[0] if t=='d' else orelha.espelho(nm)*ESC-o[0]; m=np.zeros(I.shape[:2],'u1'); cv2.ellipse(m,(int(ex),o[1]),(17,12),0,0,360,255,-1); I=cv2.inpaint(np.clip(I,0,255).astype('u1'),m,7,cv2.INPAINT_TELEA).astype('f4')
    q=EARS.get(nm)
    if q is None: return I
    q=np.array([(x if t=='d' else orelha.espelho(nm)-x,y) for x,y in q],float)*2; m=np.zeros(I.shape[:2],'u1'); cv2.fillPoly(m,[q.round().astype('i4')],255); m=cv2.dilate(m,np.ones((9,9),'u1')); return cv2.inpaint(np.clip(I,0,255).astype('u1'),m,7,cv2.INPAINT_TELEA).astype('f4')
def even(I,sk,H2,ref,k,head=None):
    """tira a luz pintada na pele: a claridade larga vai para o mesmo tom no corpo todo"""
    L=cv2.cvtColor((np.clip(I,0,255)/255).astype('f4'),cv2.COLOR_BGR2LAB); m=nd.binary_erosion(sk,iterations=2).astype('f4'); s_=.028*H2; w=np.maximum(cv2.GaussianBlur(m,(0,0),s_),1e-3); med=np.median(L[m>0],0) if ref is None else ref; o=L.copy(); g=blur(sk,2.)*(k if head is None else k*(1-.7*head))
    for c,a in((0,1.),(1,.8),(2,.8)): lo=cv2.GaussianBlur(L[...,c]*m,(0,0),s_)/w; o[...,c]+=g*a*np.clip(med[c]-lo,-22,22)*np.clip(w*6,0,1)
    return cv2.cvtColor(o.astype('f4'),cv2.COLOR_LAB2BGR)*255,med
# onde o braco cobre o corpo na vista do lado direito
ARM={'humano_M':[(520,230),(600,208),(652,228),(668,262),(652,305),(632,350),(596,385),(575,440),(545,545),(380,560),(380,400)],'lupareo_M':[(500,262),(560,240),(625,250),(650,275),(645,312),(604,356),(584,390),(566,440),(548,545),(390,560),(390,380)]}
ARM['lupareo_F']=[(x+2,y-4) for x,y in ARM['lupareo_M']]
def bake(V,p,t,N=2048):
    J=V['J']; nr=normals(p,t); nr*=np.sign(np.einsum('ij,ij->i',p[t[:,0]],np.cross(p[t[:,1]],p[t[:,2]])).sum()); boost=1+.85*np.clip((J['chin']+6-p[:,1])/22,0,1)*(abs(p[:,0]-J['cx'])<.12*J['H']); c=np.array([J['cx'],J['chin'],0]); q=np.where(boost[:,None]>1,c+(p-c)*boost[:,None],p)
    at=xatlas.Atlas(); at.add_mesh(q.astype('f4'),t.astype('u4'),nr.astype('f4')); co=xatlas.ChartOptions(); co.max_iterations=2; co.normal_deviation_weight=1.2; co.max_cost=3.0; po=xatlas.PackOptions(); po.resolution=N; po.padding=5; po.bilinear=True; at.generate(co,po); vm,ti,uv=at[0]; W,Hh=at.width,at.height; uv=uv*[W,Hh]; uv=uv*(N/max(W,Hh)); P,No=p[vm],nr[vm]
    G,ok=raster(uv.astype('f8'),ti.astype('i8'),P.astype('f8'),No.astype('f8'),N); ok=ok>0; x,y,z=G[ok][:,:3].T; n=G[ok][:,3:]; n/=np.linalg.norm(n,axis=1,keepdims=True)
    er=core_of(V['A2o']); hf,hb=hair(V,'f'),hair(V,'c'); kk=V['cfg'].get('uniforme',.75); h2=2*J['H']; rows=np.arange(2*R)[:,None]/2.; hh_=np.clip((J['ya']-rows)/(.03*J['H'])+.5,0,1)*np.ones((1,2*R)); skf,skb=(hf[...,1]>200)&er,(hb[...,1]>200)&core_of(V['B2'])
    V['IF'],med=even(V['IF'],skf,h2,None,kk,hh_); V['IC'],_=even(V['IC'],skb,h2,med,kk,hh_); IF=spread(V['IF'],er); IC=cv2.remap(V['IC'],V['mx'],V['my'],cv2.INTER_CUBIC); IC=np.clip(spread(IC,core_of(V['A2o']&V['cur2'])),0,255)
    def samp(I,x,y): 
        X,Y=(x*2+.5).astype('f4'),(y*2+.5).astype('f4'); k=8192; pad=-len(X)%k; X,Y=np.pad(X,(0,pad)).reshape(-1,k),np.pad(Y,(0,pad)).reshape(-1,k); o=[cv2.remap(I,X[i:i+4000],Y[i:i+4000],1,borderMode=1) for i in range(0,len(X),4000)]; return np.concatenate(o).reshape(-1,3)[:len(x)]
    iy,ix=np.clip(y.round().astype(int),0,R-1),np.clip(x.round().astype(int),0,R-1); mid=((V['zf']+V['zb'])/2)[iy,ix]; cen,half=V['cen'][iy,ix],np.maximum(V['half'][iy,ix],4); arm=V['wa'][iy,ix]>.5; head=V['wh'][iy,ix]>.5
    dz=z-mid; thk=((V['zf']-V['zb'])/2)[iy,ix]; rr_=np.arange(R)
    def wave(v,lo,hi):
        """anda da borda para o miolo e volta, sem emenda"""
        w=hi-lo; k=v%(2*w); return hi-np.where(k<=w,k,2*w-k)
    sg=np.sign(x-J['cx']); hr_,hc_=np.maximum(np.interp(y,rr_,V['hr']),2),np.interp(y,rr_,V['hc']); q=abs(dz)*.85; bb=V['bc']
    hs_=np.maximum(np.where(y<J['cr'],np.interp(y,rr_,bb[0]),np.interp(y,rr_,bb[1])),3); ce=np.where(y<J['cr'],J['cx'],J['cx']+sg*np.interp(y,rr_,bb[2])); body=ce+np.sign(x-ce)*wave(q,hs_*.35,hs_*.90)
    hsx=np.where(abs(x-hc_)<hr_*1.12,hc_+np.sign(x-hc_)*wave(q*V['cfg'].get('lado',1.),hr_*.70*V['cfg'].get('borda',1.),hr_*.90*V['cfg'].get('borda',1.)),x); ac,ah=np.interp(x,rr_,V['ac']),np.maximum(np.interp(x,rr_,V['ah']),2); arm&=abs(y-ac)<ah*1.35; hand=(V['hand'][iy,ix]>.3)|(x<J['cx']-J['wrR']*1.01)|(x>J['cx']+J['wrL']*1.01); up=arm|((abs(y-ac)<ah*1.6)&~head&(y<J['ya'])&(abs(n[:,1])>abs(n[:,0]))&(abs(x-J['cx'])>.045*J['H'])); sx=np.where(up,x,np.where(head,hsx,body))
    sy=np.where(up&~hand,ac+np.sign(y-ac)*wave(q,ah*.30,ah*.86),y)
    front=np.clip(dz/np.maximum(thk*.5,2)+.5,0,1)[:,None]; front=front*front*(3-2*front);     s=lambda v,a,b:np.clip((v-a)/(b-a),0,1)**2*(3-2*np.clip((v-a)/(b-a),0,1)); wf,wb=s(n[:,2],.12,.5)[:,None],s(-n[:,2],.12,.5)[:,None]; ws=1-wf-wb; paint=lambda IF,IC:samp(IF,x,y)*wf+samp(IC,x,y)*wb+(samp(IF,sx,sy)*front+samp(IC,sx,sy)*(1-front))*ws; col=paint(IF,IC)
    if V['own']:
        h_,zn=(J['y1']-y)/J['H']+np.interp(y,np.arange(R),V['dh']),z/J['H']; cs2=np.zeros_like(col); nm=f"{V['nome']}_{V['sex']}"
        for t_,sel in(('d',x<J['cx']),('e',x>=J['cx'])):
            _,_,_,inf=perfil.lado(V['nome'],V['sex'],t_); A_,I_,_l=mask(f'{nm}_{t_}'); I_=no_ear(spread(I_,core_of(A_)),nm,t_); Ls=cv2.cvtColor((np.clip(I_,0,255)/255).astype('f4'),cv2.COLOR_BGR2LAB); sk_=core_of(A_)&(np.linalg.norm((Ls-med)*[.5,1.2,1.2],axis=-1)<19); I_,_=even(I_,sk_,inf['H'],med,kk,np.clip((inf['y1']-inf['H']*(J['y1']-J['ya'])/J['H']-np.arange(I_.shape[0])[:,None])/30.+.5,0,1)*np.ones((1,I_.shape[1]))); X=inf['ref']+zn*inf['H']; X=inf['w']-1-X if inf['mir'] else X; Yy=inf['y1']-h_*inf['H']; cs2[sel]=samp(I_,X[sel]/2-.25,Yy[sel]/2-.25); ty=(V['yy']>J['cr']+.1*J['H'])&V['m']; 
            f_=np.median(V['IF'][int(2*(J['y1']-.3*J['H'])):int(2*(J['y1']-.1*J['H']))][V['A2'][int(2*(J['y1']-.3*J['H'])):int(2*(J['y1']-.1*J['H']))]],0); g_=np.median(I_[int(inf['y1']-.3*inf['H']):int(inf['y1']-.1*inf['H'])][A_[int(inf['y1']-.3*inf['H']):int(inf['y1']-.1*inf['H'])]],0); cs2[sel]*=np.clip(f_/np.maximum(g_,1),.8,1.25)
        z_=ARM.get(nm); cov=np.zeros(len(x),bool)
        if z_ is None and nm not in perfil.ANTIGO: i0=perfil.lado('humano','M','d')[3]; i1=perfil.lado(V['nome'],V['sex'],'d')[3]; k0=i1['H']/i0['H']; dy=float(np.clip(perfil.VAO[nm]-perfil.VAO['humano_M'],-.03,.08))*i1['H']; z_=[(int(i1['ref']+(a-i0['ref'])*k0),int(i1['y1']-(i0['y1']-b)*k0-dy)) for a,b in ARM['humano_M']]
        if z_:
            inf=perfil.lado(V['nome'],V['sex'],'d')[3]; pm=np.zeros((1254,1254),'u1'); cv2.fillPoly(pm,[np.array(z_)],1); cov=pm[np.clip((inf['y1']-h_*inf['H']).astype(int),0,1253),np.clip((inf['ref']+zn*inf['H']).astype(int),0,1253)]>0
        arm_hit=cov if z_ else (~head)&(np.hypot(zn+.012,(y-J['ya'])/J['H'])<.052); sem=head&(nm=='velyriano_M'); good=(~sem&(V['far'][iy,ix]<.35)&~arm&~hand&(abs(x-J['cx'])<.17*J['H'])&~arm_hit&~up)[:,None]; a0,a1=(.38,.78); nh=n[:,2]/np.maximum(np.hypot(n[:,0],n[:,2]),.05); wf2=np.where(head,s(nh,*V['cfg'].get('vira',(.20,.52))),s(nh,a0,a1))[:,None]; wb2=s(-nh,a0,a1)[:,None]; bu=orelha.BURACO.get(nm+'_f'); wf2=wf2*(1-np.clip(samp(np.repeat(bu[...,None],3,2),x,y)[:,:1]*1.3,0,1)*head[:,None]) if bu is not None else wf2; good&=~((abs(x-J['cx'])>.078*J['H'])&(y>J['ya']-.035*J['H'])&(y<J['ya']+.09*J['H'])&(nm in perfil.LONGO))[:,None]; col=np.where(good,samp(IF,x,y)*wf2+samp(IC,x,y)*wb2+cs2*(1-wf2-wb2),col)
    if V['orelha'].max()>0:
        Ge,_=raster(uv.astype('f8'),ti.astype('i8'),V['orelha'][vm].astype('f8'),No.astype('f8'),N); Ge=Ge[ok]
        for c_,t_ in((1,'d'),(2,'e')):
            sel=abs(Ge[:,2]-c_)<.3; A_,I_,_l=mask(f"{V['nome']}_{V['sex']}_{t_}"); m_=np.zeros(A_.shape,'u1'); cv2.fillPoly(m_,[orelha.contorno(f"{V['nome']}_{V['sex']}",t_).round().astype('i4')],1); I_=spread(I_,cv2.erode(m_,np.ones((7,7),'u1'))>0); col[sel]=samp(I_,Ge[sel,0]/2-.25,Ge[sel,1]/2-.25)
    elif V['cfg'].get('orelha'):
        e_=np.clip((V['far'][iy,ix]-.35)/.3,0,1)[:,None]*head[:,None]; f_=s(n[:,2],-.25,.15)[:,None]; col=col*(1-e_)+(samp(IF,x,y)*f_+samp(IC,x,y)*(1-f_))*e_
    i=nd.distance_transform_edt(~ok,return_distances=False,return_indices=True); cut=min(N,int(np.ceil((np.where(ok.any(1))[0].max()+6)/64))*64)
    def page(c): T=np.zeros((N,N,3),'f4'); T[ok]=c; return np.clip(T[i[0],i[1]],0,255).astype('u1')[:cut]
    mk=page(paint(hf,np.clip(cv2.remap(hb,V['mx'],V['my'],1),0,255))); return P,No,ti,uv/[N,cut],page(col),mk
def skeleton(V):
    J=V['J']; H,cx=J['H'],J['cx']; zf,zb,m=V['zf'],V['zb'],V['m']; mz=lambda x,y,k=.5:float((zf*k+zb*(1-k))[int(np.clip(y,0,R-1)),int(np.clip(x,0,R-1))]); o={}; leg=J['y1']-J['cr']
    o['Hips']=(cx,J['cr']-.075*H,mz(cx,J['cr']-.06*H)); tr=J['ya']-o['Hips'][1]
    for n,f,k in(('Spine',.18,.42),('Chest',.48,.42),('UpperChest',.74,.42)): y=o['Hips'][1]+tr*f; o[n]=(cx,y,mz(cx,y,k))
    o['Neck']=(cx,J['ya']-.018*H,mz(cx,J['ya']-.018*H,.4)); o['Head']=(cx,J['ya']-(J['ya']-J['y0'])*.33,mz(cx,J['ya']-.3*(J['ya']-J['y0']),.45)); o['HeadEnd']=(cx,J['y0'],o['Head'][2])
    for s,t,n in((1,'L','Left'),(-1,'R','Right')):
        ys=J['yy'+t]; P=lambda p:(cx+s*J[p+t],ys[p],mz(cx+s*J[p+t],ys[p])); o[n+'Shoulder']=(cx+s*.022*H,ys['sh']+.006*H,o['UpperChest'][2]); o[n+'UpperArm']=(*P('sh')[:2],P('el')[2]); o[n+'LowerArm']=P('el'); o[n+'Hand']=P('wr'); o[n+'HandEnd']=(cx+s*(J['wr'+t]+.6*(J['tip'+t]-J['wr'+t])),ys['wr'],P('wr')[2])
        q=J['leg'+t]; an=J['y1']-.052*H*V['cfg'].get('tornozelo',1); o[n+'UpperLeg']=(cx+s*q[0]*.98,J['cr']-.05*H,mz(cx+s*q[0],J['cr']+.03*H)); o[n+'LowerLeg']=(cx+s*q[1],J['cr']+.44*leg,mz(cx+s*q[1],J['cr']+.44*leg,.55)); o[n+'Foot']=(cx+s*q[2],an,mz(cx+s*q[2],an,.38)); fz=o[n+'Foot'][2]; top=float(zf[int(J['y1']-4)][np.clip(int(cx+s*q[2]),0,R-1)]); o[n+'Toes']=(cx+s*q[2]*1.04,J['y1']-.013*H,fz+(top-fz)*.62); o[n+'ToesEnd']=(cx+s*q[2]*1.06,J['y1']-.010*H,top)
    return o
if __name__=='__main__':
    n,sex=sys.argv[1:3]; cfg={**POVOS[n].get('geral',{}),**POVOS[n].get(sex,{})}; V=volume(n,sex,cfg); V['cfg']=cfg; V['nome']=n; p,t=mesh(V,cfg.get('faces',40000)); print('malha',len(p),len(t),flush=True); P,No,ti,uv,T,K_=bake(V,p,t); K=skeleton(V); J=V['J']; sc=cfg['altura']/J['H']; f=lambda q:np.c_[(q[:,0]-J['cx'])*sc,-q[:,2]*sc,(J['y1']+.5-q[:,1])*sc] # blender: x dir, -y frente, z cima
    w=f(p); vol=np.einsum('ij,ij->i',w[t[:,0]],np.cross(w[t[:,1]],w[t[:,2]])).sum()
    if vol<0: t=t[:,::-1].copy(); ti=ti[:,::-1].copy()
    os.makedirs('out',exist_ok=True); np.savez('out/%s_%s.npz'%(n,sex),P=f(P),N=np.c_[No[:,0],-No[:,2],-No[:,1]],T=ti,UV=uv,jn=list(K),jp=f(np.array(list(K.values()),float)),W=f(p),WT=t); cv2.imwrite('out/%s_%s.png'%(n,sex),T); cv2.imwrite('out/%s_%s_partes.png'%(n,sex),K_); json.dump(dict(sc=sc,cx=J['cx'],y1=float(J['y1'])),open('out/%s_%s.json'%(n,sex),'w')); print('uv',len(P),uv.max(),flush=True)
