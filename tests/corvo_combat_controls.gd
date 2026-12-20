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
	for clip in ["Walk","Run","StrafeLeft","StrafeRight","DiagonalLeft","DiagonalRight","Backpedal","CombatIdle","RangedIdle","MagicIdle","Parry","Block","RangedAttack","MagicAttack"]:
		game.hero.play(StringName(clip),0.0)
		assert(game.hero.current == StringName(clip), "clip: "+clip)
		game.hero.anim.advance(0.1)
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
	assert(game.attack_range() == 18.0 and game.combat_stance() == &"RangedIdle")
	game.selected_class = 2
	assert(game.attack_range() == 16.0 and game.combat_stance() == &"MagicIdle")
	game.selected_class = 0
	game.equipped_items["Arma principal"] = {"parry":5.0}
	assert(game.defense_stats().x == 15.0)
	print("Locomoção, posturas e defesa automática: OK")
	game.free()
	quit()
