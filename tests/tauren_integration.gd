extends SceneTree

func _initialize(): call_deferred("run")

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
	for clip in ["Idle","Walk","Run","Backpedal","Jump","Fall","Land","Attack_Punch","MagicIdle","shared/Dance"]:
		hero.play(StringName(clip),0.0)
		hero.anim.advance(0)
		assert(hero.current==StringName(clip),clip)
	hero.play(&"Run",0.0,clampf(5.7/hero.ref_speed(&"Run"),0.65,1.65))
	assert(hero.anim.speed_scale<corvo_rate and hero.anim.speed_scale>corvo_rate*0.80)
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
