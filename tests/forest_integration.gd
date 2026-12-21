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
	assert(game.mobs.size()>=5)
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
	# A small downward step must not trigger Fall/Land, nor repeat them.
	game.hero.position.y += 0.17
	game.grounded = true
	game.vy = 0.0
	for dt in [0.016,0.033,0.05]:
		game.move_hero(dt)
		assert(game.grounded and game.vy == 0.0)
		assert(game.hero.current not in [&"Fall",&"Land"])
	assert(absf(game.hero.position.y - game.support_height(game.hero.position,game.hero.position.y)) < 0.001)
	# Traversal on the uneven hillside: most/all ordinary steps should stay planted.
	game.auto_run = true
	for i in range(120):
		game.move_hero(0.016)
		assert(game.grounded and game.hero.current not in [&"Fall",&"Land"],"Queda indevida ao caminhar")
	game.auto_run = false
	game.velocity = Vector3.ZERO
	# A deliberate jump still produces one airborne phase and one landing.
	game.grounded = false
	game.vy = 7.0
	var land_count := 0
	for i in range(90):
		var previous: StringName = game.hero.current
		game.action_time = maxf(0.0,game.action_time-0.016)
		game.move_hero(0.016)
		if previous != &"Land" and game.hero.current == &"Land":
			land_count += 1
	assert(land_count == 1 and game.grounded, "Aterrissagens: "+str(land_count))
	print("Floresta: 120 passos sem quedas falsas; salto com uma aterrissagem; controles OK")
	game.free()
	quit()
