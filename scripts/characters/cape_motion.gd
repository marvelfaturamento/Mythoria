extends MeshInstance3D
## A gola e presa de verdade ao peito: a malha e gravada no espaco de bind e
## segue o osso na GPU, sem atraso. A parte livre e um pano simulado em tres
## cordoes (esquerda, centro, direita) no espaco do mundo, com gravidade,
## arrasto do ar, vento, pulso de magia e colisao com o corpo animado e a
## armadura vestida. O resultado volta ao espaco de bind, compensando o peito.
const Shared=preload("res://scripts/characters/shared_animations.gd")
var rig:Skeleton3D
var chest:=-1
var hips:=-1
var left_knee:=-1
var right_knee:=-1
var width:=0.24
var height:=1.8
var back:=Vector3.FORWARD
var rest_center:=Vector3.ZERO
var mat:Material
var col:=Color("36424e")
var last_world:=Vector3.ZERO
var initialized:=false
var rest_profile:=PackedFloat32Array()
var rest_centers:=PackedVector3Array()
var bind_index:=-1
var hip_bind:=-1
var flexible_elf:=false
var rest_to_mesh:=Transform3D.IDENTITY
var obstacles:Dictionary={}
var obstacle_signature:=""
var anchor_local:=Vector3.ZERO
var anchor_ready:=false
var pinned_rows:=PackedVector3Array()
var length_ratio:=0.54
const ROWS:=18
const COLS:=13
const PIN_ROWS:=4
const CHAINS:=3
const CHAIN_U:=0.85
const NODES:=9
const STEP:=1.0/60.0
## Pano pesado: cai rapido, abre em torno de 30 graus na corrida e assenta sem
## oscilar. Unidades em m e s.
## A gravidade fica um pouco acima da do personagem (18), para a capa nao
## subir sozinha durante a queda.
const GRAVITY:=20.0
const AIR_DRAG:=2.0
const DAMPING:=2.6
const WIND:=0.30
const PULSE_LIMIT:=5.0
var nodes:=PackedVector3Array()
var previous:=PackedVector3Array()
var links:=PackedFloat32Array()
var spans:=PackedFloat32Array()
var capsules:Array=[]
## Relevo das costas por osso, medido no corpo e na armadura vestida.
var shells:Array=[]
var robe:MeshInstance3D
const SHELL_ALONG:=9
const SHELL_ACROSS:=9
var sim_ready:=false
var remainder:=0.0
var clock:=0.0
var impulse:=Vector3.ZERO
var body_velocity:=Vector3.ZERO
var drawn:=PackedVector3Array()

func setup(skeleton_ref:Skeleton3D,chest_bone:int,hip_bone:int,knee_l:int,knee_r:int,body_height:float,cape_width:float,back_dir:Vector3,material_ref:Material,color:Color,cape_length:float,actor:MeshInstance3D,elf:bool=false)->void:
	rig=skeleton_ref;chest=chest_bone;hips=hip_bone;left_knee=knee_l;right_knee=knee_r
	height=body_height;width=cape_width;back=back_dir;mat=material_ref;col=color;length_ratio=cape_length;flexible_elf=elf
	rest_center=rig.get_bone_global_rest(chest).origin
	skin=actor.skin
	skeleton=get_path_to(rig)
	for i in skin.get_bind_count():
		var b:=skin.get_bind_bone(i)
		if b<0:b=rig.find_bone(skin.get_bind_name(i))
		if b==chest:bind_index=i
		if b==hips:hip_bind=i
	if bind_index>=0:
		rest_to_mesh=(rig.get_bone_global_rest(chest)*skin.get_bind_pose(bind_index)).affine_inverse()
	# The geometry is not regenerated from current bone poses. GPU skinning
	# follows the upper torso on every rendered frame without a one-frame lag.
	_rebuild(0.0)

func _add_point(b:int,p:Vector3)->void:
	if b<0:return
	var local:=rig.get_bone_global_rest(b).affine_inverse()*p
	var step:=height*0.027
	var key:=Vector3i(floori(local.x/step),floori(local.y/step),floori(local.z/step))
	if not obstacles.has(b):obstacles[b]={}
	var cells:Dictionary=obstacles[b]
	# Preserve the rearmost point in each small voxel.
	if not cells.has(key) or p.dot(back)>(rig.get_bone_global_rest(b)*cells[key]).dot(back):
		cells[key]=local

