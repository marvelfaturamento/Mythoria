extends SceneTree
const Model=preload("res://scripts/characters/character_model.gd")
func _initialize()->void:call_deferred("run")
# Explicitly evaluate animation keys to avoid a crossfade/seek returning
# the same pose while the headless scene has not advanced a frame.
func sample_pose(model, state: StringName, phase: float) -> void:
	var rig:Skeleton3D=model.skeleton
	var clip:Animation=model.anim.get_animation(model._names[state])
	rig.reset_bone_poses()
	for t in clip.get_track_count():
		var b:=rig.find_bone(String(clip.track_get_path(t)).get_slice(":",1))
		if b<0:continue
		var time:=phase*clip.length
		match clip.track_get_type(t):
			Animation.TYPE_ROTATION_3D:rig.set_bone_pose_rotation(b,clip.rotation_track_interpolate(t,time))
			Animation.TYPE_POSITION_3D:rig.set_bone_pose_position(b,clip.position_track_interpolate(t,time))
			Animation.TYPE_SCALE_3D:rig.set_bone_pose_scale(b,clip.scale_track_interpolate(t,time))
	rig.force_update_all_bone_transforms()

func run()->void:
	var model:=Model.new()
	root.add_child(model)
	assert(model.setup("minotauro","F"))
	var rig:=model.skeleton
	var mesh:=model.model_mesh
	var skin:=mesh.skin
	var bind_names:Array[String]=[]
	var bind_bones:Array[int]=[]
	for i in skin.get_bind_count():
		var b:=skin.get_bind_bone(i)
		if b<0:b=rig.find_bone(skin.get_bind_name(i))
		bind_bones.append(b)
		bind_names.append(rig.get_bone_name(b))
	var count:=0
	var worst:=0.0
	for s in mesh.mesh.get_surface_count():
		var a:=mesh.mesh.surface_get_arrays(s)
		var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
		var ids:PackedInt32Array=a[Mesh.ARRAY_BONES]
		var weights:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS]
		var slots:=int(ids.size()/v.size())
		for i in v.size():
			var p:=v[i]
			var total:=0.0
			var arms:=0.0
			for k in slots:
				var w:=weights[i*slots+k]
				total+=w
				var name:=bind_names[ids[i*slots+k]]
				if "Arm" in name or "Hand" in name or "Shoulder" in name:arms+=w
			assert(absf(total-1.0)<0.001)
			if absf(p.x)<0.130 and p.z< -0.035 and p.y>1.38 and p.y<1.63:
				worst=maxf(worst,arms)
				assert(arms<0.001)
				count+=1
	assert(count>100)
	print("PROTECTED BACK ",count," maximum arm weight ",worst)
	var poses:Array=[]
	for state in [&"Walk",&"Run"]:
		model.play(state,0.0)
		for i in 12:
			sample_pose(model,state,float(i)/12.0)
			rig.get_node("HandHipClearance").solve(rig)
			var t:Array=[]
			for b in bind_bones.size():
				var xf:=rig.get_bone_global_pose(bind_bones[b])*skin.get_bind_pose(b)
				t.append([[xf.basis.x.x,xf.basis.y.x,xf.basis.z.x,xf.origin.x],[xf.basis.x.y,xf.basis.y.y,xf.basis.z.y,xf.origin.y],[xf.basis.x.z,xf.basis.y.z,xf.basis.z.z,xf.origin.z]])
			poses.append(t)
	# Check the actual post-solver bone directions are not excessively wide.
		var l:=rig.find_bone("LeftUpperArm")
		var e:=rig.find_bone("LeftLowerArm")
		var d:Vector3=(rig.get_bone_global_pose(e).origin-rig.get_bone_global_pose(l).origin).normalized()
		assert(absf(d.x)<0.8)
	assert(poses[0]!=poses[1] and poses[12]!=poses[13])
	# Optional diagnostic dump when the test is run in a local workspace.
	var out:=FileAccess.open("user://minotauro_pelvis_poses.json",FileAccess.WRITE)
	out.store_string(JSON.stringify(poses))
	out.close()
	print("PELVIS AND BACK OK; ",poses.size()," pose samples")
	model.free()
	quit()
