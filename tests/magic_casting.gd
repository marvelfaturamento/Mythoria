extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	var game = load("res://vale.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.select(root.get_node("RaceDB").order.find("corvo"))
	game.selected_class = 2
	game.play()
	game.set_process(false)
	assert(not game.menu)
	var mob = game.mobs[0]
	mob.node.position = game.hero.position + Vector3(0,0,-4)
	for other in game.mobs:
		if other != mob: other.node.position = game.hero.position+Vector3(0,0,-50)
	var hp_before: int = mob.hp
	var mp_before: float = game.mp
	game.cast(0)
	assert(game.casting_slot == 0 and game.cast_panel.visible)
	assert(game.hero.current == &"shared/Magic spellcasting long" and game.cast_effort.active)
	assert(game.cast_orbs.size()==2)
	for orb in game.cast_orbs: assert(orb.name.begins_with("OrganicFlame") or orb.find_children("*","MeshInstance3D",true,false).size()>=3)
	assert(game.cast_progress.size.y<=8.0)
	assert(game.cast_ring.material_override is ShaderMaterial)
	assert(mob.hp==hp_before and game.mp==mp_before and game.cd[0]==0)
	game._tick_cast(0.5)
	assert(game.cast_remaining>0 and game.cast_progress.value>0)
	game.auto_run = true
	game._tick_cast(0.1)
	assert(game.casting_slot==-1 and not game.cast_panel.visible)
	assert(mob.hp==hp_before and game.mp==mp_before and game.cd[0]==0)
	game.auto_run = false
	game.cast(0)
	game._tick_cast(2.0)
	assert(game.casting_slot==-1 and not game.cast_panel.visible)
	assert(game.hero.current == &"MagicAttack")
	assert(mob.hp==hp_before and game.mp==mp_before-15 and game.cd[0]>0)
	# A soltura acompanha o braco: nada sai no primeiro quadro do gesto.
	assert(game.find_children("MagicProjectile*","Node3D",false,false).is_empty())
	await create_timer(0.21).timeout
	assert(game.find_children("MagicProjectile*","Node3D",false,false).size()>0)
	assert(game.find_children("ContactImpact*","Node3D",false,false).size()>0)
	await create_timer(0.20).timeout
	assert(mob.hp<hp_before)
	var previous_hp: int = mob.hp
	# Instant spell does not start a preparation timer.
	game.cast(1)
	assert(game.casting_slot==-1 and game.cd[1]>0 and mob.hp==previous_hp)
	await create_timer(0.42).timeout
	assert(mob.hp<previous_hp)
	await create_timer(1.1).timeout
	assert(game.find_children("MagicProjectile*","Node3D",false,false).is_empty())
	assert(game.find_children("MagicBurst*","Node3D",false,false).is_empty())
	print("MAGIC_CASTING_OK")
	game.free()
	quit()