func set_obstacles(actor:MeshInstance3D,holder:Node3D,data:Array)->void:
	var sigs:Array=[]
	for part in holder.get_children():
		if part!=self:sigs.append(part.get_meta("signature",""))
	sigs.sort()
	var signature:=JSON.stringify(sigs)
	if signature==obstacle_signature:return
	obstacle_signature=signature
	obstacles.clear()
	rest_profile.clear()
	robe=null
	for part in holder.get_children():
		if part.get_meta("robe_hem",false):robe=part
	var names:Dictionary={}
	for d in data:
		for i in d.vertices.size():
			var name:String=d.names[i]
			if d.has("protected") and d.protected[i]:continue
			var anatomy:=name.trim_prefix("Left").trim_prefix("Right")
			if anatomy not in ["Hips","Spine","Chest","UpperChest","Shoulder","UpperLeg","LowerLeg","Neck","Head"]:continue
			if length_ratio<0.35 and anatomy in ["UpperLeg","LowerLeg","Head"]:continue
			if not names.has(name):names[name]=Shared.target_bone(rig,name)
			var p:Vector3=d.to_rig*d.vertices[i]
			if p.y>rest_center.y+height*0.18:continue
			_add_point(names[name],p)
	# Include actual armor vertices and the bind they will follow, not a
	# guessed spine radius. Ignore hands and weapons outside the cape.
	for part in holder.get_children():
		if part==self or not part is MeshInstance3D or not part.mesh or not part.skin:continue
		if part.get_meta("slot","") not in ["Ombreiras","Peitoral","Cinto","Calças","Botas","Camisa","Tabardo"]:continue
		for s in part.mesh.get_surface_count():
			var a:Array=part.mesh.surface_get_arrays(s)
			if a[Mesh.ARRAY_BONES]==null or a[Mesh.ARRAY_WEIGHTS]==null:continue
			var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
			var joints:PackedInt32Array=a[Mesh.ARRAY_BONES]
			var weights:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS]
			var stride:=int(joints.size()/maxi(1,v.size()))
			if stride not in [4,8]:continue
			for i in v.size():
				var bind:=joints[i*stride]
				var best:=weights[i*stride]
				for k in range(1,stride):
					if weights[i*stride+k]>best:
						best=weights[i*stride+k];bind=joints[i*stride+k]
				if bind<0 or bind>=part.skin.get_bind_count():continue
				var b:int=part.skin.get_bind_bone(bind)
				if b<0:b=rig.find_bone(part.skin.get_bind_name(bind))
				if b<0:continue
				var p:Vector3=rig.get_bone_global_rest(b)*part.skin.get_bind_pose(bind)*v[i]
				_add_point(b,p)
	# Measure the upper edge against the actual trapezius. Each column
	# has its own attachment, following the contour across both shoulders.
	var neck:=Shared.target_bone(rig,"Neck")
	var rest_top:=rest_center+Vector3.UP*height*0.060
	if neck>=0:rest_top=rig.get_bone_global_rest(neck).origin-Vector3.UP*height*0.009
	if flexible_elf:
		# The actual nape is above the chest bone; the shoulders slope down.
		rest_top=rig.get_bone_global_rest(neck).origin+Vector3.UP*height*0.002
	var rest_inv:=rig.get_bone_global_rest(chest).affine_inverse()
	pinned_rows.clear()
	for row in 2:
		for column in COLS:
			var u:=float(column)/(COLS-1)*2.0-1.0
			var desired:=rest_top+Vector3.RIGHT*(u*width*0.80)-Vector3.UP*(height*(0.022*u*u+0.027*row))
			var best:=INF
			var rear:=rest_top.dot(back)+height*0.03
			for b in obstacles:
				if Shared.source_bone(rig.get_bone_name(b),rig) not in ["Chest","UpperChest","Spine","Neck","LeftShoulder","RightShoulder"]:continue
				for local in obstacles[b].values():
					var sample:Vector3=rig.get_bone_global_rest(b)*local
					var offset:=Vector2(sample.x-desired.x,sample.y-desired.y)
					var dist:=offset.length_squared()
					if sample.dot(back)<rest_center.dot(back):continue
					if dist<best-height*height*0.000025:
						best=dist;rear=sample.dot(back)
					elif absf(dist-best)<height*height*0.000025:
						rear=maxf(rear,sample.dot(back))
			if flexible_elf:
				for b in obstacles:
					for local in obstacles[b].values():
						var sample:Vector3=rig.get_bone_global_rest(b)*local
						if absf(sample.x-desired.x)<height*0.016 and absf(sample.y-desired.y)<height*0.012:rear=maxf(rear,sample.dot(back))
			desired+=back*(rear-desired.dot(back)+height*(0.0035 if flexible_elf else (0.003 if row==0 else 0.005)))
			pinned_rows.append(rest_inv*desired)
	anchor_local=pinned_rows[int(COLS/2.0)]
	anchor_ready=true
	_build_rest_profile()
	sim_ready=false
	_rebuild(0.0)

