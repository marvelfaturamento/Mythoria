"""Iguala a claridade dos bracos (pintados com luz de cima) com a do tronco, na textura ja pronta."""
import sys,numpy as np,cv2
from corpo import raster
for k in sys.argv[1:]:
    d=np.load(f'out/{k}.npz'); P,T,UV=d['P'],d['T'],d['UV']; j=dict(zip(d['jn'],d['jp'])); H=P[:,2].max()-P[:,2].min(); t=cv2.imread(f'out/{k}.png'); h,w=t.shape[:2]; kN=max(h,w); G,ok=raster((UV*[w,h]).astype('f8'),T.astype('i8'),P.astype('f8'),P.astype('f8'),kN); x,z=abs(G[:h,:w,0]),G[:h,:w,2]; ok=ok[:h,:w]>0
    sk=cv2.resize(cv2.imread(f'out/{k}_partes.png'),(w,h))[...,1]>140; sx=abs(j['LeftUpperArm'][0]); sz=j['LeftUpperArm'][2]; cz=j['Hips'][2]; L=cv2.cvtColor(t.astype('f4')/255,cv2.COLOR_BGR2LAB); arm=ok&sk&(x>sx+.06*H)&(z>cz+.1*H); tor=ok&sk&(x<.11*H)&(z>.25*H)&(z<sz-.04*H); a,b=[np.median(L[q],0) for q in(arm,tor)]; s=(b-a)*[.9,.7,.7]; s[0]=np.clip(s[0],-12,6); s[1:]=np.clip(s[1:],-7,7)
    f=np.clip((x-sx+.02*H)/(.07*H),0,1)*(z>cz+.1*H); f=np.where(ok,f,0); from scipy import ndimage as nd
    i=nd.distance_transform_edt(~ok,return_distances=False,return_indices=True); f=f[i[0],i[1]]; L+=f[...,None]*s; cv2.imwrite(f'out/{k}.png',np.clip(cv2.cvtColor(L.astype('f4'),cv2.COLOR_LAB2BGR)*255,0,255).astype('u1')); print(k,a.round(1),b.round(1),s.round(1),flush=True)
