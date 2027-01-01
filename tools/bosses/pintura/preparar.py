import numpy as np,onnxruntime as ort,sys
from PIL import Image
W='/home/claude/pesos/'; N=['kaelvar','tharok','inominavel','seraphyne','malreth','aurelius','vharzun']
def sess(f): o=ort.SessionOptions(); o.intra_op_num_threads=2; return ort.InferenceSession(W+f,o,providers=['CPUExecutionProvider'])
s=sess('isnet-general-use.onnx')
for n in N:
    im=Image.open(n+'.png').convert('RGB'); a=np.asarray(im.resize((1024,1024),3),np.float32)/255; x=((a-0.5)/1.0).transpose(2,0,1)[None]
    m=s.run(None,{s.get_inputs()[0].name:x})[0][0,0]; m=(m-m.min())/(m.max()-m.min()); Image.fromarray((m*255).astype('u1')).resize(im.size,3).save(n+'_mask.png')
del s
M=np.array([.485,.456,.406],np.float32); S=np.array([.229,.224,.225],np.float32)
def depth(s,im,w,h):
    a=(np.asarray(im.resize((w,h),3),np.float32)/255-M)/S; d=s.run(None,{s.get_inputs()[0].name:a.transpose(2,0,1)[None]})[0]; d=np.squeeze(d); d=(d-d.min())/(d.max()-d.min()); return Image.fromarray((d*65535).astype('u2').astype('i4'),mode='I').resize(im.size,2)
s=sess('depth_anything_vitl14.onnx'); print(s.get_inputs()[0].shape)
for n in N:
    im=Image.open(n+'.png').convert('RGB'); np.save(n+'_dL.npy',np.asarray(depth(s,im,518,518),np.float32)/65535)
del s
s=sess('depth_anything_v2_vits_dynamic.onnx'); print(s.get_inputs()[0].shape)
for n in N:
    im=Image.open(n+'.png').convert('RGB'); k=1100/max(im.size); w,h=[int(round(v*k/14))*14 for v in im.size]; np.save(n+'_dS.npy',np.asarray(depth(s,im,w,h),np.float32)/65535)
o=Image.new('RGB',(7*300,3*420))
for i,n in enumerate(N):
    f=lambda a:Image.fromarray((np.clip(a,0,1)*255).astype('u1')).convert('RGB')
    for j,p in enumerate([Image.open(n+'_mask.png').convert('RGB'),f(np.load(n+'_dL.npy')),f(np.load(n+'_dS.npy'))]): p.thumbnail((298,418)); o.paste(p,(i*300,j*420))
o.save('prep.png')
