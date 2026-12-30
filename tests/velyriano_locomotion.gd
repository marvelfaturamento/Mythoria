extends SceneTree
const Model=preload("res://scripts/characters/character_model.gd")
func _initialize()->void:call_deferred("run")
func run()->void:
	var model:=Model.new();root.add_child(model)
	assert(model.setup("velyriano","F"))
	var rig:=model.skeleton
	var mesh:=model.model_mesh
	var skin:=mesh.skin
	var clearance:=rig.get_node_or_null("HandHipClearance")
	assert(clearance!=null)
	var binds:Array[int]=[]
	for i in skin.get_bind_count():
		var bone:=skin.get_bind_bone(i)
		if bone<0:bone=rig.find_bone(skin.get_bind_name(i))
		binds.append(bone)
	var probes:Array=[]
	var a:=mesh.mesh.surface_get_arrays(0)
	var verts:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
	var ids:PackedInt32Array=a[Mesh.ARRAY_BONES]
	var ws:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS]
	var slots:=int(ids.size()/verts.size())
	var back_count:=0
	for i in verts.size():
		var p:=verts[i]
		if absf(p.x)<0.072 and p.y>1.34 and p.y<1.46:
			var total:=0.0
			for k in slots:
				var name:=rig.get_bone_name(binds[ids[i*slots+k]])
				if "Arm" in name or "Shoulder" in name or "Hand" in name:total+=ws[i*slots+k]
			assert(total<0.001)
			back_count+=1
		if p.y>model.model_height*0.11:continue
		# All real hoof vertices, with their original skin influences.
		var influences:Array=[]
		for k in slots:
			var w:=ws[i*slots+k]
			if w>0.00001:
				var bind:=ids[i*slots+k]
				influences.append([bind,skin.get_bind_pose(bind)*p,w])
		probes.append([signf(p.x),influences])
	assert(back_count>100 and probes.size()>1000)
	for state in [&"Idle",&"Walk",&"Backpedal",&"Run"]:
		var clip:Animation=model.anim.get_animation(model._names[state])
		var rotations:Dictionary={};var positions:Dictionary={}
		for t in clip.get_track_count():
			var b:=rig.find_bone(String(clip.track_get_path(t)).get_slice(":",1))
			if b<0:continue
			if clip.track_get_type(t)==Animation.TYPE_POSITION_3D:positions[b]=t
			elif clip.track_get_type(t)==Animation.TYPE_ROTATION_3D:rotations[b]=t
		var min_gap:=INF
		var max_arm_opening:=0.0
		var widest_after:=0.0
		for frame in 32:
			var poses:Array[Transform3D]=model._clip_pose(clip,clip.length*float(frame)/32.0,rotations,positions)
			for side in ["Left","Right"]:
				var foot:=rig.find_bone(side+"Foot")
				var toe:=rig.find_bone(side+"Toes")
				var angles:Vector3=(poses[foot].basis*rig.get_bone_global_rest(foot).basis.inverse()).get_euler()
				assert(absf(angles.y)<deg_to_rad(8.5) and absf(angles.z)<deg_to_rad(4.5))
				var toe_angles:Vector3=((poses[foot].basis.inverse()*poses[toe].basis)*rig.get_bone_rest(toe).basis.inverse()).get_euler()
				assert(absf(toe_angles.y)<0.02 and absf(toe_angles.z)<0.02 and absf(toe_angles.x)<deg_to_rad(7.5))
			var left:=INF;var right:=-INF
			for probe in probes:
				var p:=Vector3.ZERO
				for item in probe[1]:
					p+=(poses[binds[item[0]]]*item[1])*float(item[2])
				if probe[0]>0:left=minf(left,p.x)
				else:right=maxf(right,p.x)
			min_gap=minf(min_gap,left-right)
			rig.reset_bone_poses()
			for b in rig.get_bone_count():
				var parent:=rig.get_bone_parent(b)
				var local:Transform3D=poses[parent].affine_inverse()*poses[b] if parent>=0 else poses[b]
				rig.set_bone_pose_position(b,local.origin)
				rig.set_bone_pose_rotation(b,local.basis.get_rotation_quaternion())
			rig.force_update_all_bone_transforms()
			for side in ["Left","Right"]:
				var arm:=rig.find_bone(side+"UpperArm")
				var elbow:=rig.find_bone(side+"LowerArm")
				max_arm_opening=maxf(max_arm_opening,absf((poses[elbow].origin-poses[arm].origin).normalized().x))
			clearance.solve(rig)
			assert(clearance.max_penetration(rig)<0.015)
			for side in ["Left","Right"]:
				var arm:=rig.find_bone(side+"UpperArm")
				var elbow:=rig.find_bone(side+"LowerArm")
				widest_after=maxf(widest_after,absf((rig.get_bone_global_pose(elbow).origin-rig.get_bone_global_pose(arm).origin).normalized().x))
		assert(min_gap>0.015)
		assert(max_arm_opening<0.50)
		print("VELYRIANA ",state," hoof gap ",min_gap," arm lateral ",max_arm_opening," after clearance ",widest_after)
	print("VELYRIANA LOCOMOTION OK; central torso protected ",back_count)
	model.free();quit()
