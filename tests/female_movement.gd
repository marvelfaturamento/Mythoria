extends SceneTree

func _initialize(): call_deferred("run")

func run():
	var game = load("res://vale.tscn").instantiate()
	root.add_child(game)
	var db = root.get_node("RaceDB")
	assert(db.order.find("elfa_noturna")>=0)
	if not db.model_exists("elfa_noturna","F"):
		print("Install the elf asset to test the feminine motion library.")
		game.free()
		quit()
		return
	for id in ["elfa_noturna","humano","minotauro"]:
		if not db.model_exists(id,"F"): continue
		game.sex = "F"
		game.select(db.order.find(id))
		var hero = game.hero
		assert(hero.female_profile and hero.uses_female_motion and hero.uses_shared_gait,id)
		for clip in ["Run","Jump","Fall","Land"]:
			hero.play(StringName(clip),0.0)
			hero.anim.advance(0)
			assert(String(hero.anim.current_animation).begins_with("female_gameplay/"),clip)
		hero.play(&"Run",0.0)
		hero.anim.advance(0)
		assert(is_equal_approx(hero.anim.current_animation_length,2.0/3.0))
		assert(hero.anim.get_animation(hero.anim.current_animation).loop_mode==Animation.LOOP_LINEAR)
		for i in 40:
			hero.anim.seek(i/60.0,true)
			hero.anim.advance(0)
			hero._update_floor_contact(1.0/60.0)
			assert(is_finite(hero._foot_height()))
		for clip in ["Sprint","Jump forward","Run, jump, stop, run"]:
			hero.play(StringName("shared/"+clip),0)
			assert(String(hero.anim.current_animation).begins_with("female_gameplay/"),clip)
		hero.play(&"MagicIdle",0)
		assert(hero.current==&"MagicIdle")
		hero.play(&"shared/Dance",0)
		assert(hero.current==&"shared/Dance")
	game.sex="M"
	game.select(db.order.find("corvo"))
	assert(not game.hero.uses_female_motion)
	assert(game.hero._names[&"Run"]==&"gameplay/Run")
	print("FEMALE_MOVEMENT_OK")
	game.free()
	quit()