func _ready()->void:
	# Depois do AnimationPlayer e do personagem: usa a pose deste quadro.
	process_priority=100

func _process(dt:float)->void:
	if not is_instance_valid(rig) or not is_visible_in_tree():return
	_rebuild(dt)

## Rajada curta e amortecida: soltura de magia ou golpe recebido.
func gust(velocity:Vector3)->void:
	impulse=(impulse+velocity).limit_length(PULSE_LIMIT)

func _rest_point(bone:int,fallback:Vector3)->Vector3:
	return rig.get_bone_global_rest(bone).origin if bone>=0 else fallback

func _build_rest_profile()->void:
	var chest_rest:=rig.get_bone_global_rest(chest)
	var upper:=chest_rest*anchor_local if anchor_ready else rest_center+Vector3.UP*height*0.079+back*height*0.08
	var pelvis:=_rest_point(hips,upper-Vector3.UP*height*0.27)
	var knees:=(_rest_point(left_knee,pelvis-Vector3.UP*height*0.22)+_rest_point(right_knee,pelvis-Vector3.UP*height*0.22))*0.5
	rest_centers.clear();rest_profile.clear()
	for row in ROWS:
		var t:=float(row)/(ROWS-1)
		var center:=upper.lerp(pelvis,t) if length_ratio<0.35 else upper.lerp(pelvis,t).lerp(pelvis.lerp(knees,t),t)
		center.y=upper.y-height*length_ratio*t
		rest_centers.append(center)
		rest_profile.append(center.dot(back)+height*(0.012+0.019*t))
	# Static collision envelope: no discrete moving max against each animated
	# shoulder/hip point, which previously pushed the cloth up and down.
	for bone in obstacles:
		var pose:=rig.get_bone_global_rest(bone)
		for local in obstacles[bone].values():
			var p:Vector3=pose*local
			var rowf:float=(upper.y-p.y)/maxf(0.001,upper.y-rest_centers[-1].y)*float(ROWS-1)
			var center_row:=roundi(rowf)
			for row in range(maxi(2,center_row-1),mini(ROWS,center_row+2)):
				var t:=float(row)/(ROWS-1)
				if absf(p.y-rest_centers[row].y)>height*0.033:continue
				if absf(p.x-rest_centers[row].x)>width*(0.80+t*0.30)+height*0.012:continue
				rest_profile[row]=maxf(rest_profile[row],p.dot(back)+height*(0.006+0.006*t if flexible_elf else 0.006+0.006*t))
	var smooth:=rest_profile.duplicate()
	for iteration in 14:
		var next:=smooth.duplicate()
		for row in range(1,ROWS-1):
			next[row]=maxf(rest_profile[row],(smooth[row-1]+smooth[row+1])*0.5)
		smooth=next
	smooth[0]=upper.dot(back)
	if pinned_rows.size()==COLS*2:smooth[1]=(chest_rest*pinned_rows[COLS+int(COLS/2.0)]).dot(back)
	for row in range(2,4):
		smooth[row]=maxf(rest_profile[row],lerpf(smooth[1],smooth[4],float(row-1)/3.0))
	rest_profile=smooth

# Ponto da capa em repouso (espaco do esqueleto), com a dobra opcional.
func _rest_surface(t:float,u:float,fold:=true)->Vector3:
	var rowf:=clampf(t,0.0,1.0)*(ROWS-1)
	var row:=mini(int(rowf),ROWS-2)
	var f:=rowf-row
	var center:=rest_centers[row].lerp(rest_centers[row+1],f)
	center+=back*(lerpf(rest_profile[row],rest_profile[row+1],f)-center.dot(back))
	var p:=center+Vector3.RIGHT*(u*width*(0.80+t*0.30))
	if fold:p+=back*_fold(t,u)
	p.y+=height*0.012*t*u*u
	if length_ratio<0.35:p.y+=height*0.065*t*t*(1.0-u*u)
	return p

