"""Liga o corpo ao esqueleto do jogo, baixa os bracos para a pose de descanso e exporta GLB."""
import bpy,sys,os,math,numpy as np
from mathutils import Vector,Matrix,Quaternion
from povos import POVOS
n,sex=sys.argv[1:3]; out=sys.argv[3] if len(sys.argv)>3 else f'out/{n}_{sex}_rigged.glb'; cfg={**POVOS[n].get('geral',{}),**POVOS[n].get(sex,{})}
d=np.load(f'out/{n}_{sex}.npz'); W,T,UV,TI=d['W'],d['WT'],d['UV'],d['T']; J={k:Vector(v) for k,v in zip(d['jn'],d['jp'])}; Ht=cfg['altura']
bpy.ops.wm.read_factory_settings(use_empty=True); me=bpy.data.meshes.new('Corpo'); me.from_pydata(W.tolist(),[],T.tolist()); me.update(); ob=bpy.data.objects.new('Corpo',me); bpy.context.collection.objects.link(ob)
l=me.uv_layers.new(name='UVMap'); q=UV[TI.reshape(-1)].copy(); q[:,1]=1-q[:,1]; l.data.foreach_set('uv',q.astype('f4').ravel()); me.polygons.foreach_set('use_smooth',[True]*len(me.polygons))
ar=bpy.data.armatures.new('Rig'); ao=bpy.data.objects.new('Armature',ar); bpy.context.collection.objects.link(ao); bpy.context.view_layer.objects.active=ao; bpy.ops.object.mode_set(mode='EDIT')
par={'Spine':'Hips','Chest':'Spine','UpperChest':'Chest','Neck':'UpperChest','Head':'Neck'}; tail={'Hips':'Spine','Spine':'Chest','Chest':'UpperChest','UpperChest':'Neck','Neck':'Head','Head':'HeadEnd'}
for s in('Left','Right'): par.update({s+'Shoulder':'UpperChest',s+'UpperArm':s+'Shoulder',s+'LowerArm':s+'UpperArm',s+'Hand':s+'LowerArm',s+'UpperLeg':'Hips',s+'LowerLeg':s+'UpperLeg',s+'Foot':s+'LowerLeg',s+'Toes':s+'Foot'}); tail.update({s+'Shoulder':s+'UpperArm',s+'UpperArm':s+'LowerArm',s+'LowerArm':s+'Hand',s+'Hand':s+'HandEnd',s+'UpperLeg':s+'LowerLeg',s+'LowerLeg':s+'Foot',s+'Foot':s+'Toes',s+'Toes':s+'ToesEnd'})
order=['Hips','Spine','Chest','UpperChest','Neck','Head']+[s+b for s in('Left','Right') for b in('Shoulder','UpperArm','LowerArm','Hand')]+[s+b for s in('Left','Right') for b in('UpperLeg','LowerLeg','Foot','Toes')]
for b in order:
    e=ar.edit_bones.new(b); e.head=J[b]; e.tail=J[tail[b]]
    if b in par: e.parent=ar.edit_bones[par[b]]
bpy.ops.object.mode_set(mode='OBJECT'); ob.parent=ao
E=np.array([v.co[:] for v in me.vertices]); ix=order.index; WG=np.zeros((len(W),len(order)),'f4'); st=lambda v,a,b:(lambda q:q*q*(3-2*q))(np.clip((v-a)/(b-a),0,1)); X,Y,Z=E.T
def chain(t,names,cuts,w):
    """pesos ao longo de um eixo: cada corte e (posicao, meia largura)"""
    left=np.ones(len(t))
    for i,(c,h) in enumerate(cuts): up=st(t,c-h,c+h); WG[:,ix(names[i])]+=w*left*(1-up); left=left*up
    WG[:,ix(names[-1])]+=w*left
H=Ht; z=lambda b:J[b].z; cr=z('LeftUpperLeg')-.05*H; arms=np.zeros(len(E)); legs=np.zeros(len(E))
for s,g in(('Left',1),('Right',-1)):
    ax=X*g; sh=J[s+'UpperArm'].x*g; el=J[s+'LowerArm'].x*g; wr=J[s+'Hand'].x*g; zs=z(s+'UpperArm')
    a=st(ax+.25*np.clip(Z-zs,-.06*H,.05*H),sh-.022*H,sh+.040*H)*(ax>0)*st(Z,zs-.15*H,zs-.10*H)*(1-st(Z,zs+.075*H,zs+.105*H)*(ax<.72*wr)); cl=st(ax,.035*H,sh)*st(Z,zs-.035*H,zs+.03*H)*(1-a)*.75; arms+=a+cl; WG[:,ix(s+'Shoulder')]+=cl; chain(ax,[s+'UpperArm',s+'LowerArm',s+'Hand'],[(el,.030*H),(wr,.018*H)],a)
    kz,an=z(s+'LowerLeg'),z(s+'Foot'); lg=st(ax,-.012*H,.012*H)*(1-st(Z,cr-.005*H+.35*np.maximum(ax,0),cr+.075*H+.35*np.maximum(ax,0)))*(a<.5); lg=lg*(1-np.clip(a+cl,0,1)); legs+=lg; ty=J[s+'Toes'].y; toe=st(-Y,-ty-.012*H,-ty+.022*H)*(Z<an); WG[:,ix(s+'Toes')]+=lg*toe; chain(-Z,[s+'UpperLeg',s+'LowerLeg',s+'Foot'],[(-kz,.034*H),(-an,.022*H)],lg*(1-toe))
