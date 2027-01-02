"""Profundidade fina so da cabeca (recorte grande da arte), para nariz, labios e orbitas."""
import numpy as np,onnxruntime as ort,cv2,sys
from PIL import Image
o=ort.SessionOptions(); o.intra_op_num_threads=2; s=ort.InferenceSession('/home/claude/pesos/depth_anything_v2_vits_dynamic.onnx',o,providers=['CPUExecutionProvider']); M=np.array([.485,.456,.406],np.float32); S=np.array([.229,.224,.225],np.float32)
for k in sys.argv[1:]:
    n,x=k.rsplit('_',1); im=cv2.imread(f'q/{n}_{x}_f_2x.png'); m=cv2.imread(f'q/{n}_{x}_f_mask.png',0)>128; ys,xs=np.where(m); y0,H=ys.min(),ys.max()-ys.min(); cx=int(np.where(m[int(y0+.5*H)])[0].mean()); w=int(.13*H); a=max(0,y0-10); c=im[a:a+2*w,cx-w:cx+w][...,::-1]; d=None
    for z in(518,686): t=(cv2.resize(c,(z,z),interpolation=cv2.INTER_CUBIC).astype('f4')/255-M)/S; q=np.squeeze(s.run(None,{s.get_inputs()[0].name:t.transpose(2,0,1)[None].astype('f4')})[0]).astype('f4'); q=cv2.resize(q,(c.shape[1],c.shape[0]),interpolation=cv2.INTER_CUBIC); d=q if d is None else d*.5+q*.5*(d.std()/q.std())
    np.savez(f'q/{k}_cab.npz',d=d,y=a,x=cx-w); print(k,c.shape,flush=True)