func _fold(t:float,u:float)->float:
	return (1.0+cos(u*PI*2.0))*height*0.007*t

func _node_t(i:int)->float:
	var first:=1.0/(ROWS-1)
	return lerpf(first,1.0,float(i)/(NODES-1))

# Volumes medidos nos proprios pontos do corpo e das pecas vestidas.
func _build_capsules()->void:
	capsules.clear()
	for pair in [["Chest","UpperChest"],["Spine","Chest"],["Hips","Spine"],["LeftUpperLeg","LeftLowerLeg"],["RightUpperLeg","RightLowerLeg"],["LeftLowerLeg","LeftFoot"],["RightLowerLeg","RightFoot"]]:
		var b:=Shared.target_bone(rig,pair[0])
		var e:=Shared.target_bone(rig,pair[1])
		if b<0 or e<0:continue
		var from:=rig.get_bone_global_rest(b).origin
		var to:=rig.get_bone_global_rest(e).origin
		var axis:=to-from
		if axis.length()<0.01:continue
		var distances:Array[float]=[]
		if obstacles.has(b):
			for local in obstacles[b].values():
				var p:Vector3=rig.get_bone_global_rest(b)*local
				var f:=(p-from).dot(axis)/axis.length_squared()
				if f<-0.1 or f>1.1:continue
				var offset:=p-(from+axis*clampf(f,0.0,1.0))
				if offset.dot(back)>0.0:distances.append(offset.length())
		distances.sort()
		var radius:=height*(0.045 if "LowerLeg" in pair[0] else 0.062)
		if distances.size()>=6:radius=clampf(distances[int((distances.size()-1)*0.88)],height*0.035,height*0.15)
		capsules.append([b,e,radius+height*0.010])

## Mapa de altura das costas: para cada trecho do osso, ate onde o corpo e a
## armadura chegam para tras. O pano desenhado e testado contra ele.
func _build_shells()->void:
	shells.clear()
	for pair in [["Chest","UpperChest"],["UpperChest","Neck"],["Spine","Chest"],["Hips","Spine"],["LeftUpperLeg","LeftLowerLeg"],["RightUpperLeg","RightLowerLeg"],["LeftLowerLeg","LeftFoot"],["RightLowerLeg","RightFoot"]]:
		var b:=Shared.target_bone(rig,pair[0])
		if b<0 or not obstacles.has(b):continue
		var inv:=rig.get_bone_global_rest(b).affine_inverse()
		var along:=inv.basis*Vector3.DOWN;var behind:=inv.basis*back;var across:=along.cross(behind).normalized()
		var box_lo:=Vector2(INF,INF);var box_hi:=Vector2(-INF,-INF);var pts:Array[Vector3]=[]
		for local in obstacles[b].values():
			var q:=Vector3(local.dot(across),local.dot(along),local.dot(behind));pts.append(q)
			box_lo=box_lo.min(Vector2(q.x,q.y));box_hi=box_hi.max(Vector2(q.x,q.y))
		if pts.size()<8:continue
		var size:=(box_hi-box_lo).max(Vector2.ONE*0.01)
		var rear:=PackedFloat32Array();rear.resize(SHELL_ALONG*SHELL_ACROSS);rear.fill(-INF)
		for q in pts:
			var cell:=(Vector2(q.x,q.y)-box_lo)/size*Vector2(SHELL_ACROSS-1,SHELL_ALONG-1)
			for dx in 2:
				for dy in 2:
					var k:=mini(int(cell.y)+dy,SHELL_ALONG-1)*SHELL_ACROSS+mini(int(cell.x)+dx,SHELL_ACROSS-1)
					rear[k]=maxf(rear[k],q.z)
		shells.append({"bone":b,"across":across,"along":along,"behind":behind,"lo":box_lo,"size":size,"rear":rear})

