"""Orelha pontuda feita do desenho de lado: contorno recortado, concha fina e pintura propria."""
import numpy as np,cv2
from scipy import ndimage as nd
# contorno no lado direito (a imagem do lado esquerdo e o espelho)
LADO={'elfa_noturna_M':[(291.4,36.9),(303.6,40),(315,43.8),(323.6,46.4),(330.7,49.7),(335,54.3),(335.7,59.3),(335,64.6),(331.4,66),(326.4,62.9),(319.3,58.3),(312,52),(303.6,45.7),(295.7,40.7)],
'elfo_claro_M':[(290.7,42.3),(297.9,44.3),(305.7,48.6),(310.7,52),(312,57),(311.9,62.9),(310,66.9),(305.7,65.4),(300.7,60.7),(295.7,52.9),(292.9,47.1)],
'elfo_claro_F':[(291,46.4),(297.9,47.9),(305,50.7),(309.3,55.7),(310.4,60.7),(310,66.4),(308.6,69.7),(304.3,67.4),(300,61.4),(295.7,55),(292.9,50)]}
# na frente e nas costas: linhas onde a orelha comeca e acaba, e o miolo pintado que sai da cabeca
FRENTE={'elfa_noturna_M':(78,140,[(-90,-2),(-50,20),(-42,36),(-40,62),(-56,54)]),'elfo_claro_M':(86,142,[(-83,2),(-50,16),(-46,24),(-46,56),(-57,48)]),'elfo_claro_F':(70,126,[(-81,0),(-49,20),(-45,28),(-44,56),(-57,50)])}
ABRE={'elfa_noturna_M':(.051,.092),'elfo_claro_M':(.051,.080),'elfo_claro_F':(.051,.080)}
LADO.update({'orc_F': [(305.4, 56.1), (311.4, 58.0), (318.2, 62.1), (323.1, 66.7), (323.6, 71.5), (321.7, 77.5), (319.8, 81.3), (316.8, 79.7), (312.2, 74.3), (308.7, 67.5), (306.2, 60.7)], 'atlante_M': [(292.9, 42.0), (304.3, 44.7), (315.1, 50.2), (321.9, 56.7), (322.7, 62.9), (320.0, 68.3), (316.8, 75.7), (313.8, 71.0), (306.2, 70.8), (307.8, 65.6), (304.3, 60.2), (297.5, 58.8), (301.0, 53.4), (298.3, 47.4)], 'atlante_F': [(276.4, 23.6), (289.9, 30.3), (303.5, 37.7), (313.0, 42.6), (317.3, 47.4), (317.6, 54.8), (315.1, 60.5), (311.6, 58.8), (304.8, 52.1), (299.4, 43.9), (292.6, 37.1), (284.5, 30.3)]})
FRENTE.update({'orc_F':(88,138,[(-84,0),(-62,15),(-54,26),(-54,48),(-64,38)]),'atlante_M':(90,144,[(-90,0),(-60,4),(-42,18),(-42,46),(-58,52),(-75,28)]),'atlante_F':(61,126,[(-89,0),(-62,18),(-44,34),(-42,63),(-56,44)])})
LADO.update({'anao_M': [(316.2, 58.3), (321.7, 60.7), (324.9, 68.6), (323.8, 75.3), (320.3, 84.8), (314.9, 82.1), (310.8, 75.3), (307.6, 67.2), (310.3, 60.4)], 'anao_F': [(310.1, 64.0), (313.8, 61.6), (317.9, 63.5), (321.0, 68.4), (322.2, 74.4), (321.8, 82.4), (318.6, 82.4), (314.5, 76.8), (310.6, 71.3)], 'vampiro_M': [(300.6, 56.0), (304.5, 50.9), (309.8, 53.1), (313.5, 58.4), (313.9, 67.6), (311.0, 68.8), (306.2, 65.2), (302.6, 61.3)]})
FRENTE.update({'anao_M':(119,173,[(-82,2),(-68,0),(-57,12),(-57,50),(-70,50),(-82,24)]),'anao_F':(116,170,[(-80,0),(-62,2),(-52,16),(-52,52),(-66,44)]),'vampiro_M':(99,140,[(-60,0),(-40,10),(-38,38),(-48,34)])})
ABRE.update({'anao_M':(.060,.078),'anao_F':(.060,.075),'vampiro_M':(.042,.056),'orc_F':(.056,.080),'atlante_M':(.052,.083),'atlante_F':(.038,.080)})
_E={}
def espelho(k):
    if k in('elfa_noturna_M','elfo_claro_M','elfo_claro_F'): return 624
    if k not in _E:
        a,b=[cv2.imread(f'q/{k}_{t}_mask.png',0)>128 for t in 'de']; y=np.where(a.any(1))[0].min(); _E[k]=(np.where(a[y:y+160].any(0))[0].max()+np.where(b[y:y+160].any(0))[0].min())/2
    return _E[k]
