extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	var game = load("res://vale.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.select(game.get_node("/root/RaceDB").order.find("corvo"))
	game.play()
	await process_frame
	assert(game.hero.uses_reference_gait)
	for clip in ["Walk","Run","StrafeLeft","StrafeRight","TurnLeft","TurnRight","Backpedal","CombatIdle","RangedIdle","MagicIdle","Parry","Block","RangedAttack","MagicAttack"]:
		game.hero.play(StringName(clip),0.0)
		assert(game.hero.current == StringName(clip), "clip: "+clip)
		game.hero.anim.advance(0.1)
	# All original native rotation keys remain unchanged in the gameplay clips.
	for pair in [["Idle","Idle"],["Walk","Walk"],["Run","Jog"]]:
		var actual: Animation = game.hero.anim.get_animation(game.hero._names[StringName(pair[0])])
		var source: Animation = game.hero.anim.get_animation(pair[1])
		assert(actual.length == source.length)
		for t in source.get_track_count():
			if source.track_get_type(t) != Animation.TYPE_ROTATION_3D: continue
			assert(actual.track_get_key_count(t) == source.track_get_key_count(t))
			for k in source.track_get_key_count(t):
				assert(actual.track_get_key_value(t,k).is_equal_approx(source.track_get_key_value(t,k)))
	assert(not game.hero.has_clip(&"LateralRun"))
	for direction in [[0,1],[-1,0],[1,0],[-1,1],[1,1]]:
		assert(game.locomotion_clip(5.7,direction[0],direction[1]) == &"Run")
		assert(game.locomotion_clip(2.55,direction[0],direction[1]) == &"Walk")
	assert(game.locomotion_clip(3.32,0,-1) == &"Backpedal")
	var walk: Animation = game.hero.anim.get_animation(game.hero._names[&"Walk"])
	var back: Animation = game.hero.anim.get_animation(game.hero._names[&"Backpedal"])
	assert(back.length == walk.length and back.loop_mode == Animation.LOOP_LINEAR)
	for t in walk.get_track_count():
		if walk.track_get_type(t) != Animation.TYPE_ROTATION_3D: continue
		assert(walk.track_get_key_count(t) == back.track_get_key_count(t))
		for k in walk.track_get_key_count(t):
			var reverse_key := walk.track_get_key_count(t)-1-k
			assert(back.track_get_key_value(t,reverse_key).is_equal_approx(walk.track_get_key_value(t,k)))
	assert(game.turn_in_place_clip(-1) == &"TurnLeft" and game.turn_in_place_clip(1) == &"TurnRight")
	for turn in [&"TurnLeft",&"TurnRight"]:
		var turning: Animation = game.hero.anim.get_animation(game.hero._names[turn])
		assert(turning.length == walk.length and turning.loop_mode == Animation.LOOP_LINEAR)
		for t in walk.get_track_count():
			if not String(walk.track_get_path(t)).ends_with(":Hips") or walk.track_get_type(t) != Animation.TYPE_ROTATION_3D: continue
			assert(walk.track_get_key_count(t) == turning.track_get_key_count(t))
			for k in walk.track_get_key_count(t):
				assert(turning.track_get_key_value(t,k).is_equal_approx(walk.track_get_key_value(t,k)))
	game.selected_class = 0
	game.hp = 100
	game.action_time = 0
	game.receive_enemy_attack(20,0)
	assert(game.hp == 100 and game.hero.current == &"Parry")
	game.action_time = 0
	game.receive_enemy_attack(20,15)
	assert(game.hp == 88 and game.hero.current == &"Block")
	game.action_time = 0
	game.receive_enemy_attack(20,99)
	assert(game.hp == 68 and game.hero.current == &"Hit_React")
	game.selected_class = 3
	game.equipped_items["Arma à distância"]={"slot":"Arma à distância","class":3,"icon_key":"bow"}
	assert(game.attack_range() == 18.0 and game.combat_stance() == &"RangedIdle")
	game.selected_class = 2
	assert(game.attack_range() == 3.35 and game.combat_stance() == &"CombatIdle")
	game.selected_class = 0
	game.equipped_items["Arma principal"] = {"parry":5.0}
	assert(game.defense_stats().x == 15.0)
	# Kitsune must also use the approved Corvino directional behavior.
	assert(game.hero.setup("kitsune","M") and game.hero.uses_shared_gait)
	for direction in [[0,1],[-1,0],[1,0],[-1,1],[1,1]]:
		assert(game.locomotion_clip(5.7,direction[0],direction[1]) == &"Run")
		assert(game.locomotion_clip(2.55,direction[0],direction[1]) == &"Walk")
	assert(game.locomotion_clip(3.32,0,-1) == &"Backpedal")
	assert(game.turn_in_place_clip(-1) == &"TurnLeft" and game.turn_in_place_clip(1) == &"TurnRight")
	print("Locomoção, posturas e defesa automática: OK; controles Kitsune = Corvino")
	game.free()
	quit()
