import sys,os,numpy as np,cv2,bpy
from ver import shot
def load(f,n,s):
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=f); ob=max([o for o in bpy.data.objects if o.type=='MESH'],key=lambda o:len(o.data.vertices)); me=ob.data; me.calc_loop_triangles(); M=ob.matrix_world; P0=np.array([M@v.co for v in me.vertices]); L=np.array([t.loops[:] for t in me.loop_triangles]); vi=np.array([l.vertex_index for l in me.loops]); uv=np.array([u.uv[:] for u in me.uv_layers[0].data]); uv[:,1]=1-uv[:,1]; tex=cv2.imread(f'out/{n}_{s}.png'); mi=np.array([me.polygons[t.polygon_index].material_index for t in me.loop_triangles]); fc=f'out/{n}_{s}_cauda.png'
    if os.path.exists(fc) and mi.max()>0:
        tex=cv2.resize(tex,(2048,2048)); c=cv2.resize(cv2.imread(fc),(1024,2048)); t=np.zeros((4096,4096,3),'u1'); t[:2048,:2048]=tex; t[:2048,2048:3072]=c; tex=t; il=np.zeros(len(uv),bool); il[L[mi>0].ravel()]=True; uv=np.where(il[:,None],uv*[.25,.5]+[.5,0],uv*.5)
    return P0[vi],L.astype('i8'),uv,tex
if __name__=='__main__':
    n,s=sys.argv[1:3]; P,L,uv,tex=load(f'out/{n}_{s}_rigged.glb',n,s); h=P[:,2].max(); k=dict(S=620,scale=.66)
    a=np.hstack([shot(P,L,uv,tex,g,**k) for g in(0,40,90,180,220)]+[shot(P,L,uv,tex,40,flat=True,**k)]); z=(h*.79,h); hz=(h*.33,h*.53); b=np.hstack([shot(P,L,uv,tex,g,S=614,zoom=z,flat=f) for g,f in((0,False),(45,False),(90,False),(45,True))]+[np.vstack([shot(P[:]-[h*.20,0,0],L,uv,tex,g,S=307,zoom=hz,flat=f,scale=1) for g,f in((20,False),(90,True))])]); cv2.imwrite(f'/tmp/w_{n}_{s}.png',np.vstack([a,cv2.resize(b,(a.shape[1],int(b.shape[0]*a.shape[1]/b.shape[1])))]))
