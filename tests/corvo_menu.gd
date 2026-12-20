extends SceneTree
func _initialize():
	call_deferred("run")
func run():
	var scene = load("res://vale.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	var index = scene.get_node("/root/RaceDB").order.find("corvo")
	scene.select(index)
	await process_frame
	assert(scene.hero.uses_marrow)
	assert(scene.animation_picker.item_count == 143)
	scene.animation_picker.item_selected.emit(1)
	await process_frame
	assert(scene.hero.current == &"shared/Walk")
	scene.play()
	await process_frame
	assert(scene.hero.uses_marrow)
	assert(not scene.menu)
	scene.animate_action(&"Cast_Spell",0.8)
	await process_frame
	assert(scene.hero.current == &"Cast_Spell")
	print("Menu e Vale: OK")
	scene.free()
	quit()
