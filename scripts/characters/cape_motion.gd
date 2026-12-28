extends MeshInstance3D
## The attachment is real skinning to the upper chest. Geometry is authored
## in bind space, so the top remains fixed even between animation/render ticks.
## Only the free lower rows respond to smoothed horizontal travel.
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
var flow:=0.0
var sway:=0.0
var rest_profile:=PackedFloat32Array()
var rest_centers:=PackedVector3Array()
var bind_index:=-1
var hip_bind:=-1
var flexible_elf:=false
var rest_to_mesh:=Transform3D.IDENTITY
var last_flow:=-1.0
var last_sway:=-1.0
var obstacles:Dictionary={}
var obstacle_signature:=""
var anchor_local:=Vector3.ZERO
var anchor_ready:=false
var pinned_rows:=PackedVector3Array()
var length_ratio:=0.54
const ROWS:=18
const COLS:=13
const PIN_ROWS:=4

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
	last_flow=-1.0;last_sway=-1.0
	_rebuild(0.0)

func _process(dt:float)->void:
	if not is_instance_valid(rig) or not is_visible_in_tree():return
	_rebuild(dt)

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

func _rebuild(dt:float)->void:
	if not is_instance_valid(rig) or bind_index<0:return
	var world:=rig.global_position
	var velocity:=Vector3.ZERO
	if initialized and dt>0.0:velocity=(world-last_world)/dt
	last_world=world;initialized=true
	# Ignore jumps, ground bumps and stand animation entirely. There is no
	# vertical drive and no spring/oscillator; the cloth settles monotonically.
	var local_v:=rig.global_basis.inverse()*Vector3(velocity.x,0,velocity.z)
	var target_flow:=clampf(maxf(0.0,-local_v.dot(back))*(0.013 if flexible_elf else 0.022),0.0,(0.052 if flexible_elf else 0.085))
	var target_sway:=clampf(-local_v.x*0.010,-height*0.025,height*0.025)
	var response:=1.0-exp(-maxf(dt,0.0)*5.0)
	flow=lerpf(flow,target_flow,response)
	sway=lerpf(sway,target_sway,response)
	if absf(flow)<0.00005:flow=0.0
	if absf(sway)<0.00005:sway=0.0
	if rest_profile.size()!=ROWS:_build_rest_profile()
	if absf(flow-last_flow)<0.00005 and absf(sway-last_sway)<0.00005 and mesh:return
	last_flow=flow;last_sway=sway
	var chest_rest:=rig.get_bone_global_rest(chest)
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in ROWS:
		var t:=float(row)/(ROWS-1)
		var free:=smoothstep(float(PIN_ROWS-1)/(ROWS-1),1.0,t)
		var center:=rest_centers[row]
		center+=back*(rest_profile[row]-center.dot(back)+height*flow*free)
		for column in COLS:
			var u:=float(column)/(COLS-1)*2.0-1.0
			var fold:=(1.0+cos(u*PI*2.0))*height*0.007*t
			var p:=center+Vector3.RIGHT*(u*width*(0.80+t*0.30)+sway*free)+back*fold
			p.y+=height*0.012*t*u*u
			if length_ratio<0.35:p.y+=height*0.065*t*t*(1.0-u*u)
			if row<2 and pinned_rows.size()==2*COLS:p=chest_rest*pinned_rows[row*COLS+column]
			var hip_mix:=smoothstep(0.27,0.80,t)*0.72 if flexible_elf and hip_bind>=0 else 0.0
			st.set_bones(PackedInt32Array([bind_index,maxi(0,hip_bind),0,0]))
			st.set_weights(PackedFloat32Array([1.0-hip_mix,hip_mix,0,0]))
			st.set_uv(Vector2((u+1.0)*0.5,t))
			var tint:=col.lightened(0.12) if row==0 else (col.darkened(0.20) if row==1 or column in [0,COLS-1] or row==ROWS-1 else col)
			st.set_color(tint)
			st.add_vertex(rest_to_mesh*p)
	for row in ROWS-1:
		for column in COLS-1:
			var i:=row*COLS+column
			for index in [i,i+COLS,i+1,i+1,i+COLS,i+COLS+1]:st.add_index(index)
	st.generate_normals();st.generate_tangents();st.set_material(mat)
	mesh=st.commit()
