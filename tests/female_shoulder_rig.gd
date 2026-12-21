extends SceneTree
func _initialize(): call_deferred("run")
func run():
	var game=load("res://vale.tscn").instantiate()
	root.add_child(game)
	var db=root.get_node("RaceDB")
	game.sex="F"
	for id in ["elfa_noturna","humano"]:
		if not db.model_exists(id,"F"): continue
		game.select(db.order.find(id))
		var hero=game.hero
		var sk: Skeleton3D=hero.skeleton
		assert(hero.shoulder_rig_corrected)
		var original=hero._load_model(db.model_path(id,"F"))
		var old: Skeleton3D=original.find_children("*","Skeleton3D",true,false)[0]
		var old_mesh: MeshInstance3D=old.find_children("*","MeshInstance3D",true,false)[0]
		for side in ["Left","Right"]:
			for name in ["Shoulder","UpperArm","LowerArm","Hand"]:
				var bone=sk.find_bone(side+name)
				var now=sk.get_bone_global_rest(bone).origin
				var before=old.get_bone_global_rest(bone).origin
				if name in ["Shoulder","UpperArm"]:
					assert(now.y-before.y>=0.04 and now.y-before.y<=0.09)
				else: assert(now.distance_to(before)<0.0001)
				if name=="UpperArm":
					assert(absf(now.x)<absf(before.x))
					print(id," ",side," shoulder pivot ",before," -> ",now)
		# Inverse bind compensation must leave even the moved joints'
		# rest-pose mesh transform identical to the imported file.
		for i in hero.model_mesh.skin.get_bind_count():
			var bone=hero.contact_binds[i][0]
			if bone<0: continue
			var a: Transform3D=sk.get_bone_global_rest(bone)*hero.model_mesh.skin.get_bind_pose(i)
			var b: Transform3D=old.get_bone_global_rest(bone)*old_mesh.skin.get_bind_pose(i)
			assert(a.origin.distance_to(b.origin)<0.0001)
			assert(a.basis.is_equal_approx(b.basis))
		original.free()
		for state in [&"Idle",&"Run",&"Jump",&"shared/Dance",&"shared/The twist",&"shared/Arms folded"]:
			hero.play(state,0)
			hero.anim.advance(0)
			for frame in 10:
				hero.anim.seek(hero.anim.current_animation_length*frame/10.0,true)
				hero.anim.advance(0)
				for side in ["Left","Right"]:
					var bone=sk.find_bone(side+"UpperArm")
					assert(sk.get_bone_pose_position(bone).distance_to(sk.get_bone_rest(bone).origin)<0.001)
	game.sex="M"
	game.select(db.order.find("corvo"))
	assert(not game.hero.shoulder_rig_corrected)
	print("FEMALE_SHOULDER_RIG_OK")
	game.free()
	quit()