## Empurra para tras qualquer ponto que entrou no corpo na pose deste quadro.
func _clear_body(p:Vector3,poses:Array)->Vector3:
	var margin:=height*0.008
	for i in shells.size():
		var shell:Dictionary=shells[i];var q:Vector3=poses[i][0]*p
		var cell:Vector2=(Vector2(q.dot(shell.across),q.dot(shell.along))-shell.lo)/shell.size
		if cell.x<0.0 or cell.x>1.0 or cell.y<0.0 or cell.y>1.0:continue
		var depth:=q.dot(shell.behind);cell*=Vector2(SHELL_ACROSS-1,SHELL_ALONG-1)
		var x:=mini(int(cell.x),SHELL_ACROSS-2);var y:=mini(int(cell.y),SHELL_ALONG-2);var f:=cell-Vector2(x,y);var g:PackedFloat32Array=shell.rear
		var a:=g[y*SHELL_ACROSS+x];var b:=g[y*SHELL_ACROSS+x+1];var c:=g[(y+1)*SHELL_ACROSS+x];var d:=g[(y+1)*SHELL_ACROSS+x+1]
		if not is_finite(a+b+c+d):continue
		var rear:=lerpf(lerpf(a,b,f.x),lerpf(c,d,f.x),f.y)+margin
		if depth<rear and depth>rear-height*0.16:p+=poses[i][1]*(rear-depth)
	return p

## Canela que sobe para tras na corrida: o pano repousa sobre ela e cai dali.
func _over_shins(p:Vector3,shins:Array,behind:Vector3,across:Vector3)->Vector3:
	for shin in shins:
		var a:Vector3=shin[0];var b:Vector3=shin[1];var r:float=shin[2]
		if b.dot(behind)<a.dot(behind):continue
		var span:=a.y-b.y;var f:=clampf((a.y-p.y)/span,0.0,1.0) if absf(span)>0.01 else 1.0
		if p.y>maxf(a.y,b.y)+r:continue
		var on:=a.lerp(b,f);var side:=absf((p-on).dot(across))/(r*1.5)
		if side>=1.0:continue
		var need:=on.dot(behind)+r*sqrt(1.0-side*side)
		# Abaixo da canela o pano volta aos poucos para a vertical.
		need-=maxf(0.0,minf(a.y,b.y)-r-p.y)*0.25
		var gap:=need-p.dot(behind)
		if gap>0.0:p+=behind*minf(gap,height*0.30)
	return p

func _pose_point(p:Vector3)->Vector3:
	return rig.global_transform*(rig.get_bone_global_pose(chest)*(rig.get_bone_global_rest(chest).affine_inverse()*p))

func _reset_sim()->void:
	nodes.resize(CHAINS*NODES);previous.resize(CHAINS*NODES)
	links.resize(CHAINS*NODES);spans.resize(NODES)
	var unit:=rig.global_transform.basis.get_scale().x
	for c in CHAINS:
		var u:=(c-1)*CHAIN_U
		for i in NODES:
			var k:=c*NODES+i
			var p:=_rest_surface(_node_t(i),u,false)
			nodes[k]=_pose_point(p);previous[k]=nodes[k]
			links[k]=0.0 if i==0 else p.distance_to(_rest_surface(_node_t(i-1),u,false))*unit
	for i in NODES:
		spans[i]=_rest_surface(_node_t(i),0.0,false).distance_to(_rest_surface(_node_t(i),CHAIN_U,false))*unit
	impulse=Vector3.ZERO;remainder=0.0;body_velocity=Vector3.ZERO
	sim_ready=true
	# Entra ja assentada: nada de cair ou abrir quando a peca e equipada.
	for i in 90:_simulate(_collision_shapes(),0.0)

func _collision_shapes()->Array:
	var shapes:Array=[]
	var unit:=rig.global_transform.basis.get_scale().x
	for item in capsules:
		shapes.append([rig.global_transform*rig.get_bone_global_pose(item[0]).origin,rig.global_transform*rig.get_bone_global_pose(item[1]).origin,float(item[2])*unit])
	return shapes

