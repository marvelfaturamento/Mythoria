"""Cauda propria, com seis ossos, pintada com a pelagem da arte de costas."""
import numpy as np,cv2
from mathutils import Vector
def textura(c,n,sex):
    im=cv2.imread(f'q/{n}_M_c_2x.png').astype('f4'); fr=cv2.imread(f'q/{n}_M_f_2x.png').astype('f4'); m=lambda I,b:I[b[1]:b[3],b[0]:b[2]]
    def tile(p,w,h): p=np.hstack([p,p[:,::-1]]); p=np.vstack([p,p[::-1]]); k=int(np.ceil(h/p.shape[0])); return cv2.resize(np.vstack([p]*k)[:h],(w,h),interpolation=cv2.INTER_CUBIC)
    W,H=512,1024; a=tile(m(im,c['pelo']),W,H); a/=np.maximum(cv2.GaussianBlur(a,(0,0),90),8); base=np.median(m(im,c['pelo']).reshape(-1,3),0); a=a*base
    if 'ponta' in c:
        b=tile(m(fr,c['ponta']),W,H); b=b/np.maximum(cv2.GaussianBlur(b,(0,0),90),8)*np.median(m(fr,c['ponta']).reshape(-1,3),0) if not isinstance(c['ponta'],float) else a*c['ponta']
        v=np.linspace(0,1,H)[:,None]+.05*np.sin(np.arange(W)/W*2*np.pi*9)[None]*(.6+.4*np.sin(np.arange(W)/W*2*np.pi*4))[None]; t=np.clip((v-c.get('onde',.70))/.07,0,1)[...,None]; a=a*(1-t)+b*t
    if 'escura' in c: v=np.linspace(0,1,H)[:,None,None]; t=np.clip((v-.72)/.2,0,1); a=a*(1-t*(1-c['escura']))
    cv2.imwrite(f'out/{n}_{sex}_cauda.png',a.clip(0,255).astype('u1')[::-1]); return f'out/{n}_{sex}_cauda.png'
def add(bpy,ob,ao,c,n,sex,Ht,material):
    me=ob.data; V=np.array([v.co[:] for v in me.vertices]); ar=ao.data; hip=ar.bones['LeftUpperLeg'].head_local; z0=hip.z+c.get('sobe',.035)*Ht; near=V[(abs(V[:,0])<.02*Ht)&(abs(V[:,2]-z0)<.012*Ht)]; y0=near[:,1].max()-c['raio'][0]*Ht*.55
    L=c['comp']*Ht; S,U=44,18; ang=np.radians(np.interp(np.linspace(0,1,S),np.linspace(0,1,len(c['curva'])),c['curva'])); st=L/(S-1); P=[np.array([0,y0,z0])]
    for a in ang[1:]: P.append(P[-1]+st*np.array([0,np.cos(a),np.sin(a)]))
    P=np.array(P); t=np.linspace(0,1,S); R=np.interp(t,np.linspace(0,1,len(c['raio'])),c['raio'])*Ht; R=np.convolve(np.pad(R,3,mode='edge'),np.ones(7)/7,'valid'); R[-1]=R[-1]*.15; co=[];uv=[];rng=np.random.default_rng(3); ph=rng.random(U)*6.28
    for i in range(S):
        T=P[min(i+1,S-1)]-P[max(i-1,0)]; T/=np.linalg.norm(T); B=np.cross([1,0,0],T)
        for j in range(U+1):
            h=j%U; a=2*np.pi*h/U; tuf=1+c.get('tufo',0)*(.5+.5*np.sin(t[i]*c.get('mechas',38)+ph[h]))*np.clip(t[i]*4,0,1); co.append(P[i]+R[i]*tuf*(np.cos(a)*np.array([1,0,0])+np.sin(a)*B)); uv.append((j/U,t[i]))
    F=[]
    for i in range(S-1):
        for j in range(U): a=i*(U+1)+j; b=a+1; d=a+U+1; F+= [(a,b,d+1),(a,d+1,d)]
    co=np.array(co); vol=sum(np.dot(co[a]-P[0],np.cross(co[b]-P[0],co[d]-P[0])) for a,b,d in F)
    if vol<0: F=[f[::-1] for f in F]
    tm=bpy.data.meshes.new('Cauda'); tm.from_pydata(co.tolist(),[],F); tm.polygons.foreach_set('use_smooth',[True]*len(F)); l=tm.uv_layers.new(name='UVMap'); q=np.array([uv[v] for f in F for v in f],'f4'); l.data.foreach_set('uv',q.ravel()); tm.update(); to=bpy.data.objects.new('Cauda',tm); bpy.context.collection.objects.link(to); tm.materials.append(material('Cauda',textura(c,n,sex)))
    bpy.ops.object.select_all(action='DESELECT'); bpy.context.view_layer.objects.active=ao; bpy.ops.object.mode_set(mode='EDIT'); k=np.linspace(0,S-1,7).astype(int); prev='Hips'
    for b in range(6): e=ar.edit_bones.new(f'Tail.00{b+1}'); e.head=P[k[b]]; e.tail=P[k[b+1]]; e.parent=ar.edit_bones[prev]; prev=e.name
    bpy.ops.object.mode_set(mode='OBJECT'); g=[to.vertex_groups.new(name=f'Tail.00{b+1}') for b in range(6)]; gh=to.vertex_groups.new(name='Hips')
    for i in range(S):
        f=i/(S-1)*6-.5; a=int(np.floor(f)); w=f-a; ids=list(range(i*(U+1),(i+1)*(U+1)))
        for b,x in((a,1-w),(a+1,w)):
            if x>0: (gh if b<0 else g[min(b,5)]).add(ids,float(x),'ADD')
    to.select_set(True); ob.select_set(True); bpy.context.view_layer.objects.active=ob; bpy.ops.object.join()
