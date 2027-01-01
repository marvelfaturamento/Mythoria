import torch,torch.nn as nn,numpy as np,sys
from PIL import Image
class S(nn.Module):
    def __init__(s,nf=64,nc=32):
        super().__init__(); b=[nn.Conv2d(3,nf,3,1,1),nn.PReLU(nf)]
        for _ in range(nc): b+=[nn.Conv2d(nf,nf,3,1,1),nn.PReLU(nf)]
        b+=[nn.Conv2d(nf,48,3,1,1)]; s.body=nn.ModuleList(b); s.up=nn.PixelShuffle(4)
    def forward(s,x):
        o=x
        for m in s.body: o=m(o)
        return s.up(o)+nn.functional.interpolate(x,scale_factor=4,mode='nearest')
m=S(); w=torch.load('/home/claude/pesos/realesr-general-x4v3.pth',map_location='cpu',weights_only=True); m.load_state_dict(w.get('params',w)); m.eval(); torch.set_num_threads(2)
with torch.no_grad():
    for n in sys.argv[1:]:
        im=Image.open(n+'.png').convert('RGB'); a=torch.from_numpy(np.asarray(im,np.float32)/255).permute(2,0,1)[None]; _,_,H,W=a.shape; out=np.zeros((H*2,W*2,3),'u1'); T=256; P=12
        for y in range(0,H,T):
            for x in range(0,W,T):
                y0,x0=max(0,y-P),max(0,x-P); y1,x1=min(H,y+T+P),min(W,x+T+P); r=m(a[:,:,y0:y1,x0:x1])[0].clamp(0,1).permute(1,2,0).numpy(); r=Image.fromarray((r*255).astype('u1')).resize(((x1-x0)*2,(y1-y0)*2),Image.LANCZOS); r=np.asarray(r); ye,xe=min(H,y+T),min(W,x+T); out[y*2:ye*2,x*2:xe*2]=r[(y-y0)*2:(ye-y0)*2,(x-x0)*2:(xe-x0)*2]
        Image.fromarray(out).save(n+'_2x.png'); print(n,out.shape,flush=True)
