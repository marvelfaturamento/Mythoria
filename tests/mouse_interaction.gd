extends SceneTree
func _initialize():
	call_deferred("run")
func run():
	var game=load("res://vale.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.select(root.get_node("RaceDB").order.find("corvo"))
	game.play()
	game.inventory_save_path=""
	game.set_process(false)
	game.bag_items.clear()
	game.coins=100
	game.hero.position=game.forge_stations[0].global_position
	game.selected_class=1
	var forge: Dictionary={}
	for entry in game.interaction_npcs:
		if entry.kind=="forge":
			forge=entry
			break
	assert(not forge.is_empty())
	var npc_point: Vector3=forge.node.global_position+Vector3.UP
	game.cam.position=npc_point+Vector3(0,0.5,2.6)
	game.cam.look_at(npc_point)
	var pointer: Vector2=game.cam.unproject_position(npc_point)
	assert(game.pointer_action(pointer).get("kind")=="npc")
	assert(game.world_cursor(pointer)==Input.CURSOR_CAN_DROP)
	assert(game.interact_pointer(pointer))
	assert(game.item_mode=="dialog")
	game.open_trade("forge")
	assert(game.is_trade_open() and is_instance_valid(game.trade_bag))
	var item={"name":"Arma teste","kind":"equip","slot":"Arma principal","class":1,"power":3,"rarity":1,"price":5}
	game.merchant_buy(item,15)
	assert(game.coins==85 and game.bag_items.size()==1)
	var right := InputEventMouseButton.new()
	right.button_index=MOUSE_BUTTON_RIGHT
	right.pressed=true
	game.trade_bag.slots[0]._gui_input(right)
	assert(game.coins==90 and game.bag_items.is_empty())
	game.merchant_buy(item,15)
	game.inventory_drop(0,"",game.item_window.position+Vector2(35,35))
	assert(game.coins==80 and game.bag_items.is_empty())
	game.close_items()
	game.city_quest_stage=0
	game.update_quest_markers()
	for entry in game.quest_markers:
		if entry.kind=="guard": assert(entry.marker.text=="!")
	game.city_quest_stage=1
	game.city_quest_kills=5
	game.update_quest_markers()
	for entry in game.quest_markers:
		if entry.kind=="guard": assert(entry.marker.text=="?")
	var herb: Dictionary=game.herb_nodes[0]
	game.hero.position=herb.node.global_position+Vector3(0,0,0.6)
	game.grounded=true
	game.swimming=false
	var count:int=game.mining_materials.get("herb",0)
	game.start_gather("herb",herb)
	assert(game.gather_left>0 and game.mining_materials.get("herb",0)==count)
	game.tick_gather(2.0)
	assert(game.gather_left==0 and game.mining_materials.get("herb",0)==count+1)
	var m=game.mobs[0]
	game.hero.position=m.node.global_position+Vector3(0,0,1)
	game.damage(m,10000)
	game.open_corpse_loot(m)
	assert(game.loot_source==m and game.item_mode=="loot")
	assert(game.hero.current==&"shared/Bend and pick up")
	var remaining:int=m.loot.size()
	game.auto_run=true
	game._process(0.016)
	assert(game.loot_source==null and not is_instance_valid(game.item_window))
	assert(m.loot.size()==remaining and game.hero.anim.speed_scale>0)
	game.auto_run=false
	game.hero.position=m.node.global_position+Vector3(0,0,1)
	game.open_corpse_loot(m)
	game.take_corpse_all(m)
	assert(game.loot_source==null and m.loot.is_empty() and m.loot_gold==0)
	print("MOUSE_INTERACTION_OK")
	game.free()
	quit()
