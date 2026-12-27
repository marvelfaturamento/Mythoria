extends MeshInstance3D
## Cape follows the shoulder line and a collision envelope built from the
## equipped body/plate geometry. Only a small sampled cloud is posed per tick.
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
var mount_mat:StandardMaterial3D
var col:=Color("36424e")
var last_world:=Vector3.ZERO
var initialized:=false
var flow:=0.0
var sway:=0.0
var phase:=0.0
var cloth_deflection:=PackedVector3Array()
var cloth_velocity:=PackedVector3Array()
var elapsed:=0.0
var obstacles:Dictionary={}
var obstacle_signature:=""
var previous_profile:=PackedFloat32Array()
var anchor_local:=Vector3.ZERO
var anchor_ready:=false
const ROWS:=18
const COLS:=13

func setup(skeleton_ref:Skeleton3D,chest_bone:int,hip_bone:int,knee_l:int,knee_r:int,body_height:float,cape_width:float,back_dir:Vector3,material_ref:Material,color:Color)->void:
	rig=skeleton_ref;chest=chest_bone;hips=hip_bone;left_knee=knee_l;right_knee=knee_r
	height=body_height;width=cape_width;back=back_dir;mat=material_ref;col=color
	rest_center=rig.get_bone_global_rest(chest).origin
	mount_mat=StandardMaterial3D.new()
	mount_mat.albedo_color=Color("777b79")
	mount_mat.metallic=0.48
	mount_mat.roughness=0.64
	mount_mat.cull_mode=BaseMaterial3D.CULL_DISABLED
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
	previous_profile.clear()
	var names:Dictionary={}
	for d in data:
		for i in d.vertices.size():
			var name:String=d.names[i]
			var anatomy:=name.trim_prefix("Left").trim_prefix("Right")
			if anatomy not in ["Hips","Spine","Chest","UpperChest","Shoulder","UpperLeg","LowerLeg","Neck","Head"]:continue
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
	# Anchor is measured once from the rest back and stored in upper-chest
	# bone space. It does not slide on the body as different poses change.
	var rest_top:=rest_center+Vector3.UP*height*0.079
	var rear:=rest_top.dot(back)+height*0.09
	for b in obstacles:
		var name:=Shared.source_bone(rig.get_bone_name(b),rig)
		if name not in ["Chest","UpperChest","Neck","Spine","LeftShoulder","RightShoulder"]:continue
		for local in obstacles[b].values():
			var p:Vector3=rig.get_bone_global_rest(b)*local
			if absf(p.y-rest_top.y)>height*0.028 or absf(p.x-rest_top.x)>width*0.82:continue
			rear=maxf(rear,p.dot(back))
	rest_top+=back*(rear-rest_top.dot(back)+height*0.009)
	anchor_local=rig.get_bone_global_rest(chest).affine_inverse()*rest_top
	anchor_ready=true
	_rebuild(0.0)

func _process(dt:float)->void:
	if not is_instance_valid(rig) or not is_visible_in_tree():return
	elapsed+=dt
	if elapsed<1.0/30.0:return
	var step:=minf(elapsed,0.1);elapsed=0.0
	_rebuild(step)

func _point(bone:int,fallback:Vector3)->Vector3:
	return rig.get_bone_global_pose(bone).origin if bone>=0 else fallback

