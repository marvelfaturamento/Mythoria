extends SceneTree
const Model := preload("res://scripts/characters/character_model.gd")

func _initialize(): call_deferred("run")

func directions(hero: Node3D, clip: Animation, time: float) -> Array[Vector3]:
	var sk: Skeleton3D = hero.skeleton
	var rotations := {}
	var positions := {}
	for t in clip.get_track_count():
		var b := sk.find_bone(String(clip.track_get_path(t)).get_slice(":",1))
		if b<0: continue
		if clip.track_get_type(t)==Animation.TYPE_ROTATION_3D: rotations[b]=t
		elif clip.track_get_type(t)==Animation.TYPE_POSITION_3D: positions[b]=t
	var poses: Array[Transform3D] = hero._clip_pose(clip,time,rotations,positions)
	var result: Array[Vector3] = []
	for side in ["Left","Right"]:
		var shoulder := sk.find_bone(side+"Shoulder")
		for pair in [["UpperArm","LowerArm"],["LowerArm","Hand"]]:
			var bone := sk.find_bone(side+pair[0])
			var child := sk.find_bone(side+pair[1])
			# Compare limb direction relative to its animated clavicle, not
			# world position or body width, which intentionally differ.
			result.append((poses[shoulder].basis.inverse()*(poses[child].origin-poses[bone].origin)).normalized())
	return result

func run():
	var male := Model.new()
	root.add_child(male)
	assert(male.setup("corvo","M"))
	for id in ["humano","elfa_noturna"]:
		if not root.get_node("RaceDB").model_exists(id,"F"): continue
		var female := Model.new()
		root.add_child(female)
		assert(female.setup(id,"F") and not female.uses_native_pack)
		assert(female.uses_female_motion)
		var largest := 0.0
		for name in ["Idle","Walk","Jog","Dance","Sword ready"]:
			var source: Animation = male.anim.get_animation(name)
			var target := Model.SHARED.retarget(name,female.skeleton,female.anim,false,true)
			assert(target!=null)
			for f in 12:
				var a := directions(male,source,source.length*f/12.0)
				var b := directions(female,target,target.length*f/12.0)
				for k in a.size(): largest=maxf(largest,rad_to_deg(a[k].angle_to(b[k])))
		print(id," max arm direction deviation from Corvino: ",largest)
		assert(largest<2.0)
		female.free()
	male.free()
	print("STANDARD_ARM_RIG_OK")
	quit()
