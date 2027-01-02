import numpy as np,onnxruntime as ort,cv2,sys,os
from PIL import Image
W='/home/claude/pesos/'; os.makedirs('q',exist_ok=True)
N=['humano','elfo_claro','elfa_noturna','minotauro','lupareo','lupareo_roupa','kitsune','dragonide','velyriano','anao','orc','driade','golem','vampiro','corvo','felino','atlante']
Q={'M_f':(0,0),'M_c':(1,0),'F_f':(0,1),'F_c':(1,1)}; K=[]
for n in N:
    im=Image.open(('drag-000' if n=='dragonide' else n)+'.png').convert('RGB'); h=im.size[0]//2
    for t,(x,y) in Q.items(): im.crop((x*h,y*h,x*h+h,y*h+h)).save(f'q/{n}_{t}.png'); K.append(f'q/{n}_{t}')
def sess(f): o=ort.SessionOptions(); o.intra_op_num_threads=2; return ort.InferenceSession(W+f,o,providers=['CPUExecutionProvider'])
s=sess('isnet-general-use.onnx')
for n in K:
    im=Image.open(n+'.png'); a=np.asarray(im.resize((1024,1024),3),np.float32)/255; m=s.run(None,{s.get_inputs()[0].name:(a-.5).transpose(2,0,1)[None]})[0][0,0]; m=(m-m.min())/(m.max()-m.min()); Image.fromarray((m*255).astype('u1')).resize((1254,1254),3).save(n+'_mask.png')
print('masks',flush=True)
M=np.array([.485,.456,.406],np.float32); S=np.array([.229,.224,.225],np.float32)
def depth(s,im,w,h):
    a=(np.asarray(im.resize((w,h),3),np.float32)/255-M)/S; d=np.squeeze(s.run(None,{s.get_inputs()[0].name:a.transpose(2,0,1)[None]})[0]).astype('f4'); return (d-d.min())/(d.max()-d.min())
s=sess('depth_anything_v2_vits_dynamic.onnx')
for n in K: np.save(n+'_dS.npy',cv2.resize(depth(s,Image.open(n+'.png'),980,980),(1254,1254),interpolation=cv2.INTER_CUBIC))
print('dS',flush=True); del s
s=sess('depth_anything_vitl14.onnx')
for n in K: np.save(n+'_dL.npy',cv2.resize(depth(s,Image.open(n+'.png'),518,518),(1254,1254),interpolation=cv2.INTER_CUBIC))
print('dL',flush=True)
