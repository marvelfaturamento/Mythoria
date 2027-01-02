"""Olhos, mascaras e pinturas de guerra dos corpos feitos pela arte.
Aproveita tools/characters/appearance.py (mesmas contas dos outros corpos)."""
import sys,json,os,numpy as np,cv2
sys.path.insert(0,os.environ.get('FERR','/home/claude/marvelfaturamento/mythoria/tools/characters'))
from scipy.ndimage import gaussian_filter,distance_transform_edt
# olho direito (x, y), olho esquerdo (x, y), meia largura e meia altura, em pixels da arte ampliada
OLHOS={'humano_M':(607,113,650,111,9,4),'velyriano_M':(623,94,659,94,9,4),'elfa_noturna_M':(621,108,660,108,9,3.6),'vampiro_M':(609,109,648,109,8,4),'elfo_claro_M':(606,113,647,113,8,3.6),'anao_M':(603,132,655,132,9,4.6),'atlante_M':(607,104,647,104,7,3.4),'driade_M':(610,134,648,134,6,3.2),'felino_M':(602,83,659,82,9,5.5),'golem_M':(609,94,650,94,6,3.2),'lupareo_M':(605,112,655,112,8,5),'dragonide_M':(601,114,654,116,6,4),
 'vampiro_F':(610,109,652,108,8,4.4),'elfo_claro_F':(607,102,648,102,8,4.2),'anao_F':(607,138,653,138,9,5),'atlante_F':(606,101,648,101,7,3.8),'orc_F':(614,106,660,106,9,4),'golem_F':(611,87,651,87,6,3.2),'kitsune_F':(602,137,655,136,9,6),'driade_F':(609,127,650,127,8,4.6),'corvo_F':(605,119,655,119,7,5),'felino_F':(600,82,655,82,9,5.5),'lupareo_F':(606,125,656,125,8,5),'dragonide_F':(602,134,655,134,7,4.5)}
if __name__=='__main__':
    import appearance as A
    from glb import Glb
    out,glbs=sys.argv[1],sys.argv[2]; path=out+'/aparencia.json'; info=json.load(open(path))
    for k in sys.argv[3:] or OLHOS:
        n,s=k.rsplit('_',1); m=json.load(open(f'out/{k}.json')); sc,cx,y1=m['sc'],m['cx'],m['y1']; X=lambda x:(x/2-cx)*sc; Y=lambda y:(y1+.5-y/2)*sc; a=OLHOS[k]; w,h=a[4]/2*sc,a[5]/2*sc; A.EYES[k]=[(0,X(a[i]),Y(a[i+1]),w*1.1,h*1.1,X(a[i]),Y(a[i+1]),h*1.15) for i in(0,2)]
        g=Glb(f'{glbs}/{n}/{k}_rigged.glb'); pr=g.j['meshes'][0]['primitives'][0]; g.F=g.F[:g.j['accessors'][pr['indices']]['count']//3]; tex=cv2.imread(f'out/{k}.png'); mk=cv2.imread(f'out/{k}_partes.png'); H,W=tex.shape[:2]; N=1024; P=g.raster(N).reshape(-1,3); ok=~np.isnan(P[:,0]); p=np.where(ok[:,None],P,9.)
        t=cv2.resize(tex,(N,N),interpolation=cv2.INTER_AREA)[...,::-1].reshape(-1,3)/255; q=cv2.resize(mk,(N,N),interpolation=cv2.INTER_AREA)[...,::-1].astype('f4'); hair,skin=(q[...,0]>128).ravel()&ok,(q[...,1]>128).ravel()&ok
        cv2.imwrite(f'{out}/{k}_mascara.png',np.dstack([np.zeros((N,N)),q[...,1],q[...,0]]).astype('u1')); f=distance_transform_edt(~ok.reshape(N,N),return_distances=False,return_indices=True); sp=lambda v:v.reshape(N,N)[f[0],f[1]]; cv2.imwrite(f'{out}/{k}_marcas.png',(np.dstack([gaussian_filter(sp(v),.5) for v in A.paint(k,p,ok)][::-1])*255).astype('u1'))
        med=lambda v:np.median(t[v],0).round(3).tolist(); info[k]=dict(arte=True,nape=med(skin),skin=med(skin),hair=med(hair) if hair.sum()>200 else [],eyes=A.eyes(k,g),cols=15,rows=11,scalp=[]); print(k,hair.sum(),skin.sum(),info[k]['skin'],flush=True); json.dump(info,open(path,'w'),separators=(',',':'))