func _simulate(shapes:Array,wind_scale:=1.0)->void:
	var behind:=(rig.global_transform.basis*back).normalized()
	var floor_y:=rig.global_position.y+height*0.015
	var breeze:=Vector3(sin(clock*0.63)+0.45*sin(clock*1.71+0.8),0.0,cos(clock*0.47+1.1))*WIND*wind_scale
	var keep:=exp(-DAMPING*STEP)
	for c in CHAINS:
		var u:=(c-1)*CHAIN_U
		for i in NODES:
			var k:=c*NODES+i
			var t:=float(i)/(NODES-1)
			if i==0:
				previous[k]=nodes[k]
				nodes[k]=_pose_point(_rest_surface(_node_t(0),u,false))
				continue
			var velocity:=(nodes[k]-previous[k])/STEP
			var force:=Vector3.DOWN*GRAVITY-velocity*Vector3(AIR_DRAG,AIR_DRAG*0.5,AIR_DRAG)+(breeze*(0.4+0.6*sin(clock*1.3+c*0.9+t*2.4))+impulse*3.2)*t
			previous[k]=nodes[k]
			# O atrito interno acalma o balanco em relacao ao corpo; so o ar
			# puxa a capa para tras na corrida.
			nodes[k]+=(body_velocity+(velocity-body_velocity)*keep)*STEP+force*STEP*STEP
	impulse*=exp(-STEP*7.0)
	for pass_index in 4:
		for c in CHAINS:
			for i in range(1,NODES):
				var k:=c*NODES+i
				var d:=nodes[k]-nodes[k-1]
				var length:=d.length()
				if length<0.00001:continue
				var fix:=d*(1.0-links[k]/length)
				# O trecho junto da gola guia o restante; so ele cede menos.
				if i==1:nodes[k]-=fix
				else:
					nodes[k]-=fix*0.62
					nodes[k-1]+=fix*0.38
		for i in range(1,NODES):
			for side in [0,2]:
				var k:int=side*NODES+i
				var m:=NODES+i
				var d:=nodes[k]-nodes[m]
				var length:=d.length()
				if length<0.00001:continue
				var fix:=d*(1.0-spans[i]/length)*0.5
				nodes[k]-=fix;nodes[m]+=fix
		for k in nodes.size():
			if k%NODES==0:continue
			var p:=nodes[k]
			for shape in shapes:
				var near:=Geometry3D.get_closest_point_to_segment(p,shape[0],shape[1])
				var offset:=p-near
				var distance:=offset.length()
				if distance>=shape[2] and offset.dot(behind)>-shape[2]*0.5:continue
				if distance>shape[2]*1.6:continue
				# Sempre para tras: a capa nunca atravessa para a frente.
				var lateral:=offset-behind*offset.dot(behind)
				lateral=lateral.limit_length(shape[2]*0.98)
				p=near+lateral+behind*sqrt(maxf(0.0,shape[2]*shape[2]-lateral.length_squared()))
			p.y=maxf(p.y,floor_y)
			# Contato tira velocidade em vez de quicar.
			if p!=nodes[k]:previous[k]=previous[k].lerp(p,0.35)
			nodes[k]=p

func _chain_point(c:int,x:float)->Vector3:
	var i:=clampi(int(x),0,NODES-2)
	var f:=x-i
	var k:=c*NODES
	return nodes[k+i].cubic_interpolate(nodes[k+i+1],nodes[k+maxi(0,i-1)],nodes[k+mini(NODES-1,i+2)],f)

