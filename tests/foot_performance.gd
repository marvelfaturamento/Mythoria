extends SceneTree
func _initialize(): call_deferred("run")

# Compare the packed projection against the original exact weighted skinning.
func original_height(hero) -> float:
	var transforms: Array[Transform3D]=[]
	var sk: Skeleton3D=hero.skeleton
	sk.force_update_all_bone_transforms()
	for bind in hero.contact_binds:
		transforms.append(sk.get_bone_global_pose(bind[0])*bind[1] if bind[0]>=0 else Transform3D.IDENTITY)
	var relative: Transform3D=hero.global_transform.affine_inverse()*sk.global_transform
	var low:=INF
	for sample in hero.foot_samples:
		var pos:=Vector3.ZERO
		for influence in sample[1]:
			pos+=(transforms[influence[0]]*sample[0])*float(influence[1])
		low=minf(low,(relative*pos).y)
	return low

func run():
	var game=load("res://vale.tscn").instantiate()
	root.add_child(game)
	var db=root.get_node("RaceDB")
	game.sex="F"
	if not db.model_exists("elfa_noturna","F"):
		print("Install the elf asset to test foot projection.")
		game.free()
		quit()
		return
	game.select(db.order.find("elfa_noturna"))
	var hero=game.hero
	assert(hero.foot_samples.size()>0)
	for state in [&"Idle",&"Run",&"shared/Dance",&"Jump"]:
		hero.play(state,0)
		hero.anim.advance(0)
		for i in 20:
			hero.anim.seek(i*hero.anim.current_animation_length/20.0,true)
			hero.anim.advance(0)
			assert(absf(original_height(hero)-hero._foot_height())<0.0002)
	var start=Time.get_ticks_usec()
	for i in 1000: hero._foot_height()
	print("FOOT_PERF_US_PER_CALL ",(Time.get_ticks_usec()-start)/1000.0," SAMPLES ",hero.foot_samples.size())
	game.play()
	for action in game.SOCIAL_ACTIONS:
		if hero.has_clip(StringName("shared/"+action[1])):
			assert(hero._names.has(StringName("shared/"+action[1])))
	game.toggle_performance()
	assert(is_instance_valid(game.performance_label))
	game._tick_performance(0.6)
	assert("FPS" in game.performance_label.text)
	game.toggle_performance()
	assert(game.performance_label==null)
	print("FOOT_PERFORMANCE_OK")
	game.free()
	quit()
