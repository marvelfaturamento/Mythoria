extends SceneTree
func _initialize():
	call_deferred("run")
func run():
	var game = load("res://vale.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var index = root.get_node("RaceDB").order.find("humano")
	assert(index==12)
	if not root.get_node("RaceDB").model_exists("humano","F"):
		print("Instale a humana para executar o teste de integração.")
		game.free()
		quit()
		return
	game.sex = "F" if root.get_node("RaceDB").model_exists("humano","M") else "M"
	game.select(index)
	assert(game.race==index and game.sex=="F")
	assert(game.hero.uses_custom_art and game.hero.uses_shared_gait and not game.hero.uses_native_pack)
	assert(game.sex_buttons[0].disabled == not root.get_node("RaceDB").model_exists("humano","M"))
	assert(not game.sex_buttons[1].disabled)
	assert(not game.entry.disabled and game.choices.size()==root.get_node("RaceDB").order.size())
	for state in ["Idle","Walk","Run","Backpedal","TurnLeft","TurnRight","Jump","Fall","RangedIdle","MagicIdle","Parry","Block","shared/Dance"]:
		game.hero.play(StringName(state),0.0)
		assert(game.hero.current==StringName(state),state)
		game.hero.anim.advance(0.05)
	# The avatar uses the common Corvino retargeted gameplay library.
	var corrected: Animation = game.hero.anim.get_animation("Idle")
	var gameplay: Animation = game.hero.anim.get_animation("corvino_gameplay/Idle")
	assert(gameplay.length>0.0 and corrected.length>0.0)
	# Compare the unmodified clip against the calibrated resting stance.
	var sk = game.hero.skeleton
	game.hero.anim.play("Idle",0.0)
	game.hero.anim.advance(0.0)
	sk.force_update_all_bone_transforms()
	var old_span: float = absf(sk.get_bone_global_pose(sk.find_bone("LeftHand")).origin.x-sk.get_bone_global_pose(sk.find_bone("RightHand")).origin.x)
	game.hero.play(&"Idle",0.0)
	game.hero.anim.advance(0.0)
	sk.force_update_all_bone_transforms()
	var new_span: float = absf(sk.get_bone_global_pose(sk.find_bone("LeftHand")).origin.x-sk.get_bone_global_pose(sk.find_bone("RightHand")).origin.x)
	print("Arm stance: ",old_span," -> ",new_span)
	assert(new_span < old_span)
	# Check the entire walk cycle, not just a single keyframe.
	game.hero.anim.stop()
	game.hero.current = &""
	game.hero.play(&"Walk",0.0)
	game.hero.anim.advance(0.0)
	for sample in range(24):
		game.hero.anim.seek(game.hero.anim.current_animation_length*sample/24.0,true)
		game.hero.anim.advance(0.0)
		sk.force_update_all_bone_transforms()
		var left_foot: Vector3 = sk.get_bone_global_pose(sk.find_bone("LeftFoot")).origin
		var right_foot: Vector3 = sk.get_bone_global_pose(sk.find_bone("RightFoot")).origin
		var gap: float = left_foot.x-right_foot.x
		assert(gap > 0.14 and gap < 0.24, "Largura da passada: "+str(gap))
	if game.hero.uses_female_motion:
		for clip in ["Run","Jump","Fall","Land"]:
			assert(String(game.hero._names[StringName(clip)]).begins_with("female_gameplay/"))
	else:
		game.hero.anim.stop()
		game.hero.current = &""
		game.hero.play(&"Jump",0.0)
		game.hero.anim.advance(0.0)
		# Gameplay switches to the airborne pose at 0.28 s, played at 1.25x.
		game.hero.anim.seek(0.28*1.25,true)
		game.hero.anim.advance(0.0)
		sk.force_update_all_bone_transforms()
		for side in ["Left","Right"]:
			var hip: Vector3 = sk.get_bone_global_pose(sk.find_bone(side+"UpperLeg")).origin
			var knee: Vector3 = sk.get_bone_global_pose(sk.find_bone(side+"LowerLeg")).origin
			assert(knee.y > hip.y-(0.12 if side=="Left" else 0.28) and knee.z > hip.z+0.34)
		game.hero.anim.stop()
		game.hero.current = &""
		game.hero.play(&"Fall",0.0)
		game.hero.anim.advance(0.0)
		sk.force_update_all_bone_transforms()
		for side in ["Left","Right"]:
			var thigh: Vector3 = sk.get_bone_global_pose(sk.find_bone(side+"UpperLeg")).origin
			var knee: Vector3 = sk.get_bone_global_pose(sk.find_bone(side+"LowerLeg")).origin
			assert(knee.z > thigh.z+0.10 and absf(knee.x-thigh.x)<0.10)

	assert(game.hero.body_shape_index >= 0 and not game.body_button.disabled)
	game.toggle_body_config()
	assert(is_instance_valid(game.body_panel))
	game.hero.set_glutes(0.8)
	assert(is_equal_approx(game.hero.model_mesh.get_blend_shape_value(game.hero.body_shape_index),0.8))
	game.close_body_config()
	game.hero.play(&"Idle",0.0)
	game.hero.anim.advance(0.0)
	for i in 30: game.hero._update_floor_contact(0.016)
	print("Idle sole residual: ",game.hero._foot_height())
	assert(absf(game.hero._foot_height())<0.025)
	game.hero.play(&"shared/Dance",0.0)
	game.hero.anim.advance(0.0)
	for phase in [0.0,0.25,0.5,0.75]:
		game.hero.anim.seek(phase*game.hero.anim.current_animation_length,true)
		for i in 25: game.hero._update_floor_contact(0.016)
		assert(absf(game.hero._foot_height())<0.035)
	game.play()
	assert(not game.menu and game.hero.uses_custom_art)
	await process_frame
	print("HUMAN_INTEGRATION_OK")
	game.free()
	quit()