func _rebuild(dt:float)->void:
	if not is_instance_valid(rig) or bind_index<0:return
	if rest_profile.size()!=ROWS:
		_build_rest_profile()
		sim_ready=false
	if not rig.is_inside_tree():return
	var world:=rig.global_position
	# Teleporte, renascimento ou primeira vez: recomeca assentada.
	if not sim_ready or world.distance_to(last_world)>2.5 or dt<=0.0:
		if not sim_ready:_build_capsules();_build_shells()
		_reset_sim()
	else:
		var travel:=(world-last_world)/dt
		body_velocity=body_velocity.lerp(Vector3(travel.x,travel.y*0.8,travel.z).limit_length(12.0),1.0-exp(-dt*9.0))
		var shapes:=_collision_shapes()
		remainder=minf(remainder+dt,STEP*4.0)
		while remainder>=STEP:
			remainder-=STEP
			clock+=STEP
			_simulate(shapes)
	last_world=world;initialized=true
	# A malha segue o peito na GPU; desfazer a pose do peito so na parte livre.
	var chest_rest:=rig.get_bone_global_rest(chest)
	var to_rest:=chest_rest*rig.get_bone_global_pose(chest).affine_inverse()*rig.global_transform.affine_inverse()
	var points:=PackedVector3Array();points.resize(ROWS*COLS)
	var moved:=drawn.size()!=ROWS*COLS
	for row in ROWS:
		var t:=float(row)/(ROWS-1)
		var free:=smoothstep(1.0/(ROWS-1),float(PIN_ROWS)/(ROWS-1),t)
		var x:=clampf((t-1.0/(ROWS-1))/(1.0-1.0/(ROWS-1)),0.0,1.0)*(NODES-1)
		var left:=Vector3.ZERO;var middle:=Vector3.ZERO;var right:=Vector3.ZERO;var normal:=back
		if free>0.0:
			left=to_rest*_chain_point(0,x);middle=to_rest*_chain_point(1,x);right=to_rest*_chain_point(2,x)
			var along:=to_rest*_chain_point(1,minf(NODES-1,x+0.5))-to_rest*_chain_point(1,maxf(0.0,x-0.5))
			normal=(right-left).cross(along).normalized()
			if normal.dot(back)<0.0:normal=-normal
		for column in COLS:
			var i:=row*COLS+column
			var u:=float(column)/(COLS-1)*2.0-1.0
			if row<2 and pinned_rows.size()==2*COLS:
				points[i]=chest_rest*pinned_rows[i]
			else:
				var p:=_rest_surface(t,u)
				if free>0.0:
					var v:=u/CHAIN_U
					var cloth:=left*(v*(v-1.0)*0.5)+middle*(1.0-v*v)+right*(v*(v+1.0)*0.5)
					p=p.lerp(cloth+normal*_fold(t,u),free)
				points[i]=p
			if not moved and points[i].distance_squared_to(drawn[i])>0.00000016:moved=true
	# Ultima camada: a superficie desenhada inteira contra o corpo na pose atual.
	var poses:Array=[]
	for shell in shells:
		var pose:Transform3D=chest_rest*rig.get_bone_global_pose(chest).affine_inverse()*rig.get_bone_global_pose(shell.bone)
		poses.append([pose.affine_inverse(),(pose.basis*shell.behind).normalized()])
	var shins:Array=[];var posed_chest:=chest_rest*rig.get_bone_global_pose(chest).affine_inverse()
	var shift:=posed_chest.affine_inverse()
	var heading:=back
	for item in capsules:
		if Shared.source_bone(rig.get_bone_name(item[0]),rig) not in ["LeftLowerLeg","RightLowerLeg"]:continue
		shins.append([rig.get_bone_global_pose(item[0]).origin,rig.get_bone_global_pose(item[1]).origin,float(item[2])])
	for pass_index in 2:
		if length_ratio>=0.35:
			for i in range(6*COLS,ROWS*COLS):points[i]=posed_chest*_over_shins(shift*points[i],shins,heading,heading.cross(Vector3.UP).normalized())
		for i in range(2*COLS,ROWS*COLS):points[i]=_clear_body(points[i],poses)
		if is_instance_valid(robe):
			for i in range(5*COLS,ROWS*COLS):points[i]=posed_chest*robe.outside(shift*points[i])
		if pass_index==0:
			# Suaviza o degrau que o empurrao cria, antes da checagem final.
			var soft:=points.duplicate()
			for row in range(3,ROWS-1):
				for column in COLS:
					var i:=row*COLS+column
					soft[i]=points[i].lerp((points[i-COLS]+points[i+COLS]+points[row*COLS+maxi(0,column-1)]+points[row*COLS+mini(COLS-1,column+1)])*0.25,0.5)
			points=soft
	if drawn.size()==points.size():
		moved=false
		for i in points.size():
			if points[i].distance_squared_to(drawn[i])>0.00000016:moved=true;break
	if not moved and mesh:return
	drawn=points
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in ROWS:
		var t:=float(row)/(ROWS-1)
		for column in COLS:
			var u:=float(column)/(COLS-1)*2.0-1.0
			st.set_bones(PackedInt32Array([bind_index,maxi(0,hip_bind),0,0]))
			st.set_weights(PackedFloat32Array([1.0,0,0,0]))
			st.set_uv(Vector2((u+1.0)*0.5,t));st.set_uv2(Vector2((u+1.0)*0.5,t))
			var tint:=col.lightened(0.12) if row==0 else (col.darkened(0.20) if row==1 or column in [0,COLS-1] or row==ROWS-1 else col)
			st.set_color(tint)
			st.add_vertex(rest_to_mesh*points[row*COLS+column])
	for row in ROWS-1:
		for column in COLS-1:
			var i:=row*COLS+column
			for index in [i,i+COLS,i+1,i+1,i+COLS,i+COLS+1]:st.add_index(index)
	st.generate_normals();st.generate_tangents();st.set_material(mat)
	mesh=st.commit()