BURACO={}
for k_ in('anao_M','anao_F','vampiro_M'): LADO.pop(k_) # orelha fica pintada de lado
def limpa(n,m,im):
    """tira a orelha da silhueta e da pintura da cabeca"""
    k,s=n[:-2],n[-1]
    if k not in FRENTE or s not in 'fc': return m,im
    y0,y1,q=FRENTE[k]; e=[]
    for y in(y0-4,y1+4):
        x=np.where(m[y])[0]; e.append((x.min(),x.max()))
    cx=(e[0][0]+e[0][1])/2; m=m.copy(); hole=np.zeros(m.shape,'u1'); xs=np.arange(m.shape[1])
    for y in range(y0-3,y1+4):
        t=(y-y0+4)/(y1-y0+8); a,b=[e[0][i]*(1-t)+e[1][i]*t for i in(0,1)]; m[y]=(xs>=a)&(xs<=b); hole[y]|=((xs<a+5)|(xs>b-5)).astype('u1')
    if s=='f':
        for g in(1,-1): cv2.fillPoly(hole,[np.array([(cx-g*x*-1,y0+y) for x,y in q]).round().astype('i4')],1); 
    hole=cv2.dilate(hole,np.ones((5,5),'u1')); im=im.copy(); I0=im.copy(); R_=np.random.RandomState(3)
    for x in np.where(hole.any(0))[0]: # fios de cima a baixo: cada coluna liga o cabelo de cima ao de baixo
        r=np.where(hole[:,x])[0]
        for g in np.split(r,np.where(np.diff(r)>1)[0]+1):
            a,b=g[0],g[-1]; up=[y for y in range(a-4,a-14,-1) if y>=0 and m[y,min(max(x-4,0),1253)] and m[y,min(x+4,1253)]]; dn=[y for y in range(b+4,b+14) if y<1254 and m[y,max(x-4,0)] and m[y,min(x+4,1253)]]
            if not up and not dn: continue
            up,dn=up or dn,dn or up; t=(np.arange(a,b+1)-a)/max(b-a,1); k=np.arange(len(t)); u=I0[np.take(up,np.minimum(k,2*len(up)-1-k)%len(up)) if 0 else np.array(up)[np.abs((k%(2*len(up)))-len(up)+.5).astype(int)],x]; v=I0[np.array(dn)[np.abs((k[::-1]%(2*len(dn)))-len(dn)+.5).astype(int)],x]; im[a:b+1,x]=u*(1-t)[:,None]+v*t[:,None]
    w=cv2.GaussianBlur(hole.astype('f4'),(0,0),2)[...,None]; im=(im*(1-w)+cv2.GaussianBlur(im,(0,0),sigmaX=1.6,sigmaY=3)*w).astype('f4'); return m,im
def contorno(k,t,n=90):
    from scipy.interpolate import splprep,splev
    q=np.array(LADO[k],float); 
    if t=='e': q[:,0]=espelho(k)-q[:,0]
    # a ponta fica viva: curva aberta que sai dela e volta
    q=np.r_[q,q[:1]]; tk,_=splprep(q.T,s=.6,k=3); return np.array(splev(np.linspace(0,1,n,endpoint=False),tk)).T*2
def peca(V,k,t,inf):
    """devolve vertices (x,y,z), triangulos e a posicao de cada um no desenho de lado"""
    from scipy.spatial import Delaunay
    from matplotlib.path import Path
    J=V['J']; H=J['H']; c=contorno(k,t); p=Path(c); g=np.stack(np.meshgrid(np.arange(c[:,0].min(),c[:,0].max(),1.9),np.arange(c[:,1].min(),c[:,1].max(),1.9)),-1).reshape(-1,2); m=np.zeros((1254,1254),'u1'); cv2.fillPoly(m,[c.round().astype('i4')],1); d=cv2.GaussianBlur(nd.distance_transform_edt(m).astype('f4'),(0,0),1.6); dd=lambda q:nd.map_coordinates(d,[q[:,1],q[:,0]],order=1)
    g=g[p.contains_points(g)&(dd(g)>1.9)]; q=np.r_[c,g]; T=Delaunay(q).simplices; T=T[p.contains_points(q[T].mean(1))]; n=len(c)
    X=inf['w']-1-q[:,0] if inf['mir'] else q[:,0]; z=(X-inf['ref'])/inf['H']*H; y=J['y1']-(inf['y1']-q[:,1])/inf['H']*H; u=(z.max()-z)/np.ptp(z); a,b=ABRE[k]; out=(a+(b-a)*u**.9)*H
    e=dd(q)/max(d.max(),1); e[:n]=0; rim=np.sin(np.clip(e/.35,0,1)*np.pi); cup=-.006*H*np.clip((e-.15)/.6,0,1)**.8; f=out+.0010*H*rim+cup; bk=np.minimum(out-.0030*H*np.clip(e/.2,0,1),f-.0026*H*np.clip(e/.2,0,1))
    from scipy.sparse import coo_matrix
    E=np.r_[T[:,:2],T[:,1:],T[:,[2,0]]]; E=np.r_[E,E[:,::-1]]; G=coo_matrix((np.ones(len(E)),(E[:,0],E[:,1])),(len(q),)*2).tocsr(); dg=np.maximum(np.asarray(G.sum(1)).ravel(),1)
    for _ in range(30): f=.4*f+.6*(G@f)/dg; bk=.4*bk+.6*(G@bk)/dg
    bk[:n]=f[:n]=(f[:n]+bk[:n])/2
    s=-1 if t=='d' else 1; A=np.c_[J['cx']+s*f,y,z]; B=np.c_[J['cx']+s*bk,y,z][n:]; i=np.arange(len(q)); i[n:]+=len(g); T2=i[T][:,::-1]; P=np.r_[A,B]; T=np.r_[T,T2]; Q=np.r_[q,q[n:]]
    w=np.cross(P[T[:len(T)//2,1]]-P[T[:len(T)//2,0]],P[T[:len(T)//2,2]]-P[T[:len(T)//2,0]])[:,0].sum()
    return P,(T if w*s>0 else T[:,::-1]),Q
