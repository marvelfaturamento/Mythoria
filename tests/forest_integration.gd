extends SceneTree
func _initialize():
	call_deferred("run")
func run():
	var game = load("res://vale.tscn").instantiate()
	root.add_child(game)
	await process_frame
	assert(game.forest != null,"A floresta precisa estar instalada e importada")
	var spawn: Vector3 = game.spawn_point
	assert(is_finite(spawn.y) and spawn.y>0)
	assert(game.forest.node.get_node_or_null("Player")==null)
	assert(game.forest.node.get_node_or_null("Sky3D")==null)
	assert(game.mobs.size()==5)
	game.select(root.get_node("RaceDB").order.find("corvo"))
	game.play()
	await physics_frame
	assert(game.hero.uses_shared_gait)
	assert(game.hero.position.distance_to(spawn)<1.0)
	for m in game.mobs:
		assert(absf(m.home.y-game.land_height(m.home.x,m.home.z))<0.1)
	game.move_hero(0.016)
	assert(game.hero.position.distance_to(spawn)<1.0)
	assert(game.locomotion_clip(5.7,1,0)==&"Run")
	print("Floresta: spawn ",spawn,"; 5 inimigos no terreno; Corvino e controles OK")
	game.free()
	quit()
