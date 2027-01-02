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
	if absf(m.model_height - 1.75) > 0.02 or m.skeleton.get_bone_count() != 65+6:
		push_error("Altura ou esqueleto inesperado")
		quit(1)
		return
	# 65 ossos do rig original e a cadeia de seis segmentos do tail_rig.
	assert(m.skeleton.has_node("TailMotion"))
	assert(m.uses_fox and m.uses_shared_gait)
	assert(absf(sole_height(m)) < 0.02, "Pés fora do piso na pose Idle")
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
	if not m.setup("kitsune", "F") or not m.from_art:
		push_error("Kitsune feminina sem o corpo feito da arte")
		quit(1)
		return
	m.queue_free()
	print("Kitsune masculino com biblioteca Corvino; feminina com corpo próprio.")
	quit()

# Measure actually skinned vertices, not the unanimated mesh AABB.
func sole_height(m: Node3D) -> float:
	var mesh: MeshInstance3D = m.model_mesh
	var sk: Skeleton3D = m.skeleton
	var skin: Skin = mesh.skin
	sk.force_update_all_bone_transforms()
	var transforms: Array[Transform3D] = []
	for i in skin.get_bind_count():
		var bone := sk.find_bone(skin.get_bind_name(i))
		if bone < 0: bone = skin.get_bind_bone(i)
		transforms.append(sk.get_bone_global_pose(bone)*skin.get_bind_pose(i))
	var low := INF
	for si in mesh.mesh.get_surface_count():
		var a := mesh.mesh.surface_get_arrays(si)
		var vertices: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
		var joints: PackedInt32Array = a[Mesh.ARRAY_BONES]
		if joints.is_empty(): continue
		var stride := joints.size()/vertices.size()
		for i in range(0,vertices.size(),2):
			var v := Vector3.ZERO
			for j in stride:
				var n := i*stride+j
				if weights[n]>0.0001:
					v += (transforms[joints[n]]*vertices[i])*weights[n]
			low = minf(low,m.to_local(sk.to_global(v)).y)
	return low
