extends SceneTree
## godot --headless --path . --script res://tests/kitsune_integration.gd
func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var m = load("res://scripts/characters/character_model.gd").new()
	root.add_child(m)
	if not m.setup("kitsune", "M") or not m.uses_custom_art:
		push_error("Kitsune importado não foi carregado")
		quit(1)
		return
	if absf(m.model_height - 1.75) > 0.02 or m.skeleton.get_bone_count() != 65:
		push_error("Altura ou esqueleto inesperado")
		quit(1)
		return
	assert(m.uses_fox and m.uses_shared_gait)
	for state in [&"Idle", &"Walk", &"Run", &"Jump", &"Attack_Punch"]:
		assert(String(m._names[state]).begins_with("corvino_gameplay/"),state)
	for clip in ["Idle","Walk","Run","Jump","Attack_Slap","Attack_Punch","Attack_Kick","Shield_Block","Cast_Spell","Hit_React","Death"]:
		if not m.has_clip(clip):
			push_error("Animação ausente: " + clip)
			quit(1)
			return
		m.play(clip,0.0)
		m.anim.advance(0.2)
		print("OK ", clip)
	if not m.setup("kitsune", "F") or m.uses_custom_art:
		push_error("Protótipo feminino não foi preservado")
		quit(1)
		return
	m.queue_free()
	print("Kitsune masculino com biblioteca Corvino; feminino preservado.")
	quit()
