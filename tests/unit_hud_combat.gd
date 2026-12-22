extends SceneTree
func _initialize(): call_deferred("run")
func run():
	var game=load("res://vale.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.select(root.get_node("RaceDB").order.find("corvo"))
	game.selected_class=0
	game.play()
	game.set_process(false)
	game.inventory_save_path=""
	game.equipped_items.clear()
	assert(game.mp==0 and game.resource_name()=="Raiva")
	assert(game.player_frame.portrait.texture!=null)
	assert(game.life.tooltip_text.contains("120 / 120") and game.mana.tooltip_text.begins_with("Raiva:"))
	assert(game.cast_progress.size.x<220 and game.cast_progress.size.y<=5)
	var m=game.mobs[0]
	m.hp=240
	m.node.position=game.hero.position+Vector3(0,0,-2)
	for other in game.mobs:
		if other!=m: other.node.position=game.hero.position+Vector3(0,0,-70)
	game.combat_target=m
	game.selected_target=m
	game.update_hud()
	assert(game.target_frame.visible and game.target_frame.portrait.texture!=null)
	game.basic_attack()
	assert(m.hp==240 and game.mp==0)
	await create_timer(0.32).timeout
	assert(m.hp<240 and game.mp==12)
	game.receive_enemy_attack(7,99)
	assert(game.mp==17)
	game.mp=50
	game.melee_cd=0
	m.node.position=game.hero.position+Vector3(0,0,-8)
	game.cast(1)
	var before: int=m.hp
	await create_timer(0.65).timeout
	assert(m.hp<before and game.mp==32)
	game.selected_class=2
	game.mp=100
	game.melee_cd=0
	before=m.hp
	game.basic_attack()
	await create_timer(0.32).timeout
	assert(m.hp==before and game.attack_range()==3.35)
	game.selected_class=3
	assert(game.attack_range()==3.35)
	game.equipped_items["Arma à distância"]={"name":"Arco","slot":"Arma à distância","class":3,"kind":"equip","power":1,"icon_key":"bow"}
	assert(game.attack_range()==18.0)
	game.melee_cd=0
	game.basic_attack()
	await create_timer(0.65).timeout
	assert(m.hp<before)
	game.mining_materials.clear()
	assert(game.herb_nodes[0].marker.texture!=null)
	game.close_items()
	print("UNIT_HUD_COMBAT_OK")
	game.free()
	quit()
