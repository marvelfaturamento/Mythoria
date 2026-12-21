extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	var game = load("res://vale.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.select(root.get_node("RaceDB").order.find("corvo"))
	game.play()
	await process_frame
	assert(game.bag_buttons.size() == 5)
	for i in 5:
		assert(game.bag_buttons[i].text.is_empty())
		assert(game.bag_buttons[i].icon != null)
	assert(game.bag_buttons[0].icon != game.bag_buttons[1].icon)
	game.open_bag_slot(1)
	game.coins = 30
	game.buy_bag()
	assert(game.bag_sizes[1] == 12)
	assert(game.bag_buttons[0].icon == game.bag_buttons[1].icon)
	assert(game.bag_status.text == "0/28   •   0 gold")
	game.close_items()
	game.toggle_social_menu()
	assert(is_instance_valid(game.social_panel))
	game.start_social("Dance",true)
	assert(game.social_clip == &"shared/Dance")
	assert(game.hero.current == &"shared/Dance")
	assert(game.hero.anim.get_animation(game.hero.anim.current_animation).loop_mode == Animation.LOOP_LINEAR)
	game.move_hero(0.016)
	assert(game.hero.current == &"shared/Dance")
	game.animate_action(&"Jump",0.28)
	assert(game.social_clip == &"" and game.hero.current == &"Jump")
	game.action_time = 0.0
	for a in game.SOCIAL_ACTIONS:
		game.start_social(a[1],a[2])
		assert(game.hero.current == StringName("shared/"+a[1]),a[1])
		game.stop_social()
		assert(game.hero.current == &"Idle")
	assert(game.hero.setup("kitsune","M"))
	game.start_social("Dance",true)
	assert(game.hero.current == &"shared/Dance")
	game.receive_enemy_attack(10,99)
	assert(game.social_clip == &"" and game.hero.current == &"Hit_React")
	print("SOCIAL_BAGS_OK")
	game.free()
	quit()
