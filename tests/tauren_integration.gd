extends SceneTree

func _initialize(): call_deferred("run")

func stride_width(hero,clip: Animation) -> float:
	var rots := {}
	var pos := {}
	for t in clip.get_track_count():
		var bone: int = hero.skeleton.find_bone(String(clip.track_get_path(t)).get_slice(":",1))
		if bone<0: continue
		if clip.track_get_type(t)==Animation.TYPE_ROTATION_3D: rots[bone]=t
		elif clip.track_get_type(t)==Animation.TYPE_POSITION_3D: pos[bone]=t
	var width := 0.0
	for i in range(32):
		var pose: Array = hero._clip_pose(clip,clip.length*i/32.0,rots,pos)
		var left: Vector3 = pose[hero.dance_feet[0]].origin
		var right: Vector3 = pose[hero.dance_feet[1]].origin
		width += absf(left.x-right.x)
	return width/32.0

func knee_flex(hero,clip: Animation) -> float:
	var rots := {}
	var pos := {}
	for t in clip.get_track_count():
		var bone: int=hero.skeleton.find_bone(String(clip.track_get_path(t)).get_slice(":",1))
		if bone<0: continue
		if clip.track_get_type(t)==Animation.TYPE_ROTATION_3D: rots[bone]=t
		elif clip.track_get_type(t)==Animation.TYPE_POSITION_3D: pos[bone]=t
	var minimum := 180.0
	for i in 32:
		var poses: Array=hero._clip_pose(clip,clip.length*i/32.0,rots,pos)
		for foot in hero.dance_feet:
			var knee: int=hero.skeleton.get_bone_parent(foot)
			var hip: int=hero.skeleton.get_bone_parent(knee)
			var upper: Vector3=poses[knee].origin-poses[hip].origin
			var lower: Vector3=poses[foot].origin-poses[knee].origin
			minimum=minf(minimum,rad_to_deg(upper.angle_to(lower)))
	return minimum

func run():
	var game=load("res://vale.tscn").instantiate()
	root.add_child(game)
	var db=root.get_node("RaceDB")
	if not FileAccess.file_exists("res://assets/characters/minotauro/minotauro_M_rigged.glb"):
		print("Install the custom male Minotauro GLB first.")
		game.free()
		quit()
		return
	game.sex="M"
	game.select(db.order.find("corvo"))
	var corvo=game.hero
	var normal_rate=clampf(5.7/corvo.ref_speed(&"Run"),0.65,1.65)
	corvo.play(&"Run",0.0,normal_rate)
	var corvo_rate=corvo.anim.speed_scale
	game.select(db.order.find("minotauro"))
	var hero=game.hero
	assert(hero.uses_custom_art and hero.heavy_gait and hero.uses_shared_gait)
	assert(not hero.uses_female_motion)
	assert(absf(hero.model_height-2.20)<0.02)
	assert(hero.leg_length>1.0)
	for state in ["Idle","Walk","Run"]:
		var source: Animation = hero.SHARED.retarget(hero.SHARED.ALIASES[state],hero.skeleton,hero.anim,false,false)
		hero._center_hips(source)
		var width_before := stride_width(hero,source)
		var width_after := stride_width(hero,hero.anim.get_animation(hero._names[StringName(state)]))
		print(state," foot separation before=",width_before," after=",width_after)
		assert(width_after<width_before*0.96 and width_after>width_before*0.78)
		var flex := knee_flex(hero,hero.anim.get_animation(hero._names[StringName(state)]))
		print(state," min knee flex ",flex)
		assert(flex>8.0)

	for clip in ["Idle","Walk","Run","Backpedal","Jump","Fall","Land","Attack_Punch","MagicIdle","shared/Dance"]:
		hero.play(StringName(clip),0.0)
		hero.anim.advance(0)
		assert(hero.current==StringName(clip),clip)
	hero.play(&"Run",0.0,clampf(5.7/hero.ref_speed(&"Run"),0.65,1.65))
	assert(hero.anim.speed_scale<corvo_rate and hero.anim.speed_scale>corvo_rate*0.60)
	print("Corvino rate ",corvo_rate," Tauren rate ",hero.anim.speed_scale)
	hero.play(&"Idle",0.0)
	hero.anim.advance(0.0)
	for i in 35: hero._update_floor_contact(0.016)
	assert(absf(hero._foot_height())<0.025)
	game.play()
	game.set_process(false)
	game.auto_run=true
	for i in 30: game.move_hero(0.016)
	assert(absf(game.velocity.length()-5.7)<0.02)
	print("TAUREN_INTEGRATION_OK")
	game.free()
	quit()
