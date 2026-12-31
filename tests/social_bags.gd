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
	game.inventory_save_path = ""
	game.bag_items.clear()
	game.bag_sizes = [16,0,0,0,0]
	game.coins = 47
	game.mining_materials["herb"] = 6
	var potion = {"name":"Poção de vida","kind":"consume","power":45,"rarity":1,"price":4}
	var sword = {"name":"Espada de Paladino","kind":"equip","slot":"Arma principal","class":1,"power":8,"rarity":2,"price":12}
	game.bag_items = [potion.duplicate(),potion.duplicate(),potion.duplicate(),sword]
	game.refresh_bags()
	assert(game.bag_used()==2)
	game.open_bag_slot(1)
	await process_frame
	var bag = game.bag_window
	assert(is_instance_valid(bag) and bag.slots.size()==16)
	assert(bag.gold_label.text=="47 gold")
	assert(bag.slots[0].icon!=null and bag.slots[1].icon!=null)
	assert(bag.slots[0].get_child(0).text=="3")
	assert(bag.material_slots[0].icon!=null and bag.material_slots[0].get_child(0).text=="6")
	for b in bag.find_children("*","Button",true,false):
		assert(not b.text.begins_with("Comprar") and not b.text.begins_with("Vender"))
	bag.search.text="espada"
	bag.apply_search("espada")
	assert(bag.slots[0].disabled and not bag.slots[1].disabled)
	bag.apply_search("")
	game.use_item(0)
	assert(game.bag_items.size()==3 and game.bag_used()==2 and game.coins==47)
	game.close_items()
	# Buying bags is available through the NPC merchant only.
	game.merchant_bag()
	assert(game.bag_sizes[1]==0)
	game.hero.position=game.merchant_stations[0].global_position
	game.open_merchant()
	assert(game.item_mode=="merchant")
	game.merchant_bag()
	assert(game.bag_sizes[1]==12 and game.coins==17)
	assert(game.bag_buttons[0].icon==game.bag_buttons[1].icon)
	assert(game.bag_status.text=="2/28   •   17 gold")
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
	await process_frame
	game.free()
	quit()