func _rebuild(dt:float)->void:
	if not is_instance_valid(rig):return
	var chest_pose:=rig.get_bone_global_pose(chest)
	var upper:=_point(chest,rest_center)+Vector3.UP*height*0.079
	var top:=chest_pose*anchor_local if anchor_ready else upper+back*height*0.10
	var pelvis:=_point(hips,upper-Vector3.UP*height*0.27)
	var knees:=(_point(left_knee,pelvis-Vector3.UP*height*0.22)+_point(right_knee,pelvis-Vector3.UP*height*0.22))*0.5
	var world:=rig.global_position
	var velocity:=Vector3.ZERO
	if initialized and dt>0.0:velocity=(world-last_world)/dt
	last_world=world;initialized=true
	var local_v:=rig.global_basis.inverse()*velocity
	var speed:=Vector2(local_v.x,local_v.z).length()
	flow=lerpf(flow,clampf(speed*0.045,0.0,0.28),minf(dt*4.0,1.0))
	sway=lerpf(sway,clampf(-local_v.x*0.042,-0.16,0.16),minf(dt*4.0,1.0))
	phase+=dt*(2.4+speed*1.4)
	var centers:=PackedVector3Array()
	var profile:=PackedFloat32Array()
	for row in ROWS:
		var t:=float(row)/(ROWS-1)
		var center:Vector3
		# A continuous curve avoids a hinge at the waist.
		center=upper.lerp(pelvis,t).lerp(pelvis.lerp(knees,t),t)
		center.y=upper.y-height*0.54*t
		centers.append(center)
		profile.append(center.dot(back)+height*(0.09+0.035*t))
	# Pose the obstacle cloud once. Each point contributes to neighboring
	# rows, covering plate thickness and seams between sampled vertices.
	var mount_contact:=-INF
	for bone in obstacles:
		var pose:=rig.get_bone_global_pose(bone)
		for local in obstacles[bone].values():
			var p:Vector3=pose*local
			# Mount to the real back plate at shoulder height. Do not let a
			# protruding belt/knee or a remote shoulder spike move the top.
			if absf(p.y-upper.y)<height*0.027 and absf(p.x-upper.x)<width*0.78:
				mount_contact=maxf(mount_contact,p.dot(back))
			var rowf:float=(upper.y-p.y)/maxf(0.001,upper.y-centers[-1].y)*float(ROWS-1)
			var center_row:=roundi(rowf)
			for row in range(maxi(0,center_row-3),mini(ROWS,center_row+4)):
				var t:=float(row)/(ROWS-1)
				if absf(p.y-centers[row].y)>height*0.065:continue
				if absf(p.x-centers[row].x)>width*(0.86+t*0.38)+height*0.044:continue
				profile[row]=maxf(profile[row],p.dot(back)+height*(0.009+0.012*t))
	# Build a smooth outward envelope above the actual hard obstacles.
	# Iterative outward-only smoothing bridges gaps around belt and knees
	# without creating a zigzag profile from each individual plate.
	var smooth:=profile.duplicate()
	for iteration in 14:
		var next:=smooth.duplicate()
		for row in range(1,ROWS-1):
			next[row]=maxf(profile[row],(smooth[row-1]+smooth[row+1])*0.5)
		smooth=next
	for row in range(1,ROWS):
		smooth[row]=maxf(smooth[row],smooth[row-1]-height*0.019)
	for row in range(ROWS-2,0,-1):
		smooth[row]=maxf(smooth[row],smooth[row+1]-height*0.019)
	# Top is fixed to the bone; the lower cloth alone reacts to obstacles.
	smooth[0]=top.dot(back)
	for row in range(1,4):
		var t:=float(row)/4.0
		smooth[row]=maxf(profile[row],lerpf(smooth[0],smooth[4],smoothstep(0.0,1.0,t)))
	if previous_profile.size()==ROWS and dt>0.0:
		for row in range(1,ROWS):
			smooth[row]=maxf(profile[row],lerpf(previous_profile[row],smooth[row],minf(1.0,dt*12.0)))
	previous_profile=smooth.duplicate()
	if cloth_deflection.size()!=ROWS:
		cloth_deflection.resize(ROWS);cloth_velocity.resize(ROWS)
	for row in range(1,ROWS):
		var t:=float(row)/(ROWS-1)
		var target:=Vector3(sway*t*t, height*(flow*0.29)*t*t,0)+back*(height*flow*t*t)
		var step:=minf(dt,0.04)
		var couple:Vector3=(cloth_deflection[row-1]-cloth_deflection[row])*6.0
		cloth_velocity[row]+=(target-cloth_deflection[row])*step*38.0+couple*step-cloth_velocity[row]*step*8.5
		cloth_deflection[row]+=cloth_velocity[row]*step
		cloth_deflection[row].x=clampf(cloth_deflection[row].x,-height*0.12,height*0.12)
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var to_local:=global_transform.affine_inverse()*rig.global_transform
	for row in ROWS:
		var t:=float(row)/(ROWS-1)
		var center:=centers[row]
		center+=back*(smooth[row]-center.dot(back)+maxf(0.0,cloth_deflection[row].dot(back)))
		center.y+=maxf(0.0,cloth_deflection[row].y)
		for column in COLS:
			var u:=float(column)/(COLS-1)*2.0-1.0
			var fold:=(1.0+cos(u*PI*3.0+t*2.6))*height*0.013*t
			var flutter:=(1.0+sin(phase-t*4.0+u*2.2))*height*(0.012+flow*0.075)*t*t
			var p:=center+Vector3.RIGHT*(u*width*(0.84+t*0.31)+cloth_deflection[row].x)+back*(fold+flutter)
			p.y+=height*0.012*t*u*u
			if row==0:
				var chest_x:Vector3=chest_pose.basis*rig.get_bone_global_rest(chest).basis.inverse()*Vector3.RIGHT
				p=top+chest_x*(u*width*0.84)
			st.set_uv(Vector2((u+1.0)*0.5,t))
			# Folded reinforced top band visibly joins the cape to the back;
			# the remaining cloth has a narrow stitched border.
			var tint:=col.lightened(0.19) if row==0 else (col.darkened(0.24) if row==1 or column in [0,COLS-1] or row==ROWS-1 else col)
			st.set_color(tint)
			st.add_vertex(to_local*p)
	for row in ROWS-1:
		for column in COLS-1:
			var i:=row*COLS+column
			for index in [i,i+COLS,i+1,i+1,i+COLS,i+COLS+1]:st.add_index(index)
	st.generate_normals();st.generate_tangents();st.set_material(mat)
	var cloth:=st.commit()
	# Two short forged clips terminate the reinforced cape band. Their
	# upper ends seat into the back plate; they move with the top row.
	var mount:=SurfaceTool.new();mount.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base:=top
	for side in [-1.0,1.0]:
		var middle:Vector3=base+(chest_pose.basis*rig.get_bone_global_rest(chest).basis.inverse()*Vector3.RIGHT)*width*0.61*side
		var upper_mount:Vector3=middle+Vector3.UP*height*0.024-back*height*0.014
		var lower_mount:Vector3=middle-Vector3.UP*height*0.023+back*height*0.009
		var half:=Vector3.RIGHT*height*0.014
		for p in [upper_mount-half,lower_mount-half,upper_mount+half,upper_mount+half,lower_mount-half,lower_mount+half]:
			mount.add_vertex(to_local*p)
	mount.generate_normals();mount.set_material(mount_mat);mount.commit(cloth)
	mesh=cloth
