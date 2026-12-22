extends SceneTree
func _initialize(): call_deferred("run")
func run():
	var game = load("res://vale.tscn").instantiate()
	root.add_child(game)
	await physics_frame
	assert(game.forest and game.forest.river)
	var river = game.forest.river
	assert(river.wet_cells.size()>100)
	assert(river.get_node("WaterSurface").mesh.get_surface_count()==1)
	assert(river.fish.size()==24)
	assert(not game.forest.node.get_node("Terrain3D/Water").visible)
	assert(not river.active)
	game.select(root.get_node("RaceDB").order.find("minotauro"))
	game.play()
	game.set_process(false)
	var hero = game.hero
	assert(hero.has_clip(&"shared/Swim forward") and hero.has_clip(&"shared/Tread water"))
	var bridge := game.forest.node.get_node("bridge") as Node3D
	var bridge_pos := bridge.global_position
	print("Bridge origin ",bridge_pos)
	# Find actual walkable bridge support above a submerged bed.
	var deck_found := false
	for x in range(-6,7):
		for z in range(-6,7):
			var bridge_cell := bridge_pos+Vector3(x,0.8,z)
			var deck: float = game.support_height(bridge_cell,bridge_cell.y)
			if deck>river.LEVEL+0.2 and is_finite(river.surface_at(bridge_cell)):
				hero.position = Vector3(bridge_cell.x,deck,bridge_cell.z)
				game.move_hero(0.016)
				assert(not game.swimming and game.grounded)
				deck_found = true
				break
		if deck_found: break
	assert(deck_found,"Bridge deck not found over water")
	var cell: Vector2 = river.fish[0].center
	var bed: float = game.land_height(cell.x,cell.y)
	print("River wet cells=",river.wet_cells.size()," fish=",river.fish.size()," test point=",cell," bed=",bed," surface=",river.LEVEL)
	assert(river.LEVEL>bed+1.2)
	hero.position = Vector3(cell.x,river.LEVEL+1.0,cell.y)
	game.velocity = Vector3.ZERO
	game.grounded = false
	game.vy = -2.0
	for i in range(120):
		game.move_hero(0.016)
		hero.anim.advance(0.016)
		game._update_breath(0.016)
	assert(game.swimming and not game.grounded)
	assert(hero.current==&"shared/Tread water")
	assert(not game.underwater)
	assert(game.breath_panel.visible)
	# Deepest reachable pool: swim down and consume air; then surface.
	var deep: Vector2 = cell
	for q in river.wet_cells:
		if river.depth_at(q)>river.depth_at(deep): deep=q
	var floor_y: float = game.land_height(deep.x,deep.y)
	hero.position = Vector3(deep.x,river.LEVEL-0.8,deep.y)
	for i in range(180):
		game._swim_step(hero.position,floor_y,river.LEVEL,Vector3.FORWARD,0.016,false,true)
		hero.anim.advance(0.016)
		game._update_breath(0.016)
	assert(hero.current==&"shared/Swim forward")
	assert(game.underwater and game.breath < game.BREATH_MAX)
	var old_hp: float = game.hp
	game._update_breath(31.0)
	assert(game.breath==0 and game.hp<old_hp)
	game.hp = old_hp
	for i in range(300):
		game._swim_step(hero.position,floor_y,river.LEVEL,Vector3.ZERO,0.016,true,false)
		hero.anim.advance(0.016)
		game._update_breath(0.016)
	assert(not game.underwater and game.breath>0)
	river.tick(0.2,Vector3(cell.x,river.LEVEL,cell.y))
	if river.audio:
		assert(river.audio.playing and river.audio.volume_db > -30)
		river.tick(0.2,Vector3(700,40,100))
		assert(not river.audio.playing)
	hero.position=game.spawn_point
	game.move_hero(0.016)
	assert(not game.swimming)
	game._reset_swimming()
	assert(not game.breath_panel.visible)
	print("RIVER_SWIMMING_OK")
	game.free()
	quit()
