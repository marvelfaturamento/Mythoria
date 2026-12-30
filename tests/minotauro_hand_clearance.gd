extends SceneTree
const Model=preload("res://scripts/characters/character_model.gd")
var runtime_calls:=0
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
	var clearance:=rig.get_node_or_null("HandHipClearance")
	assert(clearance!=null)
	var skin:=mesh.skin
	var bind_names: Array[String]=[]
	for i in skin.get_bind_count():
		var bone:=skin.get_bind_bone(i)
		if bone<0:bone=rig.find_bone(skin.get_bind_name(i))
		bind_names.append(rig.get_bone_name(bone))
	var duplicates: Dictionary={}
	var seam_count:=0
	var thigh_count:=0
	var hand_count:=0
	for s in mesh.mesh.get_surface_count():
		var a:=mesh.mesh.surface_get_arrays(s)
		var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
		var ids:PackedInt32Array=a[Mesh.ARRAY_BONES]
		var weights:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS]
		var slots:=int(ids.size()/v.size())
		for i in v.size():
			var p:=v[i]
			var hand_weight:=0.0
			var arm_weight:=0.0
			var sig:Dictionary={}
			for k in slots:
				var w:=weights[i*slots+k]
				if w<0.00001:continue
				var b:=ids[i*slots+k]
				sig[b]=w
				var name:=bind_names[b]
				if "Hand" in name:hand_weight+=w
				if "Arm" in name or "Hand" in name or "Shoulder" in name:arm_weight+=w
			var key:=Vector3i((p*100000.0).round())
			if duplicates.has(key):
				seam_count+=1
				var old:Dictionary=duplicates[key]
				assert(old.size()==sig.size())
				for b in old:assert(absf(float(old[b])-float(sig.get(b,0.0)))<0.0001)
			else:duplicates[key]=sig
			if absf(p.x)<0.205 and p.y>0.76 and p.y<1.20:
				assert(arm_weight<0.0001)
				thigh_count+=1
			if absf(p.x)>0.28 and p.y>0.88 and p.y<1.10:
				assert(arm_weight>0.999)
				hand_count+=1
	assert(thigh_count>1000 and hand_count>100 and seam_count>100)
	print("MINOTAURO SEAMS ",seam_count," isolated body ",thigh_count," isolated hands ",hand_count)
	var worst_before:=0.0
	var worst_after:=0.0
	for clip in [&"Idle",&"Walk",&"Run",&"Backpedal",&"StrafeLeft",&"StrafeRight",&"Jump",&"Attack_Punch",&"Cast_Spell"]:
		model.play(clip,0.0)
		for j in 16:
			sample_pose(model,clip,float(j)/16.0)
			var before:float=clearance.max_penetration(rig)
			var hips:=rig.get_bone_pose_rotation(rig.find_bone("Hips"))
			var thigh:=rig.get_bone_pose_rotation(rig.find_bone("LeftUpperLeg"))
			clearance.solve(rig)
			var after:float=clearance.max_penetration(rig)
			assert(rig.get_bone_pose_rotation(rig.find_bone("Hips")).is_equal_approx(hips))
			assert(rig.get_bone_pose_rotation(rig.find_bone("LeftUpperLeg")).is_equal_approx(thigh))
			assert(after<=before+0.002)
			worst_before=maxf(worst_before,before)
			worst_after=maxf(worst_after,after)
		print("CLEARANCE ",clip," worst before/after ",worst_before," / ",worst_after)
	assert(worst_before>0.005)
	assert(worst_after<0.015)
	clearance.modification_processed.connect(func():runtime_calls+=1)
	for i in 4:await process_frame
	assert(runtime_calls>0)
	print("MINOTAURO HAND CLEARANCE OK; runtime callbacks ",runtime_calls)
	model.free()
	quit()
