"""Perfil de lado medido nas vistas laterais: frente e costas do corpo por altura.
Unidades: fracao da altura; z positivo = frente; zero = meio do quadril."""
import numpy as np,cv2
from scipy import ndimage as nd
# altura em que o braco encosta nas costas do desenho
BRACO={'humano_M':(.665,.79),'lupareo_M':(.66,.775),'lupareo_F':(.66,.775)}
PROPRIO=('elfa_noturna_M',)+tuple(f'{n}_{s}' for n in('elfo_claro','humano','lupareo','felino','kitsune','vampiro','anao','golem','orc','corvo','velyriano','driade','dragonide','atlante') for s in 'MF')
ANTIGO=('elfa_noturna_M','elfa_noturna_F','elfo_claro_M','elfo_claro_F') # desenhos com o braco apontado para quem olha
OLHO_LADO={'dragonide_M':125,'dragonide_F':155,'corvo_F':152,'velyriano_M':116} # quem tem chifre ou crista: a altura sai do olho
ALT={}; VAO={}
def vao(m,y1,H,x0):
    """altura em que o braco encosta nas costas"""
    o=.60
    for h in np.arange(.56,.80,.0025):
        r=np.where(m[int(y1-h*H)])[0]; r=np.split(r,np.where(np.diff(r)>2)[0]+1); k=[q for q in r if q[-1]<x0 and len(q)>8]
        if k: o=h
    return o
def lado(n,s,t):
    m=cv2.imread(f'q/{n}_{s}_{t}_mask.png',0)>128; l,k=nd.label(m); m=l==1+int(np.argmax(nd.sum(m,l,range(1,k+1)))); m=m if t=='d' else m[:,::-1]; ys=np.where(m.any(1))[0]; y0,y1=ys.min(),ys.max(); H=float(ALT.get(f'{n}_{s}',y1-y0)); h=np.linspace(0,1,561); F=np.zeros(561);B=np.zeros(561)
    r=np.where(m[int(y1-.45*H)])[0]; x0=(r.max()+max(r.min(),r.max()-.16*H))/2
    for i,v in enumerate(h): # so o corpo: o braco aberto para tras fica de fora quando ha vao
        r=np.where(m[max(int(round(y1-v*H)),y0)])[0]; r=np.split(r,np.where(np.diff(r)>1)[0]+1); r=min(r,key=lambda q:max(q[0]-x0,x0-q[-1],0)-len(q)*1e-3); F[i],B[i]=r[-1],r[0]
    k_=f'{n}_{s}'; c=None
    if k_ not in ANTIGO: VAO[k_]=vao(m,y1,H,x0); c=BRACO.get(k_,(VAO[k_]-.002,min(VAO[k_]+.12,.805)))
    if c: k=(h>c[0])&(h<c[1]); B[k]=np.interp(h[k],c,np.interp(c,h,B))
    a=int(.50*560); ref=(F[a]+B[a])/2; return h,(F-ref)/H,(B-ref)/H,dict(y0=y0,y1=y1,H=H,ref=ref,w=m.shape[1],mir=t=='e')
LONGO=('vampiro_F','orc_F','anao_M','anao_F','velyriano_M')
def medir(n,s):
    if (n,s)==('elfa_noturna','F'): h,F,B,i=lado(n,s,'e'); return h,F,B
    h,F1,B1,_=lado(n,s,'d'); _,F2,B2,_=lado(n,s,'e'); return h,(F1+F2)/2,(B1+B2)/2
def corpo(n,s):
    """curvas do tronco sem o cabelo (o cabelo entra depois, so onde existe)"""
    k_=f'{n}_{s}'; h,F,B=medir(n,s); hf,Ff,Bf=medir('elfa_noturna','F'); cut={'elfa_noturna_M':.735,'elfo_claro_M':.615,'elfo_claro_F':.60}.get(f'{n}_{s}'); cut=cut or (max(VAO.get(f'{n}_{s}',.66),.62) if f'{n}_{s}' in LONGO else None); Bc=B.copy(); sh=dict(anao=.045 if s=='M' else .03).get(n,0); hf=hf-sh
    if cut: k=h>cut; ref=np.interp(cut,h,B); Bc[k]=ref+(np.interp(h[k],hf,Bf)-np.interp(cut,hf,Bf))*(1.1 if s=='M' else 1)
    if n=='lupareo': k=h>.69; e=np.interp(.69,h,B)+np.interp(h[k],hf,Bf)-np.interp(.69,hf,Bf); Bc[k]=e+.5*(B[k]-e)
    if k_=='velyriano_M': q=lado('elfa_noturna','M','d'); k=h>.86; B[k]=np.maximum(B[k],q[2][k])
    if k_ in OLHO_LADO: k=h>.80; B[k]=np.maximum(B[k],-.085)
    k=h>.845; Bc[k]=np.minimum(Bc[k],0)*0+np.interp(h[k],[.845,.875,1],[np.interp(.845,h,Bc),-.035,-.045]); g=lambda a:nd.gaussian_filter1d(a,3); return h,g(F),g(Bc),F,B