chain(Z,['Hips','Spine','Chest','UpperChest','Neck','Head'],[(z('Spine'),.035*H),(z('Chest'),.04*H),(z('UpperChest'),.04*H),(z('Neck'),.022*H),(z('Head'),.026*H)],np.clip(1-arms-legs,0,1))
from scipy.sparse import coo_matrix
e=np.r_[T[:,[0,1]],T[:,[1,2]],T[:,[2,0]]]; G=coo_matrix((np.ones(len(e)),(e[:,0],e[:,1])),(len(W),)*2).tocsr(); G=G+G.T; D=np.asarray(G.sum(1)).ravel()[:,None]
for _ in range(8): WG=.5*WG+.5*(G@WG)/D
WG[WG<.02]=0; o=np.argsort(-WG,1)[:,4:]; np.put_along_axis(WG,o,0,1); WG/=WG.sum(1,keepdims=True)
for g in list(ob.vertex_groups): ob.vertex_groups.remove(g)
for i,b in enumerate(order):
    g=ob.vertex_groups.new(name=b); 
    for v in np.where(WG[:,i]>0)[0]: g.add([int(v)],float(WG[v,i]),'REPLACE')
# pose de descanso do jogo: bracos ao lado do corpo, palma para a coxa
fora=math.radians(cfg.get('braco',17)); bpy.context.view_layer.objects.active=ao; bpy.ops.object.mode_set(mode='POSE'); pb=ao.pose.bones
def turn(b,q):
    p=pb[b]; bpy.context.view_layer.update(); h=p.head.copy(); p.matrix=Matrix.Translation(h)@q.to_matrix().to_4x4()@Matrix.Translation(-h)@p.matrix; bpy.context.view_layer.update()
def aim(b,d):
    bpy.context.view_layer.update(); c=(pb[b].tail-pb[b].head).normalized(); turn(b,c.rotation_difference(Vector(d).normalized()))
for s,g in(('Left',1),('Right',-1)):
    fe=math.radians(cfg.get('pernas',4.5))*g; turn(s+'UpperLeg',Quaternion((0,1,0),fe)); turn(s+'Foot',Quaternion((0,1,0),-fe))
    roll=lambda b,a:turn(b,Quaternion((pb[b].tail-pb[b].head).normalized(),math.radians(a)*g*cfg.get('giro',1)))
    turn(s+'Shoulder',Quaternion((0,1,0),math.radians(9)*g)); aim(s+'UpperArm',(g*math.sin(fora),.06,-math.cos(fora))); roll(s+'UpperArm',24); aim(s+'LowerArm',(g*math.sin(fora+.12),-.22,-math.cos(fora+.12))); roll(s+'LowerArm',28); aim(s+'Hand',(g*math.sin(fora+.02),-.20,-math.cos(fora))); roll(s+'Hand',22)
bpy.ops.object.mode_set(mode='OBJECT'); m=ob.modifiers.new('Armature','ARMATURE'); m.object=ao; m.use_deform_preserve_volume=os.environ.get('DQ','1')=='1'
c=ob.modifiers.new('Suave','CORRECTIVE_SMOOTH'); c.iterations=int(os.environ.get('CS','30')); c.factor=.5; c.use_only_smooth=False; vg=ob.vertex_groups.new(name='_ombro')
for v in range(len(E)):
    r=min((Vector(E[v])-J[s+'UpperArm']).length for s in('Left','Right')); w=max(0,min(1,1.5-r/(.085*Ht)))
    if w>0: vg.add([v],w,'REPLACE')
c.vertex_group='_ombro'
bpy.context.view_layer.update(); dg=bpy.context.evaluated_depsgraph_get(); co=np.array([v.co[:] for v in ob.evaluated_get(dg).data.vertices]); ob.modifiers.clear(); ob.vertex_groups.remove(ob.vertex_groups['_ombro']); co[:,2]-=co[:,2].min(); dz=0
me.vertices.foreach_set('co',co.astype('f4').ravel()); me.update()
bpy.context.view_layer.objects.active=ao; bpy.ops.object.mode_set(mode='POSE'); bpy.ops.pose.armature_apply(selected=False); bpy.ops.object.mode_set(mode='OBJECT'); mm=ob.modifiers.new('Armature','ARMATURE'); mm.object=ao
def material(nome,arq):
    mat=bpy.data.materials.new(nome); mat.use_nodes=True; nt=mat.node_tree; bs=nt.nodes['Principled BSDF']; im=bpy.data.images.load(os.path.abspath(arq)); tx=nt.nodes.new('ShaderNodeTexImage'); tx.image=im; nt.links.new(tx.outputs[0],bs.inputs['Base Color']); bs.inputs['Roughness'].default_value=cfg.get('aspereza',.62); bs.inputs['Metallic'].default_value=0; return mat
me.materials.append(material('Pele',f'out/{n}_{sex}.png'))
if 'cauda' in cfg: import cauda; cauda.add(bpy,ob,ao,cfg['cauda'],n,sex,Ht,material)
#; mat.use_nodes=True; nt=mat.node_tree; bs=nt.nodes['Principled BSDF']; im=bpy.data.images.load(os.path.abspath(f'out/{n}_{sex}.png')); tx=nt.nodes.new('ShaderNodeTexImage'); tx.image=im; nt.links.new(tx.outputs[0],bs.inputs['Base Color']); bs.inputs['Roughness'].default_value=cfg.get('aspereza',.62); bs.inputs['Metallic'].default_value=0; me.materials.append(mat)
bpy.ops.object.select_all(action='SELECT'); bpy.ops.export_scene.gltf(filepath=out,export_format='GLB',export_image_format='JPEG',export_jpeg_quality=92,export_animations=False,export_skins=True,export_normals=True,export_yup=True); print('ok',out,co.min(0).round(2),co.max(0).round(2),os.path.getsize(out)//1024,'KB')
