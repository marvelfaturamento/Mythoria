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
	assert(game.hero.uses_custom_art and game.hero.uses_shared_gait and game.hero.uses_native_pack)
	assert(game.sex_buttons[0].disabled == not root.get_node("RaceDB").model_exists("humano","M"))
	assert(not game.sex_buttons[1].disabled)
	assert(not game.entry.disabled and game.choices.size()==13)
	for state in ["Idle","Walk","Run","Backpedal","TurnLeft","TurnRight","Jump","Fall","RangedIdle","MagicIdle","Parry","Block","shared/Dance"]:
		game.hero.play(StringName(state),0.0)
		assert(game.hero.current==StringName(state),state)
		game.hero.anim.advance(0.05)
	# Verify corrected native rotations survive the gameplay alias.
	var corrected: Animation = game.hero.anim.get_animation("Idle")
	var gameplay: Animation = game.hero.anim.get_animation("gameplay/Idle")
	for i in corrected.get_track_count():
		if corrected.track_get_type(i)==Animation.TYPE_ROTATION_3D:
			for k in corrected.track_get_key_count(i):
				assert(corrected.track_get_key_value(i,k).is_equal_approx(gameplay.track_get_key_value(i,k)))
	game.play()
	assert(not game.menu and game.hero.uses_custom_art)
	await process_frame
	print("HUMAN_INTEGRATION_OK")
	game.free()
	quit()
