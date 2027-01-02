"""foto rapida do corpo (varios angulos) sem abrir o jogo"""
import sys,numpy as np,cv2,bpy
from corpo import raster
def shot(P,T,UV,tex,ang,S=560,zoom=None,flat=False,scale=1):
    a=np.radians(ang); c,s=np.cos(a),np.sin(a); q=np.c_[P[:,0]*c+P[:,1]*s,P[:,2],P[:,0]*s-P[:,1]*c]; z0,z1=zoom or(P[:,2].min(),P[:,2].max()); k=S*.95/(z1-z0); W=int(S*scale); xy=np.c_[q[:,0]*k+W/2,S*.975-(q[:,1]-z0)*k]; zb=np.full((S,W),-1e9); o=np.full((S,W,3),60,'f4'); n=np.cross(q[T[:,1]]-q[T[:,0]],q[T[:,2]]-q[T[:,0]]); vn=np.zeros_like(q); [np.add.at(vn,T[:,i],n) for i in range(3)]; vn/=np.maximum(np.linalg.norm(vn,axis=1,keepdims=True),1e-9)
    _r(xy,T,q[:,2],vn,UV,tex.astype('f4'),zb,o,flat); return o.clip(0,255).astype('u1')
from numba import njit
@njit
def _r(xy,T,z,vn,UV,tex,zb,o,flat):
    H,W=zb.shape; N=tex.shape[0]; M=tex.shape[1]
    for k in range(len(T)):
        i,j,l=T[k]; a,b,c=xy[i],xy[j],xy[l]; d=(b[0]-a[0])*(c[1]-a[1])-(c[0]-a[0])*(b[1]-a[1])
        if d>-1e-9: continue
        for y in range(max(0,int(min(a[1],b[1],c[1]))),min(H,int(max(a[1],b[1],c[1]))+2)):
            for x in range(max(0,int(min(a[0],b[0],c[0]))),min(W,int(max(a[0],b[0],c[0]))+2)):
                px,py=x+.5,y+.5; v=((px-a[0])*(c[1]-a[1])-(c[0]-a[0])*(py-a[1]))/d; w=((b[0]-a[0])*(py-a[1])-(px-a[0])*(b[1]-a[1]))/d; q=1-v-w
                if v<-.001 or w<-.001 or q<-.001: continue
                Z=q*z[i]+v*z[j]+w*z[l]
                if Z<=zb[y,x]: continue
                zb[y,x]=Z; n=q*vn[i]+v*vn[j]+w*vn[l]; sh=.62+.5*max(0.,(.45*n[0]+.55*n[1]+.7*n[2])/(np.sqrt((n*n).sum())+1e-6)); uu=q*UV[i]+v*UV[j]+w*UV[l]; X=min(M-1,max(0,int(uu[0]*M))); Y=min(N-1,max(0,int(uu[1]*N)))
                for h in range(3): o[y,x,h]=(165. if flat else tex[Y,X,h])*sh
if __name__=='__main__':
    n,sex=sys.argv[1:3]; d=np.load(f'out/{n}_{sex}.npz'); tex=cv2.imread(f'out/{n}_{sex}.png'); P,T,UV=d['P'],d['T'].astype('i8'),d['UV']
    r=[np.hstack([shot(P,T,UV,tex,a,flat=f) for a in(0,35,90,180)]) for f in(False,True)]; h=P[:,2].max(); r.append(np.hstack([shot(P,T,UV,tex,a,zoom=(h*.78,h*1.0),flat=f) for a,f in((0,False),(40,False),(90,False),(40,True))])); cv2.imwrite('/tmp/v.png',np.vstack(r))
