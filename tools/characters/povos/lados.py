import cv2,numpy as np,onnxruntime as ort
from PIL import Image
W='/home/claude/pesos/'; o=ort.SessionOptions(); o.intra_op_num_threads=2
K=[]
import sys
TUDO={'elfa_noturna':('lado_noturno',582),'elfo_claro':('lado_claro',609),'lupareo':('lado_lupareo',625),'humano':('lado_humano',592)}
for k_,v_ in dict(felino=606,kitsune=619,vampiro=605,anao=626,golem=587,orc=600,corvo=603,velyriano=605,driade=601,dragonide=608,atlante=626).items(): TUDO[k_]=('lado_'+k_,v_)
for n in(sys.argv[1:] or TUDO):
    f,sp=TUDO[n]
    im=cv2.imread(f+'.png')
    for s,y in(('M',0),('F',sp)):
        for t,x in(('d',0),('e',627)): # d = lado direito do corpo (olha para a direita da imagem)
            a=im[y+(4 if y else 2):(min(y+627,1251) if y else sp-3),x+4:x+622]; a=cv2.copyMakeBorder(a,2,0,4,0,cv2.BORDER_REPLICATE)[:627]; a=cv2.copyMakeBorder(a,0,627-a.shape[0],0,627-a.shape[1],cv2.BORDER_REPLICATE); cv2.imwrite(f'q/{n}_{s}_{t}.png',a); K.append(f'q/{n}_{s}_{t}')
s=ort.InferenceSession(W+'isnet-general-use.onnx',o,providers=['CPUExecutionProvider'])
for n in K:
    a=np.asarray(Image.open(n+'.png').convert('RGB').resize((1024,1024),3),np.float32)/255; m=s.run(None,{s.get_inputs()[0].name:(a-.5).transpose(2,0,1)[None]})[0][0,0]; m=(m-m.min())/(m.max()-m.min()); Image.fromarray((m*255).astype('u1')).resize((1254,1254),3).save(n+'_mask.png')
open('lados.txt','w').write(' '.join(K))
