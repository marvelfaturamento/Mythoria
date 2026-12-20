class_name CharacterModel
extends Node3D
## O mesmo modelo animado é exibido no criador e no vale.

signal clip_finished(state: StringName)

const DATABASE := preload("res://scripts/race_db.gd")
const LOOPING := ["Idle", "Walk", "Run", "Fall"]
const WANTED := [
	"Idle", "Walk", "Run", "Jump", "Fall", "Land", "Attack_Slap", "Attack_Punch",
	"Attack_Kick", "Shield_Block", "Cast_Spell", "Hit_React", "Death",
]
const SWING_DEG := {"Walk": 26.0, "Run": 48.0}

var anim: AnimationPlayer
var skeleton: Skeleton3D
var model_mesh: MeshInstance3D
var model_height := 1.8
var head_height := 1.65
var leg_length := 0.9
var current: StringName = &""
var _names: Dictionary = {}
var _scene: Node3D
var uses_custom_art := false


func setup(race_id: String, sex: String) -> bool:
	var path := DATABASE.model_path(race_id, sex)
	var instance := _load_model(path)
	if not instance and path == DATABASE.custom_model_path(race_id, sex):
		push_warning("Modelo personalizado indisponível, usando o protótipo: " + path)
		path = DATABASE.prototype_model_path(race_id, sex)
		instance = _load_model(path)
	if not instance:
		push_error("Modelo incompleto ou ausente: " + path)
		return false

	if _scene:
		_scene.free()
	_scene = instance
	current = &""
	uses_custom_art = path == DATABASE.custom_model_path(race_id, sex)
	skeleton = _scene.find_children("*", "Skeleton3D", true, false)[0]
	model_mesh = skeleton.find_children("*", "MeshInstance3D", true, false)[0]
	anim = _scene.find_children("*", "AnimationPlayer", true, false)[0]
	# A grade do Blender está na posição do rig. Os inverse binds já
	# descontam a mesma translação nos vértices. Centralizar só o rig.
	var rig := skeleton.get_parent() as Node3D
	rig.position = Vector3.ZERO
	var box := model_mesh.mesh.get_aabb()
	_scene.rotation.y = PI
	_scene.position.y = -box.position.y
	model_height = box.size.y
	head_height = skeleton.get_bone_global_rest(skeleton.find_bone("Head")).origin.y + _scene.position.y
	# A caixa estática da malha ainda fica na grade, longe do herói.
	# Inclui o volume da cauda, a corrida e a queda durante a morte.
	model_mesh.custom_aabb = AABB(Vector3(-1.0, -0.35, -1.15) * model_height,
		Vector3(2.0, 1.7, 2.3) * model_height)
	_measure_leg()
	_resolve_names()
	if uses_custom_art:
		_rebuild_gait(&"Walk", 19.0, 12.0, 15.0)
		_rebuild_gait(&"Run", 29.0, 21.0, 32.0)
	anim.animation_finished.connect(_on_finished)
	add_child(_scene)
	play(&"Idle", 0.0)
	anim.advance(0.0)
	return true


func _load_model(path: String) -> Node3D:
	var instance: Node3D
	if _import_current(path):
		var packed := ResourceLoader.load(path, "PackedScene") as PackedScene
		if packed:
			instance = packed.instantiate() as Node3D
			if not _valid(instance):
				instance.free()
				instance = null
	if not instance and FileAccess.file_exists(path):
		# O atalho do jogo também funciona sem o cache .godot do editor.
		var document := GLTFDocument.new()
		var state := GLTFState.new()
		if document.append_from_file(path, state) == OK:
			instance = document.generate_scene(state, 30.0, false, false) as Node3D
	if not _valid(instance):
		if instance:
			instance.free()
		return null
	return instance


func _import_current(path: String) -> bool:
	if not FileAccess.file_exists(path):
		return ResourceLoader.exists(path) # Projeto exportado, sem GLB solto.
	if not FileAccess.file_exists(path + ".import"):
		return false
	var import_data := ConfigFile.new()
	if import_data.load(path + ".import") != OK:
		return false
	var cache: String = import_data.get_value("remap", "path", "")
	return not cache.is_empty() and FileAccess.file_exists(cache) \
		and FileAccess.get_modified_time(cache) >= FileAccess.get_modified_time(path)


func _valid(instance: Node3D) -> bool:
	if not instance:
		return false
	var rigs := instance.find_children("*", "Skeleton3D", true, false)
	var players := instance.find_children("*", "AnimationPlayer", true, false)
	if rigs.is_empty() or players.is_empty():
		return false
	var sk := rigs[0] as Skeleton3D
	var meshes := sk.find_children("*", "MeshInstance3D", true, false)
	if meshes.is_empty() or sk.find_bone("Head") < 0 or sk.find_bone("Hips") < 0:
		return false
	var mesh := meshes[0] as MeshInstance3D
	var player := players[0] as AnimationPlayer
	return mesh.mesh != null and mesh.skin != null and player.has_animation("Idle")


func has_clip(state: StringName) -> bool:
	return _names.has(state)


