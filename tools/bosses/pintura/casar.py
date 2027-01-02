"""Espelha a vista de costas e encaixa na silhueta da frente."""
import sys,numpy as np,cv2
from scipy import ndimage as nd
sys.path.insert(0,'/home/claude/marvelfaturamento/mythoria/tools/bosses/pintura'); import molde; from fichas import FICHAS
def box(m): ys,xs=np.where(m); return xs.min(),xs.max(),ys.min(),ys.max()
def max_part(m):
    m=nd.binary_fill_holes(nd.binary_opening(nd.binary_closing(m,iterations=5),iterations=7)); l,k=nd.label(m); z=nd.sum(m,l,range(1,k+1)); return l==1+int(np.argmax(z))
def field(m,d):
    i=np.clip(nd.distance_transform_edt(m)/60,0,1); o=np.clip(nd.distance_transform_edt(~m)/60,0,1); return np.clip((i-o)*.5+.5,0,1)
PARES=[((560,110),(849,110)),((440,130),(765,130)),((690,60),(950,50)),((600,10),(760,20)),((490,200),(800,205)),((640,220),(900,210)),((465,320),(770,310)),((660,310),(930,300)),((600,300),(849,280)),((720,400),(849,360)),((850,470),(849,440)),((430,460),(690,400)),((520,600),(740,520)),((650,560),(690,500)),((780,300),(960,340)),((900,350),(1000,390)),((820,560),(770,545)),
 ((1040,500),(849,520)),((1130,560),(874,600)),((1210,620),(924,680)),((1290,680),(1014,740)),((1380,730),(1174,770)),((1480,760),(1354,800)),((1580,755),(1524,760)),((1660,710),(1644,680)),((1710,640),(1674,600)),((1620,560),(1584,545)),((1060,420),(960,470)),((1200,510),(1000,610)),
 ((960,560),(820,600)),((1080,640),(860,680)),((690,650),(695,640)),((650,830),(669,825)),((540,845),(600,835)),((430,640),(600,640)),((390,820),(549,800))]
def dragao(n):
    from scipy.interpolate import RBFInterpolator as R
    H,W=887,1774; a=np.array([p[0] for p in PARES],float); b=np.array([p[1] for p in PARES],float); g=np.stack(np.meshgrid(np.arange(0,W+8,8),np.arange(0,H+8,8)),-1).reshape(-1,2).astype(float); o=R(a,b,smoothing=40)(g).reshape(H//8+2,-1,2).astype('f4')[:, :W//8+2]
    yy,xx=np.mgrid[:H,:W].astype('f4'); mx=cv2.remap(o[...,0],xx/8,yy/8,1); my=cv2.remap(o[...,1],xx/8,yy/8,1); np.savez_compressed(n+'_mapa_tras.npz',mx=mx,my=my)
    w=cv2.remap(cv2.imread(n+'_tras.png')[:,::-1],mx,my,1); cv2.imwrite('/tmp/c_%s.png'%n,w)
for n in sys.argv[1:]:
    if n=='vharzun': dragao(n); continue
    cfg=FICHAS[n]; f=cv2.imread(n+'.png'); H,W=f.shape[:2]; A=molde.cutout(n,cfg,None,np.load(n+'_dS.npy')); bm=cv2.imread(n+'_tras_mask.png',0); dS=np.load(n+'_tras_dS.npy')
    B=molde.cutout(n+'_tras',{k:v for k,v in cfg.items() if k in('corte','alfa','solto','furo','chao')},None,dS)[:,::-1]
    lim=dict(a=box(A),b=box(B)); a,b=lim['a'],lim['b']; sx=(b[1]-b[0])/(a[1]-a[0]); sy=(b[3]-b[2])/(a[3]-a[2]); yy,xx=np.mgrid[:H,:W].astype('f4'); mx=(xx-a[0])*sx+b[0]; my=(yy-a[2])*sy+b[2]
    mx,my=mx.astype('f4'),my.astype('f4'); gun=np.zeros_like(A)
    for L in cfg.get('camadas',[]):
        if 'junta' in L:
            for p in L['forma']: gun|=molde.poly(A.shape,p)
    for p in cfg.get('retos',[])[:1]:
        if n=='kaelvar': gun|=molde.poly(A.shape,p)
    for p in cfg.get('tras_frente',[]): gun|=molde.poly(A.shape,p)
    gun=nd.binary_dilation(gun,iterations=10); big=lambda m:max_part(m&~gun)
    for it in range(5):
        cur=cv2.remap(B.astype('f4'),mx,my,1)>.5; F=(field(big(A),0)*255).astype('u1'); G=(field(big(cur),0)*255).astype('u1'); dis=cv2.DISOpticalFlow_create(2); dis.setFinestScale(1); fl=dis.calc(F,G,None); fl=cv2.GaussianBlur(fl,(0,0),[34,26,20,15,11][it])
        px,py=(xx+fl[...,0]).astype('f4'),(yy+fl[...,1]).astype('f4'); mx=cv2.remap(mx,px,py,1,borderMode=cv2.BORDER_REPLICATE); my=cv2.remap(my,px,py,1,borderMode=cv2.BORDER_REPLICATE)
    cur=cv2.remap(B.astype('f4'),mx,my,1)>.5; print(n,'encaixe %.3f'%((cur&A).sum()/(cur|A).sum()),flush=True); np.savez_compressed(n+'_mapa_tras.npz',mx=mx,my=my)
    w=cv2.remap(cv2.imread(n+'_tras.png')[:,::-1],mx,my,1); o=np.where(A[...,None],w,(90,20,90)).astype('u1'); o=np.where((A&~cur)[...,None],(0,0,255),o).astype('u1'); cv2.imwrite('/tmp/c_%s.png'%n,o)
