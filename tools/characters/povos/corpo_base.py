"""Poe um corpo bom do jogo em T e mede frente e costas (mapas de altura)."""
import bpy,sys,numpy as np
from mathutils import Matrix,Vector
F='/home/claude/full/assets/characters/'
for tag,f in [('F','humano/humano_F_rigged.glb'),('M','orc/orc_M_rigged.glb')]:
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=F+f)
    arm=[o for o in bpy.data.objects if o.type=='ARMATURE'][0]; ob=max([o for o in bpy.data.objects if o.type=='MESH'],key=lambda o:len(o.data.vertices))
    me=ob.data; me.calc_loop_triangles(); V=np.array([ob.matrix_world@v.co for v in me.vertices]); T=np.array([t.vertices[:] for t in me.loop_triangles]); names=[g.name for g in ob.vertex_groups]; W=np.zeros((len(V),len(names)),'f4')
    for v in me.vertices:
        for g in v.groups: W[v.index,g.group]=g.weight
    W/=np.maximum(W.sum(1,keepdims=True),1e-6); B=arm.data.bones; head={b.name:np.array(arm.matrix_world@b.head_local) for b in B}; G={b.name:np.eye(4) for b in B}
    def rot(a,b,p):
        q=Vector(a).rotation_difference(Vector(b)).to_matrix().to_4x4(); m=Matrix.Translation(Vector(p))@q@Matrix.Translation(-Vector(p)); return np.array(m)
    def kids(n): return [n]+[c for b in B[n].children for c in kids(b.name)]
    for s,sg in (('Left',1),('Right',-1)):
        for a,b in (('UpperArm','LowerArm'),('LowerArm','Hand')):
            p=head[s+a]; d=head[s+b]-p; R=rot(d,(sg*np.linalg.norm(d),0,0),p)
            for k in kids(s+a): G[k]=R@G[k]; head[k]=(R@np.append(head[k],1))[:3]
        k=s+'Hand'; c=[x for x in kids(k) if x!=k]
    H=np.c_[V,np.ones(len(V))]; out=np.zeros_like(H)
    for i,n in enumerate(names):
        if n in G: out+=W[:,[i]]*(H@G[n].T)
    P=out[:,:3]; S=500; lo=np.array([-1.3,-.05]); w,h=int(2.6*S),int(2.4*S); zf=np.full((h,w),np.inf,'f4'); zb=np.full((h,w),-np.inf,'f4')
    # desenha pontos densos: cada triangulo amostrado
    rng=np.random.default_rng(0); a,b,c=P[T[:,0]],P[T[:,1]],P[T[:,2]]; ar=np.linalg.norm(np.cross(b-a,c-a),axis=1); n=np.clip((ar*S*S*3).astype(int)+2,2,4000); idx=np.repeat(np.arange(len(T)),n); u=rng.random((len(idx),2)); sw=u.sum(1)>1; u[sw]=1-u[sw]; q=a[idx]+(b-a)[idx]*u[:,[0]]+(c-a)[idx]*u[:,[1]]
    x=((q[:,0]-lo[0])*S).astype(int).clip(0,w-1); y=(h-1-((q[:,2]-lo[1])*S).astype(int)).clip(0,h-1); np.minimum.at(zf,(y,x),q[:,1]); np.maximum.at(zb,(y,x),q[:,1])
    np.savez_compressed(f'base_{tag}.npz',zf=zf,zb=zb,S=S,lo=lo,P=P.astype('f4'),W=W,names=names,joints=np.array([head[n] for n in head]),jn=list(head),top=P[:,2].max()); print(tag,P.min(0),P.max(0),{k:v.round(2).tolist() for k,v in head.items() if k in('LeftUpperArm','LeftLowerArm','LeftHand','Head','Hips','LeftUpperLeg','LeftLowerLeg','LeftFoot','Neck')})
    import cv2; m=np.isfinite(zf); cv2.imwrite(f'base_{tag}.png',np.hstack([np.where(m,np.clip((.3-zf)*420,0,255),0),np.where(m,np.clip((zb+.3)*420,0,255),0)]).astype('u1'))