func ref_speed(state: StringName) -> float:
	if not SWING_DEG.has(state) or not has_clip(state):
		return 1.0
	var seconds := anim.get_animation(_names[state]).length
	return 4.0 * leg_length * sin(deg_to_rad(SWING_DEG[state])) / seconds


func play(state: StringName, blend := 0.15, speed := 1.0, start := 0.0) -> void:
	if anim == null or not has_clip(state):
		return
	anim.speed_scale = speed * (0.78 if uses_custom_art and state == &"Run" else 1.0)
	if current == state and anim.is_playing():
		return
	current = state
	anim.play(_names[state], blend)
	if start > 0.0:
		anim.seek(start, false)


func _on_finished(anim_name: StringName) -> void:
	for key in _names:
		if _names[key] == anim_name:
			if not String(key) in LOOPING:
				current = &""
			clip_finished.emit(key)
			return


func _resolve_names() -> void:
	_names.clear()
	var available := anim.get_animation_list()
	for want in WANTED:
		for a in available:
			var s := String(a)
			if s == want or s.ends_with("__" + want) or s.ends_with("|" + want) or s.ends_with("/" + want):
				_names[StringName(want)] = a
				var clip := anim.get_animation(a)
				clip.loop_mode = Animation.LOOP_LINEAR if want in LOOPING else Animation.LOOP_NONE
				if want == "Jump":
					_jump_in_place(clip)
				break


func _jump_in_place(clip: Animation) -> void:
	# O controlador já move o herói no ar. Preserva a flexão dos joelhos
	# e a aterrissagem, evitando somar a altura do salto gravado no GLB.
	var rest_y := skeleton.get_bone_rest(skeleton.find_bone("Hips")).origin.y
	for track in clip.get_track_count():
		if clip.track_get_type(track) != Animation.TYPE_POSITION_3D:
			continue
		if not String(clip.track_get_path(track)).ends_with(":Hips"):
			continue
		for key in clip.track_get_key_count(track):
			var position_key: Vector3 = clip.track_get_key_value(track, key)
			if position_key.y > rest_y:
				position_key.y = rest_y
				clip.track_set_key_value(track, key, position_key)


func _measure_leg() -> void:
	var hip := skeleton.find_bone("UpperLeg.L")
	var toes := skeleton.find_bone("Toes.L")
	if hip >= 0 and toes >= 0:
		var a := skeleton.get_bone_global_rest(hip).origin
		var b := skeleton.get_bone_global_rest(toes).origin
		leg_length = maxf(0.3, a.y - b.y)


# Build locomotion in the imported rig's own rest axes, not the prototype's
# bone axes. The imported fox has asymmetric local shoulder orientations.
func _rebuild_gait(state: StringName, stride: float, arm_swing: float, elbow: float) -> void:
	if not has_clip(state):
		return
	var clip := anim.get_animation(_names[state])
	var duration := clip.length
	if duration <= 0.0:
		return
	for track in clip.get_track_count():
		var track_path := String(clip.track_get_path(track))
		var bone_name := track_path.get_slice(":", 1)
		var bone := skeleton.find_bone(bone_name)
		if bone < 0:
			continue
		var kind := clip.track_get_type(track)
		if kind != Animation.TYPE_ROTATION_3D and kind != Animation.TYPE_POSITION_3D:
			continue
		var rest := skeleton.get_bone_rest(bone)
		var global_rest := skeleton.get_bone_global_rest(bone)
		var axis := (global_rest.basis.inverse() * Vector3.RIGHT).normalized()
		var side := 1.0 if bone_name.ends_with(".L") else -1.0
		for k in range(clip.track_get_key_count(track)-1, -1, -1):
			clip.track_remove_key(track, k)
		for k in range(33):
			var phase := TAU * float(k) / 32.0
			var swing := sin(phase) * side
			var angle := 0.0
			if kind == Animation.TYPE_POSITION_3D:
				var pos := rest.origin
				if bone_name == "Hips":
					pos.y += (0.025 if state == &"Walk" else 0.055) * (1.0-cos(phase*2.0))
				clip.position_track_insert_key(track, duration*float(k)/32.0, pos)
				continue
			if bone_name.begins_with("UpperLeg"):
				angle = stride * swing
			elif bone_name.begins_with("LowerLeg"):
				angle = maxf(0.0, -swing) * (22.0 if state == &"Walk" else 40.0)
			elif bone_name.begins_with("UpperArm"):
				angle = -arm_swing * swing
			elif bone_name.begins_with("LowerArm"):
				angle = -elbow - 5.0 * swing
			elif bone_name.begins_with("Foot"):
				angle = -10.0 * swing
			var rotation := rest.basis.get_rotation_quaternion() * Quaternion(axis, deg_to_rad(angle))
			if bone_name.begins_with("UpperArm") or bone_name.begins_with("UpperLeg"):
				var inward_axis := (global_rest.basis.inverse() * Vector3.BACK).normalized()
				var inward := -side * (13.0 if bone_name.begins_with("UpperArm") else 4.0)
				rotation = rest.basis.get_rotation_quaternion() * Quaternion(inward_axis, deg_to_rad(inward)) * Quaternion(axis, deg_to_rad(angle))
			clip.rotation_track_insert_key(track, duration*float(k)/32.0, rotation.normalized())
