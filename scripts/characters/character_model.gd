class_name CharacterModel
extends Node3D
## O mesmo modelo animado é exibido no criador e no vale.

signal clip_finished(state: StringName)

const SHARED := preload("res://scripts/characters/shared_animations.gd")
const DATABASE := preload("res://scripts/race_db.gd")
const LOOPING := ["CombatIdle", "RangedIdle", "MagicIdle", "Backpedal", "Trot", "TrotBack", "Idle", "Walk", "Run", "Fall", "Leap", "TurnLeft", "TurnRight", "StrafeLeft", "StrafeRight", "DiagonalLeft", "DiagonalRight"]
const WANTED := [
	"Idle", "Walk", "Run", "Jump", "Fall", "Land", "Attack_Slap", "Attack_Punch",
	"Attack_Kick", "Shield_Block", "Cast_Spell", "Hit_React", "Death",
]
const SWING_DEG := {"Walk": 26.0, "Run": 48.0}
## Marchas em que o pe empurra o chao. Todas compartilham a fase da passada.
const GAITS := [&"Walk", &"Trot", &"Run", &"TurnLeft", &"TurnRight", &"StrafeLeft", &"StrafeRight", &"DiagonalLeft", &"DiagonalRight", &"Backpedal", &"TrotBack"]
## Entre a caminhada (~1,1 m/s) e a corrida (~6 m/s) da biblioteca nao havia
## passada propria: Shift, recuo e o Minotauro patinavam. Trot e a mistura das
## duas, quadro a quadro na mesma fase.
const TROT_MIXES := [0.46,0.34,0.24,0.16]
## Fase da corrida com um joelho alto e a outra perna estendida: a pose do
## salto em movimento, e a fase em que o pe da frente volta ao chao.
const LEAP_PHASE := 0.19
const LEAP_LANDING := 0.44
## Trecho da passada com o pe esquerdo carregando o peso (o direito vem meia
## volta depois). Vale para todos os corpos, pois a fase vem do Corvino; a
## altura do pe nao serve, porque muda com cascos, patas e proporcoes.
const STANCE := {&"Walk":[0.08,0.42],&"Trot":[0.04,0.20],&"Run":[0.05,0.17]}
# Sole heights measured on the retargeted Kitsune skin, in meters.
const FOX_CONTACT_OFFSETS := {"Idle": 0.062, "Walk": 0.058, "Run": 0.026, "Backpedal": 0.058, "CombatIdle": 0.078}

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
## Corpo montado pela arte aprovada (tools/characters/povos): ja nasce com as
## articulacoes medidas no desenho e nao passa pelas correcoes dos outros rigs.
var from_art := false
var uses_marrow := false
var uses_native_pack := false
var female_profile := false
var human_female := false
var elf_profile := false
var uses_female_motion := false
var heavy_gait := false
const HEAVY_GAIT_RATE := 0.64
const HEAVY_MOVE_MULTIPLIER := 0.66
const FEMALE_RUN_RATE := 0.94
var base_scene_y := 0.0
var _ground_speeds: Dictionary = {}
var dance_support := -1
var dance_anchor := Vector2.ZERO
var dance_offset := Vector2.ZERO
var dance_state: StringName = &""
var dance_phase := -1.0
var dance_feet: Array[int] = []
var dance_toes: Array[int] = []
var dance_previous: Array[Vector3] = []
var foot_samples: Array = []
var foot_sample_offsets := PackedInt32Array()
var foot_sample_binds := PackedInt32Array()
var foot_sample_vectors := PackedVector4Array()
var contact_binds: Array = []
var body_shape_index := -1
var glute_value := 0.0
var shoulder_rig_corrected := false
var original_shoulder_width := 0.0
const GROUNDED_DANCES := ["Dance","Freestyle dance","The twist","Lindy hop","Breakdance footwork","Ballet_ side arabesque_ turn step"]
const STANDING_SOCIAL := ["Arms folded","Shaking head no","Drink and take a break"]
var uses_fox := false
## Aparencia escolhida (scripts/characters/appearance.gd).
var race_key := ""
var sex_key := ""
var look: Dictionary = {}
var look_turn := 0
var uses_shared_gait := false
var uses_reference_gait: bool:
	get: return uses_fox or uses_shared_gait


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
	race_key = race_id
	sex_key = sex
	look = {}
	look_turn += 1
	current = &""
	_ground_speeds.clear()
	uses_custom_art = path == DATABASE.custom_model_path(race_id, sex)
	uses_marrow = path == SHARED.SOURCE
	uses_fox = path == "res://assets/characters/kitsune/runtime_model/kitsune_M.gltf"
	uses_shared_gait = false
	uses_native_pack = false
	uses_female_motion = false
	female_profile = sex == "F"
	human_female = female_profile and race_id == "humano" and uses_custom_art
	elf_profile = female_profile and race_id == "elfa_noturna" and uses_custom_art
	heavy_gait = race_id == "minotauro" and sex == "M" and uses_custom_art
	foot_samples.clear()
	foot_sample_offsets.clear()
	foot_sample_binds.clear()
	foot_sample_vectors.clear()
	contact_binds.clear()
	dance_feet.clear()
	dance_toes.clear()
	dance_previous.clear()
	dance_state = &""
	dance_support = -1
	dance_offset = Vector2.ZERO
	body_shape_index = -1
	glute_value = 0.0
	shoulder_rig_corrected = false
	original_shoulder_width = 0.0
	skeleton = _scene.find_children("*", "Skeleton3D", true, false)[0]
	model_mesh = skeleton.find_children("*", "MeshInstance3D", true, false)[0]
	var coat := model_mesh.mesh.surface_get_material(0)
	from_art = uses_custom_art and coat != null and coat.resource_name == "Pele"
	var players := _scene.find_children("*", "AnimationPlayer", true, false)
	if players.is_empty():
		anim = AnimationPlayer.new()
		anim.name = "AnimationPlayer"
		_scene.add_child(anim)
		anim.root_node = NodePath("..")
	else:
		anim = players[0] as AnimationPlayer
	# A grade do Blender está na posição do rig. Os inverse binds já
	# descontam a mesma translação nos vértices. Centralizar só o rig.
	var rig := skeleton.get_parent() as Node3D
	rig.position = Vector3.ZERO
	var box := model_mesh.mesh.get_aabb()
	_scene.rotation.y = PI
	# Marrow normalizes the character to 1.8 m; restore the Minotauro
	# lineage's intended 2.2 m stature without changing any movement speed.
	var size_factor := 2.20/maxf(0.01,box.size.y) if heavy_gait else 1.0
	_scene.scale *= size_factor
	_scene.position.y = -box.position.y*size_factor
	base_scene_y = _scene.position.y
	model_height = box.size.y*size_factor
	head_height = skeleton.get_bone_global_rest(skeleton.find_bone("Head")).origin.y*size_factor + _scene.position.y
	# A caixa estática da malha ainda fica na grade, longe do herói.
	# Inclui o volume da cauda, a corrida e a queda durante a morte.
	model_mesh.custom_aabb = AABB(Vector3(-1.0, -0.35, -1.15) * model_height,
		Vector3(2.0, 1.7, 2.3) * model_height)
	add_child(_scene)
	if elf_profile:
		shoulder_rig_corrected=preload("res://scripts/characters/elf_rig.gd").install(skeleton,model_mesh)
	elif female_profile and uses_custom_art and race_id=="minotauro":
		# Native female Minotauro GLB now has measured joint centers and binds.
		shoulder_rig_corrected=true
	elif female_profile and uses_custom_art and not from_art: _correct_female_shoulder_rig()
	_measure_leg()
	for side in ["Left","Right"]:
		var suffix := ".L" if side == "Left" else ".R"
		var foot := skeleton.find_bone(side+"Foot")
		var toe := skeleton.find_bone(side+"Toes")
		dance_feet.append(foot if foot>=0 else skeleton.find_bone("Foot"+suffix))
		dance_toes.append(toe if toe>=0 else skeleton.find_bone("Toes"+suffix))
	_resolve_names()
	# All custom females use the same Corvino transfer as the other races.
	# Native Marrow tracks are reserved for the reference model itself.
	uses_native_pack = uses_marrow
	if uses_native_pack:
		for source in SHARED.ALIASES.values():
			if not anim.has_animation(source):
				uses_native_pack = false
				break
	if uses_native_pack:
		_install_marrow_aliases()
		uses_shared_gait = true
	elif SHARED.compatible(skeleton):
		uses_shared_gait = _install_retargeted_gameplay()
	if uses_shared_gait:
		if female_profile:
			_calibrate_female_motion()
			_build_trot()
			uses_female_motion = _install_female_motion()
		if heavy_gait: _calibrate_heavy_stride()
		if not female_profile: _build_trot()
		if elf_profile:_stabilize_elf_locomotion()
		_build_reverse_walk()
		_build_strafe(&"TurnLeft", -1.0)
		_build_strafe(&"TurnRight", 1.0)
		if female_profile and not elf_profile: _narrow_female_locomotion_arms(0.68 if race_id in ["minotauro","velyriano"] else 1.0)
		if female_profile and race_id in ["minotauro","velyriano"] and uses_custom_art: _separate_hoof_lanes(race_id=="velyriano")
	if uses_fox and not uses_shared_gait:
		_rebuild_gait(&"Walk", 22.0, 15.0, 22.0)
		_rebuild_gait(&"Run", 33.0, 18.0, 36.0)
		_build_strafe(&"StrafeLeft", -1.0)
		_build_strafe(&"StrafeRight", 1.0)
		_build_strafe(&"DiagonalLeft", -1.0, true)
		_build_strafe(&"DiagonalRight", 1.0, true)
	if uses_fox and not uses_shared_gait:
		_build_reverse_walk()
		_build_combat_idle()
		_refine_action(&"Jump", 0.16)
		_rebuild_strike(&"Attack_Slap", 1.0)
		_rebuild_strike(&"Attack_Punch", -1.0)
		_refine_action(&"Attack_Kick", 0.10)
	if race_id=="kitsune" or _has_tail_bones():
		_setup_tail()
		if uses_fox and uses_shared_gait: _align_fox_contact()
	if not _names.has(&"Idle"):
		push_error("Rig sem animação compatível: " + path)
		_scene.free()
		_scene = null
		return false
	_prepare_foot_samples()
	if female_profile and uses_custom_art and race_id not in ["velyriano","minotauro"]: _prepare_body_shape()
	if female_profile and uses_custom_art and race_id in ["minotauro","velyriano"]:
		var clearance:=preload("res://scripts/characters/limb_clearance.gd").new()
		clearance.name="HandHipClearance"
		if clearance.install(skeleton,model_mesh,model_height):skeleton.add_child(clearance)
		else:clearance.free()
	if female_profile and uses_custom_art and race_id == "velyriano":
		var axilla := preload("res://scripts/characters/axilla_corrective.gd").new()
		axilla.name = "AxillaCorrective"
		if axilla.install(skeleton,model_mesh): skeleton.add_child(axilla)
		else: axilla.free()
	if uses_custom_art or uses_marrow: preload("res://scripts/characters/fist.gd").install(skeleton,model_mesh)
	anim.animation_finished.connect(_on_finished)
	play(&"Idle", 0.0)
	anim.advance(0.0)
	return true


# Marrow sometimes places the female clavicle pivot too low and the
# upper-arm pivot outside the deltoid. Reposition the joints in the rest
# skeleton, while updating inverse binds so the neutral mesh does not move.
func _correct_female_shoulder_rig() -> void:
	if not model_mesh.skin or not model_mesh.mesh is ArrayMesh: return
	var neck := skeleton.find_bone("Neck")
	var chest := skeleton.find_bone("UpperChest")
	if neck<0 or chest<0: return
	var old_globals: Array[Transform3D] = []
	var new_globals: Array[Transform3D] = []
	for bone in skeleton.get_bone_count():
		var rest := skeleton.get_bone_global_rest(bone)
		old_globals.append(rest)
		new_globals.append(rest)
	var center := old_globals[chest].origin
	var neck_y := old_globals[neck].origin.y
	var changed := false
	for side in ["Left","Right"]:
		var clavicle := skeleton.find_bone(side+"Shoulder")
		var arm := skeleton.find_bone(side+"UpperArm")
		if clavicle<0 or arm<0 or skeleton.get_bone_parent(arm)!=clavicle: continue
		var joint := old_globals[arm].origin
		var sign_side := signf(joint.x-center.x)
		var width := absf(joint.x-center.x)
		original_shoulder_width = maxf(original_shoulder_width,width)
		var gap := neck_y-joint.y
		# Only correct rigs with a clearly dropped shoulder; skip those
		# that already have a normal collarbone height.
		if gap<model_height*0.045 or gap>model_height*0.12 or width<0.05: continue
		var height := joint.y+minf(gap*0.55,model_height*0.045)
		var xs := PackedFloat32Array()
		var zs := PackedFloat32Array()
		for surface in model_mesh.mesh.get_surface_count():
			var arrays := model_mesh.mesh.surface_get_arrays(surface)
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			for v in vertices:
				var x := (v.x-center.x)*sign_side
				if absf(v.y-height)>model_height*0.016 or x<width*0.55 or x>width*1.22: continue
				if absf(v.z-joint.z)>model_height*0.09: continue
				xs.append(x)
				zs.append(v.z)
		if xs.size()<12: continue
		xs.sort()
		zs.sort()
		var new_width := clampf(xs[int((xs.size()-1)*0.90)]-model_height*0.014,width*0.72,width*0.95)
		var depth := clampf(zs[int(zs.size()/2)],joint.z-model_height*0.025,joint.z+model_height*0.025)
		new_globals[arm].origin = Vector3(center.x+sign_side*new_width,height,depth)
		var collar := old_globals[clavicle].origin
		collar.y = maxf(collar.y,height+model_height*0.004)
		new_globals[clavicle].origin = collar
		changed = true
	if not changed: return
	# Derive local rests from the desired global centers. The elbows,
	# wrists and all other joints retain their original global rest.
	var local_offsets := {}
	for bone in skeleton.get_bone_count():
		var parent := skeleton.get_bone_parent(bone)
		var rest := new_globals[parent].affine_inverse()*new_globals[bone] if parent>=0 else new_globals[bone]
		var previous := skeleton.get_bone_rest(bone)
		if rest.origin.distance_to(previous.origin)<0.00001: continue
		local_offsets[skeleton.get_bone_name(bone)] = rest.origin-previous.origin
		skeleton.set_bone_rest(bone,rest)
		skeleton.set_bone_pose_position(bone,rest.origin)
	# The skin resource may be shared by multiple avatars. Never modify
	# the imported resource; compensate each corrected inverse bind.
	var skin := model_mesh.skin.duplicate(true) as Skin
	for i in skin.get_bind_count():
		var bone := skin.get_bind_bone(i)
		if bone<0: bone = skeleton.find_bone(String(skin.get_bind_name(i)))
		if bone<0: continue
		if new_globals[bone].origin.distance_to(old_globals[bone].origin)>0.00001:
			skin.set_bind_pose(i,new_globals[bone].affine_inverse()*old_globals[bone]*skin.get_bind_pose(i))
	model_mesh.skin = skin
	# Retargeted clips only animate rotations and hips translation. For
	# native clips that explicitly key the changed joints, shift those
	# translation keys too so they cannot undo the rest correction.
	for library_name in anim.get_animation_library_list():
		var library := anim.get_animation_library(library_name)
		for clip_name in library.get_animation_list():
			var source := library.get_animation(clip_name)
			var clip: Animation
			for track in source.get_track_count():
				if source.track_get_type(track)!=Animation.TYPE_POSITION_3D: continue
				var name := String(source.track_get_path(track)).get_slice(":",1)
				if not local_offsets.has(name): continue
				if not clip: clip = source.duplicate(true) as Animation
				for k in clip.track_get_key_count(track):
					var value: Vector3 = clip.track_get_key_value(track,k)
					clip.track_set_key_value(track,k,value+local_offsets[name])
			if clip:
				library.remove_animation(clip_name)
				library.add_animation(clip_name,clip)
	skeleton.force_update_all_bone_transforms()
	shoulder_rig_corrected = true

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
	if rigs.is_empty():
		return false
	var sk := rigs[0] as Skeleton3D
	var meshes := sk.find_children("*", "MeshInstance3D", true, false)
	if meshes.is_empty() or sk.find_bone("Head") < 0 or sk.find_bone("Hips") < 0:
		return false
	var mesh := meshes[0] as MeshInstance3D
	if mesh.mesh == null or mesh.skin == null: return false
	if SHARED.compatible(sk): return true
	return not players.is_empty() and (players[0] as AnimationPlayer).has_animation("Idle")


func has_clip(state: StringName) -> bool:
	return _names.has(state) or state in SHARED.EXTRA_GAMEPLAY or (String(state).begins_with("shared/") and String(state).trim_prefix("shared/") in SHARED.catalog())


func ref_speed(state: StringName) -> float:
	if state in [&"DiagonalLeft", &"DiagonalRight"]:
		return ref_speed(&"Run")
	if state in [&"StrafeLeft", &"StrafeRight"]:
		return 2.5
	# Sprint feminino aprovado: mantem a cadencia calibrada na propria elfa.
	if state == &"Run" and uses_female_motion: return 5.7
	if state not in [&"Walk",&"Trot",&"Run",&"Backpedal",&"TrotBack"] or not has_clip(state):
		return 1.0
	var measured := ground_speed(state)
	# play() ainda aplica a cadencia pesada; descontar aqui evita contar duas vezes.
	return measured*(HEAVY_GAIT_RATE if heavy_gait else 1.0)

## Velocidade com que o pe de apoio varre o chao no clip, em m/s, medida nas
## proprias chaves da animacao ja adaptada a este corpo.
func ground_speed(state: StringName) -> float:
	if state==&"Backpedal": state = &"Walk"
	elif state==&"TrotBack": state = &"Trot"
	if _ground_speeds.has(state): return _ground_speeds[state]
	var clip := anim.get_animation(_names[state])
	var stride: float = SWING_DEG.get(String(state),34.0)
	if uses_fox and not uses_shared_gait: stride = 33.0 if state==&"Run" else 22.0
	var estimate := 4.0*leg_length*sin(deg_to_rad(stride))/maxf(0.05,clip.length)
	if not uses_shared_gait:
		_ground_speeds[state] = estimate
		return estimate
	var rotations := {}
	var positions := {}
	for t in clip.get_track_count():
		var bone := skeleton.find_bone(String(clip.track_get_path(t)).get_slice(":",1))
		if bone<0: continue
		if clip.track_get_type(t)==Animation.TYPE_ROTATION_3D: rotations[bone]=t
		elif clip.track_get_type(t)==Animation.TYPE_POSITION_3D: positions[bone]=t
	var window: Array = STANCE[state]
	var travel := 0.0
	var feet := 0
	for side in dance_toes.size():
		var bone := dance_toes[side] if dance_toes[side]>=0 else dance_feet[side]
		if bone<0: continue
		var ends: Array[float] = []
		for phase in window:
			var poses := _clip_pose(clip,fposmod(float(phase)+0.5*side,1.0)*clip.length,rotations,positions)
			ends.append(poses[bone].origin.z)
		travel += absf(ends[1]-ends[0])
		feet += 1
	var seconds := (float(window[1])-float(window[0]))*clip.length
	var result := travel/maxf(1.0,feet)/seconds*_scene.scale.y
	# Rig fora do padrao: volta para a estimativa pelo comprimento da perna.
	if feet==0 or result<estimate*0.3 or result>estimate*4.0: result = estimate
	_ground_speeds[state] = result
	return result

## Pernas curtas dao passos mais rapidos em vez de escorregar.
func max_gait_rate() -> float:
	# play() multiplica o corpo pesado por HEAVY_GAIT_RATE; compensar o teto.
	return clampf(1.65*0.80/maxf(0.2,leg_length),1.65,2.5)/(HEAVY_GAIT_RATE if heavy_gait else 1.0)

## Escolhe a passada cuja velocidade natural esta mais perto da real. Uma
## pequena preferencia pela atual evita alternancia no limite entre duas.
func fitted_gait(state: StringName, speed: float) -> StringName:
	if not _names.has(&"Trot") or speed<0.1: return state
	var options: Array = [&"Walk",&"Trot",&"Run"] if state in [&"Walk",&"Run"] else ([&"Backpedal",&"TrotBack"] if state==&"Backpedal" else [])
	var best := state
	var lowest := INF
	for option in options:
		if not _names.has(option): continue
		var natural := 5.7 if option==&"Run" and uses_female_motion else ground_speed(option)
		var cost := absf(log(speed/maxf(0.1,natural)))-(0.12 if option==current else 0.0)
		if cost<lowest:
			lowest = cost
			best = option
	return best

# Mistura Walk e Run na mesma fase: contato com contato, voo com voo. Alguns
# corpos tem corrida muito mais larga; a mistura cai ate ficar entre as duas.
func _build_trot() -> void:
	if not _names.has(&"Walk") or not _names.has(&"Run"): return
	var walk := anim.get_animation(_names[&"Walk"])
	var run := anim.get_animation(_names[&"Run"])
	var library := AnimationLibrary.new()
	anim.add_animation_library(&"trot",library)
	_names[&"Trot"] = &"trot/Trot"
	var target := 3.5*maxf(0.7,leg_length/0.95)
	for mix in TROT_MIXES:
		if library.has_animation(&"Trot"): library.remove_animation(&"Trot")
		library.add_animation(&"Trot",_mixed_gait(walk,run,mix))
		_ground_speeds.erase(&"Trot")
		if ground_speed(&"Trot")<=target: break
	# Sera medida de novo depois das calibracoes de braco e casco.
	_ground_speeds.clear()
	if _names.has(&"Fall"):
		library.add_animation(&"Leap",_leap_pose(anim.get_animation(_names[&"Fall"]),run))
		_names[&"Leap"] = &"trot/Leap"

func _mixed_gait(walk: Animation, run: Animation, mix: float) -> Animation:
	var clip := Animation.new()
	clip.length = lerpf(walk.length,run.length,mix)
	clip.loop_mode = Animation.LOOP_LINEAR
	const SAMPLES := 48
	for t in walk.get_track_count():
		var kind := walk.track_get_type(t)
		if kind not in [Animation.TYPE_ROTATION_3D,Animation.TYPE_POSITION_3D]: continue
		var other := run.find_track(walk.track_get_path(t),kind)
		var out := clip.add_track(kind)
		clip.track_set_path(out,walk.track_get_path(t))
		for k in SAMPLES+1:
			var u := float(k%SAMPLES)/SAMPLES
			var time := clip.length*k/SAMPLES
			if kind==Animation.TYPE_ROTATION_3D:
				var q: Quaternion = walk.rotation_track_interpolate(t,u*walk.length)
				if other>=0: q = q.slerp(run.rotation_track_interpolate(other,u*run.length),mix)
				clip.rotation_track_insert_key(out,time,q.normalized())
			else:
				var v: Vector3 = walk.position_track_interpolate(t,u*walk.length)
				if other>=0: v = v.lerp(run.position_track_interpolate(other,u*run.length),mix)
				clip.position_track_insert_key(out,time,v)
	return clip

# Salto em corrida: mantem a passada aberta no ar, com o tronco e os bracos
# suavizados pela queda. Avanca pouco na fase para o corpo nao congelar.
func _leap_pose(fall: Animation, run: Animation) -> Animation:
	var clip := Animation.new()
	clip.length = 1.0
	clip.loop_mode = Animation.LOOP_NONE
	var hips := skeleton.find_bone("Hips")
	for t in run.get_track_count():
		var kind := run.track_get_type(t)
		if kind not in [Animation.TYPE_ROTATION_3D,Animation.TYPE_POSITION_3D]: continue
		var path := run.track_get_path(t)
		var other := fall.find_track(path,kind)
		var part := _gait_bone(String(path).get_slice(":",1)).get_slice(".",0)
		var weight := 0.92 if part in ["Hips","UpperLeg","LowerLeg","Foot","Toes"] else 0.62
		var out := clip.add_track(kind)
		clip.track_set_path(out,path)
		for k in 9:
			var u := float(k)/8.0
			var phase := (LEAP_PHASE+u*0.10)*run.length
			if kind==Animation.TYPE_POSITION_3D:
				clip.position_track_insert_key(out,u,skeleton.get_bone_rest(hips).origin if hips>=0 else run.position_track_interpolate(t,phase))
				continue
			var q: Quaternion = run.rotation_track_interpolate(t,phase)
			if other>=0: q = fall.rotation_track_interpolate(other,minf(0.2,fall.length)).slerp(q,weight)
			clip.rotation_track_insert_key(out,u,q.normalized())
	return clip


func prepare_clip(state: StringName) -> bool:
	if anim == null or not has_clip(state): return false
	if _names.has(state): return true
	if state in SHARED.EXTRA_GAMEPLAY: return _install_extra_gameplay(state)
	return _install_shared_clip(state)

func play(state: StringName, blend := 0.15, speed := 1.0, start := 0.0) -> void:
	if not prepare_clip(state): return
	# A taller silhouette covers more ground per step; use a slightly
	# slower cadence without changing the controller's world velocity.
	if heavy_gait and state in GAITS:
		speed *= HEAVY_GAIT_RATE
	if female_profile and state in [&"Run", &"shared/Sprint"] and not elf_profile:
		speed *= FEMALE_RUN_RATE
	anim.speed_scale = speed
	if current == state and anim.is_playing():
		return
	if uses_reference_gait and state in GAITS:
		if current in GAITS and anim.is_playing() and start == 0.0:
			start = anim.current_animation_position / anim.current_animation_length * anim.get_animation(_names[state]).length
			blend = maxf(blend, 0.20)
		elif current == &"Idle":
			blend = maxf(blend, 0.18)
	elif uses_reference_gait and state == &"Idle" and current in GAITS:
		blend = maxf(blend, 0.22)
	current = state
	anim.play(_names[state], blend)
	if start > 0.0:
		anim.seek(start, false)


# Find the lowest reaching pose in the shared pickup animation, rather than
# freezing arbitrary animation time. Retargeted characters retain their proportions.
func loot_reach_phase() -> float:
	var duration := anim.current_animation_length
	var best_time := duration*0.45
	var lowest := INF
	var hands: Array[int]=[]
	for name in ["LeftHand","RightHand","Hand.L","Hand.R"]:
		var bone := skeleton.find_bone(name)
		if bone>=0: hands.append(bone)
	if hands.is_empty(): return best_time
	for i in range(2,19):
		var at := duration*float(i)/20.0
		anim.seek(at,true)
		skeleton.force_update_all_bone_transforms()
		var low := INF
		for bone in hands: low=minf(low,skeleton.get_bone_global_pose(bone).origin.y)
		if low<lowest:
			lowest=low
			best_time=at
	anim.seek(0.0,true)
	return best_time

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


func _install_marrow_aliases() -> void:
	var library := AnimationLibrary.new()
	anim.add_animation_library(&"gameplay",library)
	for state in SHARED.ALIASES:
		var source: String = SHARED.ALIASES[state]
		if not anim.has_animation(source): continue
		var clip := anim.get_animation(source).duplicate(true) as Animation
		clip.loop_mode = Animation.LOOP_LINEAR if state in LOOPING else Animation.LOOP_NONE
		_center_hips(clip, state in ["Jump","Fall","Land"])
		library.add_animation(state,clip)
		_names[StringName(state)] = StringName("gameplay/"+state)

func _install_retargeted_gameplay() -> bool:
	var library := AnimationLibrary.new()
	for state in SHARED.ALIASES:
		var clip := SHARED.retarget(SHARED.ALIASES[state],skeleton,anim,false,female_profile and uses_custom_art)
		if not clip:
			push_warning("Biblioteca Corvino incompatível com " + String(state))
			return false
		clip.loop_mode = Animation.LOOP_LINEAR if state in LOOPING else Animation.LOOP_NONE
		_center_hips(clip,state in ["Jump","Fall","Land"])
		library.add_animation(state,clip)
	anim.add_animation_library(&"corvino_gameplay",library)
	for state in SHARED.ALIASES:
		_names[StringName(state)] = StringName("corvino_gameplay/"+String(state))
	return true


func _install_extra_gameplay(state: StringName) -> bool:
	var source: String = SHARED.EXTRA_GAMEPLAY[state]
	var clip: Animation
	if uses_native_pack and anim.has_animation(source):
		clip = anim.get_animation(source).duplicate(true) as Animation
	else:
		clip = SHARED.retarget(source,skeleton,anim,false,female_profile and uses_custom_art)
	if not clip: return false
	_center_hips(clip)
	if state == &"CombatIdle":
		clip.loop_mode = Animation.LOOP_LINEAR
	elif state in [&"RangedIdle",&"MagicIdle"]:
		# Hold a stable aiming/charging pose, not an endlessly repeated draw.
		var at := clip.length * (0.82 if state == &"RangedIdle" else 0.55)
		for t in clip.get_track_count():
			var kind := clip.track_get_type(t)
			if kind != Animation.TYPE_ROTATION_3D and kind != Animation.TYPE_POSITION_3D: continue
			var pose: Variant = clip.rotation_track_interpolate(t,at) if kind == Animation.TYPE_ROTATION_3D else clip.position_track_interpolate(t,at)
			for k in range(clip.track_get_key_count(t)-1,-1,-1):
				clip.track_remove_key(t,k)
			clip.track_insert_key(t,0.0,pose)
			clip.track_insert_key(t,1.0,pose)
		clip.length = 1.0
		clip.loop_mode = Animation.LOOP_LINEAR
	else:
		clip.loop_mode = Animation.LOOP_NONE
	if not anim.has_animation_library(&"extra_gameplay"):
		anim.add_animation_library(&"extra_gameplay",AnimationLibrary.new())
	anim.get_animation_library(&"extra_gameplay").add_animation(state,clip)
	_names[state] = StringName("extra_gameplay/"+String(state))
	return true


# The elf pack is the single reusable feminine animation source. If the asset
# is not installed the existing Corvino fallback is left untouched.
func _install_female_motion() -> bool:
	var sprint := SHARED.female_retarget("Sprint",skeleton,anim)
	var jump := SHARED.female_retarget("Jump forward",skeleton,anim)
	var sequence := SHARED.female_retarget("Run, jump, stop, run",skeleton,anim)
	if not sprint or not jump: return false
	_center_hips(sprint)
	if not elf_profile:_calibrate_sprint(sprint)
	else:
		_upright_elf_run(sprint)
		_narrow_elf_run(sprint)
	sprint.loop_mode = Animation.LOOP_LINEAR
	# Authoring clip includes anticipation and recovery; physics controls height
	# and movement. Match the game's takeoff, midair and landing durations.
	var launch := _slice_female_clip(jump,0.90,1.23,0.35)
	var air := _slice_female_clip(jump,1.23,1.67,0.46,1.60)
	var land := _slice_female_clip(jump,1.67,2.20,0.375)
	_flatten_support_feet(land,false)
	if uses_custom_art:
		if not elf_profile:_standardize_arm_tracks(sprint,"Jog")
		_standardize_arm_tracks(launch,"Jump takeoff")
		_standardize_arm_tracks(air,"Jump airborne",0.46)
		_standardize_arm_tracks(land,"Ninja jump landing")
	if uses_custom_art:
		for state in [&"Idle",&"Walk"]:
			if _names.has(state): _flatten_support_feet(anim.get_animation(_names[state]),false)
	var library := AnimationLibrary.new()
	library.add_animation(&"Run",sprint)
	library.add_animation(&"Jump",launch)
	library.add_animation(&"Fall",air)
	library.add_animation(&"Land",land)
	var preview_jump := jump.duplicate(true) as Animation
	_center_hips(preview_jump)
	library.add_animation(&"Jump forward",preview_jump)
	if sequence:
		_center_hips(sequence)
		library.add_animation(&"Run, jump, stop, run",sequence)
	anim.add_animation_library(&"female_gameplay",library)
	for state in [&"Run",&"Jump",&"Fall",&"Land"]:
		_names[state] = StringName("female_gameplay/"+String(state))
	_names[&"shared/Sprint"] = &"female_gameplay/Run"
	_names[&"shared/Jump forward"] = &"female_gameplay/Jump forward"
	if sequence: _names[&"shared/Run, jump, stop, run"] = &"female_gameplay/Run, jump, stop, run"
	return true

# Preserve the female sprint / knee tuck / foot contacts. Only borrow
# the validated Corvino arm chain, sampled at the destination clip's phase.
func _standardize_arm_tracks(clip: Animation, source: String, active_duration := 0.0) -> void:
	var reference := SHARED.retarget(source,skeleton,anim,false,true)
	if not reference: return
	var duration := active_duration if active_duration>0.0 else clip.length
	for t in reference.get_track_count():
		if reference.track_get_type(t)!=Animation.TYPE_ROTATION_3D: continue
		var path := reference.track_get_path(t)
		var part := _gait_bone(String(path).get_slice(":",1)).get_slice(".",0)
		if part not in ["Shoulder","UpperArm","LowerArm","Hand"]: continue
		var out := clip.find_track(path,Animation.TYPE_ROTATION_3D)
		if out<0:
			out=clip.add_track(Animation.TYPE_ROTATION_3D)
			clip.track_set_path(out,path)
		else:
			for k in range(clip.track_get_key_count(out)-1,-1,-1): clip.track_remove_key(out,k)
		var samples := maxi(2,ceili(clip.length*60.0))
		for k in samples+1:
			var time := clip.length*k/samples
			var phase := clampf(time/maxf(0.001,duration),0.0,1.0)
			clip.rotation_track_insert_key(out,time,reference.rotation_track_interpolate(t,phase*reference.length))

func _slice_female_clip(source: Animation, begin: float, end: float, duration: float, hold_until := 0.0) -> Animation:
	var result := Animation.new()
	result.length = maxf(duration,hold_until)
	result.loop_mode = Animation.LOOP_NONE
	var samples := maxi(2,ceili(duration*60.0))
	for t in source.get_track_count():
		var kind := source.track_get_type(t)
		if kind not in [Animation.TYPE_POSITION_3D,Animation.TYPE_ROTATION_3D]: continue
		var out := result.add_track(kind)
		result.track_set_path(out,source.track_get_path(t))
		for k in range(samples+1):
			var phase := float(k)/samples
			var src_time := lerpf(begin,end,phase)
			var value: Variant
			if kind==Animation.TYPE_ROTATION_3D: value = source.rotation_track_interpolate(t,src_time)
			else: value = source.position_track_interpolate(t,src_time)
			result.track_insert_key(out,phase*duration,value)
		if hold_until>duration:
			result.track_insert_key(out,hold_until,result.track_get_key_value(out,result.track_get_key_count(out)-1))
	_center_hips(result,true)
	return result

# Evaluate animated transforms without playing/seeking the actual avatar.
func _clip_pose(clip: Animation, time: float, rotations: Dictionary, positions: Dictionary) -> Array[Transform3D]:
	var poses: Array[Transform3D] = []
	for b in skeleton.get_bone_count():
		var pose := skeleton.get_bone_rest(b)
		if rotations.has(b): pose.basis = Basis(clip.rotation_track_interpolate(rotations[b],time))
		if positions.has(b): pose.origin = clip.position_track_interpolate(positions[b],time)
		var parent := skeleton.get_bone_parent(b)
		poses.append(poses[parent]*pose if parent>=0 else pose)
	return poses

# Preserve the native sprint cycle, but keep the torso closer to vertical.
# Correct the pelvis in world-rest axes and compensate the thigh tracks so
# the original foot stride and knee bend do not rotate along with it.
func _upright_elf_run(clip:Animation)->void:
	var rotations:Dictionary={}
	var positions:Dictionary={}
	for t in clip.get_track_count():
		var b:=skeleton.find_bone(String(clip.track_get_path(t)).get_slice(":",1))
		if b<0:continue
		if clip.track_get_type(t)==Animation.TYPE_ROTATION_3D:rotations[b]=t
		elif clip.track_get_type(t)==Animation.TYPE_POSITION_3D:positions[b]=t
	var hip:=SHARED.target_bone(skeleton,"Hips")
	var chest:=SHARED.target_bone(skeleton,"UpperChest")
	var left:=SHARED.target_bone(skeleton,"LeftUpperLeg")
	var right:=SHARED.target_bone(skeleton,"RightUpperLeg")
	if mini(mini(hip,chest),mini(left,right))<0:return
	if not rotations.has(hip) or not rotations.has(left) or not rotations.has(right):return
	var replacements:Dictionary={hip:[],left:[],right:[]}
	var samples:=maxi(2,ceili(clip.length*60.0))
	for i in samples+1:
		var time:=clip.length*float(i)/samples
		var poses:=_clip_pose(clip,time,rotations,positions)
		var torso:Vector3=(poses[chest].origin-poses[hip].origin).normalized()
		var desired:=Vector3(clampf(torso.x,-0.045,0.045),maxf(0.95,torso.y),clampf(torso.z,-0.24,0.24)).normalized()
		var correction:=Quaternion(torso,desired)
		var parent:=skeleton.get_bone_parent(hip)
		var parent_q:=poses[parent].basis.get_rotation_quaternion() if parent>=0 else Quaternion.IDENTITY
		var new_hip:Quaternion=(correction*poses[hip].basis.get_rotation_quaternion()).normalized()
		replacements[hip].append([time,(parent_q.inverse()*new_hip).normalized()])
		for leg in [left,right]:
			replacements[leg].append([time,(new_hip.inverse()*poses[leg].basis.get_rotation_quaternion()).normalized()])
	for b in replacements:
		var track:int=rotations[b]
		for k in range(clip.track_get_key_count(track)-1,-1,-1):clip.track_remove_key(track,k)
		for sample in replacements[b]:clip.rotation_track_insert_key(track,sample[0],sample[1])

# Narrow the stance using bone directions, without shrinking segments.
func _narrow_elf_run(clip:Animation)->void:
	var rotations:Dictionary={}
	var positions:Dictionary={}
	for t in clip.get_track_count():
		var b:=skeleton.find_bone(String(clip.track_get_path(t)).get_slice(":",1))
		if b<0:continue
		if clip.track_get_type(t)==Animation.TYPE_ROTATION_3D:rotations[b]=t
		elif clip.track_get_type(t)==Animation.TYPE_POSITION_3D:positions[b]=t
	_refine_female_stride(clip,rotations,positions,0.65,0.0,0.85,0.0)
	var replacements:Dictionary={}
	for side in ["Left","Right"]:
		var upper:=SHARED.target_bone(skeleton,side+"UpperArm")
		var lower:=SHARED.target_bone(skeleton,side+"LowerArm")
		var hand:=SHARED.target_bone(skeleton,side+"Hand")
		if mini(upper,mini(lower,hand))<0 or not rotations.has(upper) or not rotations.has(lower):continue
		replacements[upper]=[];replacements[lower]=[]
		var samples:=maxi(2,ceili(clip.length*60.0))
		for i in samples+1:
			var time:=clip.length*float(i)/samples
			var poses:=_clip_pose(clip,time,rotations,positions)
			var v:Vector3=(poses[lower].origin-poses[upper].origin).normalized()
			var w:Vector3=(poses[hand].origin-poses[lower].origin).normalized()
			var target:=Vector3(v.x*0.33,v.y,v.z).normalized()
			var lower_target:=Vector3(w.x*0.50,w.y,w.z).normalized()
			var up_q:Quaternion=Quaternion(v,target)*poses[upper].basis.get_rotation_quaternion()
			var low_q:Quaternion=Quaternion(w,lower_target)*poses[lower].basis.get_rotation_quaternion()
			var parent:=skeleton.get_bone_parent(upper)
			replacements[upper].append([time,(poses[parent].basis.get_rotation_quaternion().inverse()*up_q).normalized()])
			replacements[lower].append([time,(up_q.inverse()*low_q).normalized()])
	for b in replacements:
		var track:int=rotations[b]
		for k in range(clip.track_get_key_count(track)-1,-1,-1):clip.track_remove_key(track,k)
		for sample in replacements[b]:clip.rotation_track_insert_key(track,sample[0],sample[1])

# Reuse the elf's bone-direction approach for all other female rigs.
# Preserve sagittal swing and elbow flex; reduce ONLY lateral opening
# in the animated chest frame. Do not modify combat/cast or leg tracks.
func _narrow_female_locomotion_arms(profile_scale:=1.0) -> void:
	var processed:Dictionary={}
	for state in [&"Idle",&"Walk",&"Trot",&"Run",&"Backpedal",&"TrotBack",&"StrafeLeft",&"StrafeRight",&"DiagonalLeft",&"DiagonalRight",&"TurnLeft",&"TurnRight"]:
		if not _names.has(state):continue
		var clip:=anim.get_animation(_names[state])
		if processed.has(clip):continue
		processed[clip]=true
		var rotations:Dictionary={}
		var positions:Dictionary={}
		for t in clip.get_track_count():
			var b:=skeleton.find_bone(String(clip.track_get_path(t)).get_slice(":",1))
			if b<0:continue
			if clip.track_get_type(t)==Animation.TYPE_ROTATION_3D:rotations[b]=t
			elif clip.track_get_type(t)==Animation.TYPE_POSITION_3D:positions[b]=t
		var chest:=SHARED.target_bone(skeleton,"UpperChest")
		if chest<0:chest=SHARED.target_bone(skeleton,"Chest")
		if chest<0:continue
		var rest_chest:=skeleton.get_bone_global_rest(chest).basis
		var factor:float=(0.50 if state in [&"Run",&"DiagonalLeft",&"DiagonalRight"] else (0.75 if state==&"Idle" else 0.58))*profile_scale
		var replacements:Dictionary={}
		for side in ["Left","Right"]:
			var upper:=SHARED.target_bone(skeleton,side+"UpperArm")
			var lower:=SHARED.target_bone(skeleton,side+"LowerArm")
			var hand:=SHARED.target_bone(skeleton,side+"Hand")
			if mini(upper,mini(lower,hand))<0 or not rotations.has(upper) or not rotations.has(lower):continue
			replacements[upper]=[];replacements[lower]=[]
			var samples:=maxi(2,ceili(clip.length*60.0))
			for i in samples+1:
				var time:=clip.length*float(i)/samples
				var poses:=_clip_pose(clip,time,rotations,positions)
				var lateral:Vector3=(poses[chest].basis*rest_chest.inverse()*Vector3.RIGHT).normalized()
				var a:Vector3=(poses[lower].origin-poses[upper].origin).normalized()
				var b:Vector3=(poses[hand].origin-poses[lower].origin).normalized()
				var target:Vector3=(a-lateral*a.dot(lateral)*(1.0-factor)).normalized()
				var lower_target:Vector3=(b-lateral*b.dot(lateral)*(1.0-minf(0.85,factor+0.15))).normalized()
				var upper_q:Quaternion=(Quaternion(a,target)*poses[upper].basis.get_rotation_quaternion()).normalized()
				var lower_q:Quaternion=(Quaternion(b,lower_target)*poses[lower].basis.get_rotation_quaternion()).normalized()
				var parent:=skeleton.get_bone_parent(upper)
				var parent_q:=poses[parent].basis.get_rotation_quaternion() if parent>=0 else Quaternion.IDENTITY
				replacements[upper].append([time,(parent_q.inverse()*upper_q).normalized()])
				replacements[lower].append([time,(upper_q.inverse()*lower_q).normalized()])
		for b in replacements:
			var track:int=rotations[b]
			for k in range(clip.track_get_key_count(track)-1,-1,-1):clip.track_remove_key(track,k)
			for sample in replacements[b]:clip.rotation_track_insert_key(track,sample[0],sample[1])


# Hooved rigs are wider than the human motion source. Fit the actual
# hoof mesh in each foot/toe bone frame and bake two independent stepping
# lanes into the cyclic clips. Preserve segment lengths and foot rotation.
func _separate_hoof_lanes(stabilize_orientation:=false) -> void:
	if not model_mesh.skin or dance_feet.size()!=2:return
	var pelvis:=skeleton.find_bone("Hips")
	if pelvis<0:return
	var skin:=model_mesh.skin
	var binds:Array[int]=[]
	for i in skin.get_bind_count():
		var bone:=skin.get_bind_bone(i)
		if bone<0:bone=skeleton.find_bone(skin.get_bind_name(i))
		binds.append(bone)
	var lanes:Array=[]
	for side in 2:
		var foot:=dance_feet[side]
		var toe:=dance_toes[side]
		if mini(foot,toe)<0:return
		var knee:=skeleton.get_bone_parent(foot)
		var thigh:=skeleton.get_bone_parent(knee)
		if thigh<0:return
		var sign_side:=signf(skeleton.get_bone_global_rest(foot).origin.x-skeleton.get_bone_global_rest(pelvis).origin.x)
		var boxes:Dictionary={}
		# Conservatively bound the lower hoof vertices in each influencing
		# bone's bind-local space. Every weighted point lies within the
		# union of these transformed boxes, including the moving toes.
		for surface in model_mesh.mesh.get_surface_count():
			var arrays:=model_mesh.mesh.surface_get_arrays(surface)
			var verts:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
			var ids:PackedInt32Array=arrays[Mesh.ARRAY_BONES]
			var ws:PackedFloat32Array=arrays[Mesh.ARRAY_WEIGHTS]
			var slots:=int(ids.size()/verts.size())
			for i in verts.size():
				var p:=verts[i]
				if p.y>model_height*0.11 or p.x*sign_side<=0.0:continue
				for k in slots:
					var index:=ids[i*slots+k]
					if ws[i*slots+k]<0.002 or binds[index] not in [foot,toe,knee]:continue
					var local:Vector3=skin.get_bind_pose(index)*p
					if boxes.has(index):boxes[index]=(boxes[index] as AABB).expand(local)
					else:boxes[index]=AABB(local,Vector3.ZERO)
		lanes.append({"foot":foot,"toe":toe,"knee":knee,"thigh":thigh,"sign":sign_side,"boxes":boxes})
	var processed:Dictionary={}
	for state in [&"Idle",&"Walk",&"Backpedal",&"Trot",&"TrotBack",&"Run",&"StrafeLeft",&"StrafeRight",&"TurnLeft",&"TurnRight",&"DiagonalLeft",&"DiagonalRight"]:
		if not _names.has(state):continue
		var clip:=anim.get_animation(_names[state])
		if processed.has(clip):continue
		processed[clip]=true
		var rotations:Dictionary={}
		var positions:Dictionary={}
		for t in clip.get_track_count():
			var b:=skeleton.find_bone(String(clip.track_get_path(t)).get_slice(":",1))
			if b<0:continue
			if clip.track_get_type(t)==Animation.TYPE_ROTATION_3D:rotations[b]=t
			elif clip.track_get_type(t)==Animation.TYPE_POSITION_3D:positions[b]=t
		if stabilize_orientation:_stabilize_hoof_orientation(clip,rotations,positions,state)
		var replacements:Dictionary={}
		var samples:=maxi(2,ceili(clip.length*90.0))
		for lane in lanes:
			var thigh:int=lane.thigh
			var knee:int=lane.knee
			var foot:int=lane.foot
			if not rotations.has(thigh) or not rotations.has(knee) or not rotations.has(foot):continue
			replacements[thigh]=[];replacements[knee]=[];replacements[foot]=[]
			for frame in samples+1:
				var time:=clip.length*float(frame)/samples
				var poses:=_clip_pose(clip,time,rotations,positions)
				var center:float=poses[pelvis].origin.x
				var a:Vector3=poses[thigh].origin
				var b:Vector3=poses[knee].origin
				var c:Vector3=poses[foot].origin
				var sign_side:float=lane.sign
				var inner:=INF
				for index in lane.boxes:
					# The hoof follows its foot and toe rotation; a tiny
					# knee weight is handled by the extra lane margin.
					if binds[index]==knee:continue
					var box:AABB=lane.boxes[index]
					for corner in 8:
						var point:Vector3=poses[binds[index]]*box.get_endpoint(corner)
						inner=minf(inner,(point.x-center)*sign_side)
				var desired:=model_height*0.012
				var shift:=maxf(0.0,desired-inner)
				var target:=c+Vector3.RIGHT*sign_side*shift
				var l1:=a.distance_to(b)
				var l2:=b.distance_to(c)
				var delta:=target-a
				var reach:=l1+l2-0.003
				delta.x=clampf(delta.x,-reach+0.004,reach-0.004)
				var sagittal:=Vector2(delta.y,delta.z)
				var remain:=sqrt(maxf(0.00001,reach*reach-delta.x*delta.x))
				if sagittal.length()>remain:sagittal=sagittal.normalized()*remain
				delta.y=sagittal.x;delta.z=sagittal.y
				var distance:=delta.length()
				var direction:=delta.normalized()
				var along:=(l1*l1+distance*distance-l2*l2)/(2.0*maxf(distance,0.001))
				var original_pole:Vector3=(b-a-direction*(b-a).dot(direction)).normalized()
				var forward:=signf(skeleton.get_bone_global_rest(lane.toe).origin.z-skeleton.get_bone_global_rest(foot).origin.z)
				var pole:Vector3=Vector3(0,0,forward)
				pole=(pole-direction*pole.dot(direction)).normalized()
				pole=(pole*0.9+original_pole*0.1).normalized()
				if pole.length_squared()<0.001:pole=original_pole
				var new_knee:=a+direction*along+pole*sqrt(maxf(0.0,l1*l1-along*along))
				var new_foot:=a+delta
				# Only solve when the hoof would invade the other lane;
				# the original forward/back swing and support are preserved.
				var upper_basis:Basis=poses[thigh].basis
				var lower_basis:Basis=poses[knee].basis
				if shift>0.0001:
					upper_basis=Basis(Quaternion((b-a).normalized(),(new_knee-a).normalized()))*upper_basis
					lower_basis=Basis(Quaternion((c-b).normalized(),(new_foot-new_knee).normalized()))*lower_basis
				var parent:=skeleton.get_bone_parent(thigh)
				replacements[thigh].append([time,(poses[parent].basis.inverse()*upper_basis).get_rotation_quaternion().normalized()])
				replacements[knee].append([time,(upper_basis.inverse()*lower_basis).get_rotation_quaternion().normalized()])
				replacements[foot].append([time,(lower_basis.inverse()*poses[foot].basis).get_rotation_quaternion().normalized()])
		for bone in replacements:
			var track:int=rotations[bone]
			for k in range(clip.track_get_key_count(track)-1,-1,-1):clip.track_remove_key(track,k)
			for sample in replacements[bone]:clip.rotation_track_insert_key(track,sample[0],sample[1])


# A solid hoof cannot inherit the extreme inversion/roll of a human
# shoe. Preserve modest sagittal flexion, while keeping its sole and toe
# pointing in the travel axis. Apply before measuring the lateral lanes.
func _stabilize_hoof_orientation(clip:Animation, rotations:Dictionary, positions:Dictionary,state:StringName)->void:
	var replacements:Dictionary={}
	var samples:=maxi(2,ceili(clip.length*90.0))
	var running:=state in [&"Run",&"DiagonalLeft",&"DiagonalRight"]
	var low:=deg_to_rad(-30.0 if running else -20.0)
	var high:=deg_to_rad(48.0 if running else 32.0)
	for side in 2:
		var foot:=dance_feet[side]
		var toe:=dance_toes[side]
		if foot<0 or not rotations.has(foot):continue
		var parent:=skeleton.get_bone_parent(foot)
		if parent<0:continue
		var rest_basis:=skeleton.get_bone_global_rest(foot).basis
		replacements[foot]=[]
		if toe>=0 and rotations.has(toe):replacements[toe]=[]
		for frame in samples+1:
			var time:=clip.length*float(frame)/samples
			var poses:=_clip_pose(clip,time,rotations,positions)
			var delta:Basis=poses[foot].basis*rest_basis.inverse()
			var f:Vector3=delta*Vector3.BACK
			var pitch:=clampf(atan2(-f.y,maxf(0.001,f.z)),low,high)
			var yaw:=clampf(atan2(f.x,maxf(0.001,f.z)),deg_to_rad(-8.0),deg_to_rad(8.0))
			var roll:=clampf(delta.get_euler().z,deg_to_rad(-4.0),deg_to_rad(4.0))
			var desired:=Basis.from_euler(Vector3(pitch,yaw,roll))*rest_basis
			replacements[foot].append([time,(poses[parent].basis.inverse()*desired).get_rotation_quaternion().normalized()])
			if replacements.has(toe):
				var toe_rest:=skeleton.get_bone_rest(toe).basis
				var local_delta:Basis=(poses[foot].basis.inverse()*poses[toe].basis)*toe_rest.inverse()
				var toe_f:Vector3=local_delta*Vector3.BACK
				var toe_pitch:=clampf(atan2(-toe_f.y,maxf(0.001,toe_f.z)),deg_to_rad(-7.0),deg_to_rad(7.0))
				replacements[toe].append([time,(Basis.from_euler(Vector3(toe_pitch,0,0))*toe_rest).get_rotation_quaternion().normalized()])
	for bone in replacements:
		var track:int=rotations[bone]
		for k in range(clip.track_get_key_count(track)-1,-1,-1):clip.track_remove_key(track,k)
		for sample in replacements[bone]:clip.rotation_track_insert_key(track,sample[0],sample[1])


func _calibrate_sprint(clip: Animation) -> void:
	var rotations := {}
	var positions := {}
	for t in clip.get_track_count():
		var bone := skeleton.find_bone(String(clip.track_get_path(t)).get_slice(":",1))
		if bone<0: continue
		if clip.track_get_type(t)==Animation.TYPE_POSITION_3D:
			positions[bone] = t
			continue
		if clip.track_get_type(t)!=Animation.TYPE_ROTATION_3D: continue
		rotations[bone] = t
		var anatomy := _gait_bone(skeleton.get_bone_name(bone))
		var part := anatomy.get_slice(".",0)
		var side := 1.0 if anatomy.ends_with(".L") else -1.0
		var rest := skeleton.get_bone_rest(bone).basis.get_rotation_quaternion()
		var frame := skeleton.get_bone_global_rest(bone).basis.get_rotation_quaternion()
		for k in clip.track_get_key_count(t):
			var q: Quaternion = clip.track_get_key_value(t,k)
			var e := (frame*(rest.inverse()*q)*frame.inverse()).get_euler()*180.0/PI
			match part:
				"Shoulder": e *= Vector3(0.35,0.25,0.28)
				"Hips": e = Vector3(e.x*0.90,e.y*0.7,e.z*0.55)
				"Chest","Spine","Spine1": e = Vector3(e.x*0.70,e.y*0.65,e.z*0.55)
				"Neck","Head": e *= Vector3(0.65,0.85,0.85)
				"UpperArm": e = Vector3(e.x*0.87,clampf(e.y,-15,15)*0.55,clampf(e.z*0.35-side*5.0,-13,13))
				"LowerArm": e = Vector3(e.x*0.90,clampf(e.y,-18,18)*0.55,clampf(e.z*0.75,-12,12))
				_: continue
			clip.track_set_key_value(t,k,(rest*frame.inverse()*Quaternion.from_euler(e*PI/180.0)*frame).normalized())
	_refine_female_stride(clip,rotations,positions)
	_flatten_support_feet(clip,true)

# Solve both legs in the rig's own geometry, rather than scaling Euler
# angles near the sprint's deep knee flexion (which can flip at 90 degrees).
func _calibrate_heavy_stride() -> void:
	for state in [&"Idle",&"Walk",&"Run"]:
		if not _names.has(state): continue
		var clip := anim.get_animation(_names[state])
		var rotations := {}
		var positions := {}
		for t in clip.get_track_count():
			var bone := skeleton.find_bone(String(clip.track_get_path(t)).get_slice(":",1))
			if bone<0: continue
			if clip.track_get_type(t)==Animation.TYPE_POSITION_3D: positions[bone]=t
			elif clip.track_get_type(t)==Animation.TYPE_ROTATION_3D: rotations[bone]=t
		_refine_female_stride(clip,rotations,positions,0.74 if state==&"Idle" else 0.62,0.14,0.93,12.0 if state==&"Idle" else 19.0)
		if state!=&"Idle":
			for b in rotations:
				var anatomy:=_gait_bone(skeleton.get_bone_name(b))
				var part:=anatomy.get_slice(".",0)
				if part not in ["Shoulder","UpperArm","LowerArm"]:continue
				var side:=1.0 if anatomy.ends_with(".L") else -1.0
				var rest:=skeleton.get_bone_rest(b).basis.get_rotation_quaternion()
				var frame:=skeleton.get_bone_global_rest(b).basis.get_rotation_quaternion()
				var t:int=rotations[b]
				for k in clip.track_get_key_count(t):
					var q:Quaternion=clip.track_get_key_value(t,k)
					var e:Vector3=(frame*(rest.inverse()*q)*frame.inverse()).get_euler()*180.0/PI
					if part=="Shoulder":e.z*=0.40
					elif part=="UpperArm":e.z=clampf(e.z*0.45-side*4.0,-12.0,12.0)
					else:e.z*=0.60
					clip.track_set_key_value(t,k,(rest*frame.inverse()*Quaternion.from_euler(e*PI/180.0)*frame).normalized())

func _refine_female_stride(clip: Animation, rotations: Dictionary, positions: Dictionary, width := 0.70, lift_factor := 0.78, knee_forward := 0.92, minimum_flex := 0.0) -> void:
	var legs: Array = []
	for i in 2:
		var foot := dance_feet[i]
		if foot<0: return
		var knee := skeleton.get_bone_parent(foot)
		var hip := skeleton.get_bone_parent(knee)
		if hip<0 or not rotations.has(hip) or not rotations.has(knee) or not rotations.has(foot): return
		legs.append([hip,knee,foot])
	var hip_root := skeleton.find_bone("Hips")
	if hip_root<0: return
	var first_track: int = rotations[legs[0][0]]
	var count := clip.track_get_key_count(first_track)
	var heights: Array[float] = []
	var poses_at: Array = []
	var average := 0.0
	for k in count:
		var poses := _clip_pose(clip,clip.track_get_key_time(first_track,k),rotations,positions)
		var height := poses[hip_root].origin.y-minf(poses[legs[0][2]].origin.y,poses[legs[1][2]].origin.y)
		heights.append(height)
		poses_at.append(poses)
		average += height
	average /= maxf(1,count)
	for k in count:
		var time := clip.track_get_key_time(first_track,k)
		var poses: Array = poses_at[k]
		var center: Vector3 = poses[hip_root].origin
		# Reduce the support leg's vertical excursion while retaining the
		# natural swing/flight phase and the full forward stride.
		var lift := (heights[k]-average)*lift_factor
		for i in 2:
			var hip: int = legs[i][0]
			var knee: int = legs[i][1]
			var foot: int = legs[i][2]
			var a: Vector3 = poses[hip].origin
			var b: Vector3 = poses[knee].origin
			var c: Vector3 = poses[foot].origin
			var l1 := a.distance_to(b)
			var l2 := b.distance_to(c)
			if minf(l1,l2)<0.01: continue
			var target := c
			target.x = center.x+(c.x-center.x)*width
			target.y += lift
			var direction := (target-a).normalized()
			var max_reach := l1+l2-0.008
			if minimum_flex>0.0:
				var swing_height := c.y-minf(poses[legs[0][2]].origin.y,poses[legs[1][2]].origin.y)
				var bend := deg_to_rad(minimum_flex+clampf(swing_height/maxf(0.01,l1+l2),0.0,0.4)*35.0)
				max_reach = minf(max_reach,sqrt(l1*l1+l2*l2+2.0*l1*l2*cos(bend)))
			var length := clampf(target.distance_to(a),absf(l1-l2)+0.005,max_reach)
			target = a+direction*length
			var original_pole := b-a
			original_pole = (original_pole-direction*original_pole.dot(direction)).normalized()
			# A sagittal knee plane avoids spreading the knees sideways when
			# the ankle is pulled toward the center line.
			var pole := Vector3(0,-direction.z,direction.y).normalized()
			var toe := dance_toes[i]
			var forward := skeleton.get_bone_global_rest(toe).origin.z-skeleton.get_bone_global_rest(foot).origin.z if toe>=0 else 1.0
			if pole.z*forward<0.0: pole = -pole
			pole = (pole*knee_forward+original_pole*(1.0-knee_forward)).normalized()
			if pole.length_squared()<0.001: continue
			var along := (l1*l1+length*length-l2*l2)/(2.0*length)
			var new_knee := a+direction*along+pole*sqrt(maxf(0.0,l1*l1-along*along))
			var hip_basis := Basis(Quaternion((b-a).normalized(),(new_knee-a).normalized()))*(poses[hip].basis as Basis)
			var knee_basis := Basis(Quaternion((c-b).normalized(),(target-new_knee).normalized()))*(poses[knee].basis as Basis)
			var parent := skeleton.get_bone_parent(hip)
			var bases := [(poses[parent].basis as Basis).inverse()*hip_basis,hip_basis.inverse()*knee_basis,knee_basis.inverse()*(poses[foot].basis as Basis)]
			for j in 3:
				var track: int = rotations[legs[i][j]]
				clip.rotation_track_insert_key(track,time,(bases[j] as Basis).get_rotation_quaternion().normalized())

func _flatten_support_feet(clip: Animation, sprint: bool) -> void:
	var rotations := {}
	var positions := {}
	for t in clip.get_track_count():
		var bone := skeleton.find_bone(String(clip.track_get_path(t)).get_slice(":",1))
		if bone<0: continue
		if clip.track_get_type(t)==Animation.TYPE_POSITION_3D: positions[bone]=t
		elif clip.track_get_type(t)==Animation.TYPE_ROTATION_3D: rotations[bone]=t
	# Flatten the sole only in the low, weight-bearing portion of a stride.
	# The airborne and toe-off portions retain the original sprint motion.
	if dance_feet.size()!=2 or dance_toes.size()!=2: return
	var corrections: Array = [[],[]]
	for i in 2:
		var foot := dance_feet[i]
		var toe := dance_toes[i]
		if foot<0 or toe<0 or not rotations.has(foot) or skeleton.get_bone_parent(toe)!=foot: continue
		var track: int = rotations[foot]
		var direction := skeleton.get_bone_rest(toe).origin.normalized()
		var rest_axis := (skeleton.get_bone_global_rest(foot).basis*direction).normalized()
		for k in clip.track_get_key_count(track):
			var time := clip.track_get_key_time(track,k)
			var poses := _clip_pose(clip,time,rotations,positions)
			var other := dance_toes[1-i]
			var height := poses[toe].origin.y
			var gap := height-poses[other].origin.y if other>=0 else 0.0
			var relative_height := height-skeleton.get_bone_global_rest(toe).origin.y
			var weight := (1.0-smoothstep(0.015,0.11,gap))*(1.0-smoothstep(0.07,0.18,relative_height))
			if not sprint: weight = (1.0-smoothstep(0.025,0.13,gap))*(1.0-smoothstep(0.09,0.20,relative_height))
			var axis := (poses[foot].basis*direction).normalized()
			var horizontal := Vector3(axis.x,0,axis.z).normalized()
			var target_axis := horizontal*sqrt(maxf(0.0,1.0-rest_axis.y*rest_axis.y))+Vector3.UP*rest_axis.y
			var turn := Quaternion(axis,target_axis.normalized())
			var parent := skeleton.get_bone_parent(foot)
			var desired := poses[parent].basis.inverse()*Basis(turn)*poses[foot].basis
			var original: Quaternion = clip.track_get_key_value(track,k)
			corrections[i].append(original.slerp(desired.get_rotation_quaternion(),weight*0.93).normalized())
	for i in 2:
		if corrections[i].is_empty(): continue
		var track: int = rotations[dance_feet[i]]
		for k in corrections[i].size(): clip.track_set_key_value(track,k,corrections[i][k])

# Gentle profile-specific rotations, without changing the shared source model.
func _calibrate_female_motion() -> void:
	for state in [&"Idle",&"Walk",&"Run",&"Jump",&"Fall",&"Land"]:
		if not _names.has(state): continue
		var airborne: bool = state in [&"Jump",&"Fall",&"Land"]
		if not airborne and not (human_female or (female_profile and uses_custom_art)): continue
		var clip := anim.get_animation(_names[state])
		for track in clip.get_track_count():
			var bone_name := String(clip.track_get_path(track)).get_slice(":",1)
			var bone := skeleton.find_bone(bone_name)
			if bone < 0: continue
			var anatomy := _gait_bone(bone_name)
			var part := anatomy.get_slice(".",0)
			var side := 1.0 if anatomy.ends_with(".L") else -1.0
			if clip.track_get_type(track) == Animation.TYPE_POSITION_3D and part == "Hips" and airborne:
				var rest_pos := skeleton.get_bone_rest(bone).origin
				for k in clip.track_get_key_count(track):
					var v: Vector3 = clip.track_get_key_value(track,k)
					v.y = clampf(v.y,rest_pos.y-0.10*model_height/1.8,rest_pos.y)
					clip.track_set_key_value(track,k,v)
			if clip.track_get_type(track) != Animation.TYPE_ROTATION_3D: continue
			if uses_custom_art and part in ["Shoulder","UpperArm","LowerArm","Hand"]: continue
			var rest := skeleton.get_bone_rest(bone).basis.get_rotation_quaternion()
			var frame := skeleton.get_bone_global_rest(bone).basis.get_rotation_quaternion()
			for k in clip.track_get_key_count(track):
				var value: Quaternion = clip.track_get_key_value(track,k)
				var delta := frame*(rest.inverse()*value)*frame.inverse()
				var e := delta.get_euler()*180.0/PI
				if airborne:
					var t := clip.track_get_key_time(track,k)/maxf(0.001,clip.length)
					var flex := 1.0
					# The gameplay controller switches takeoff to air after 0.28 s.
					# Reach full knee tuck within that brief takeoff, then extend
					# progressively before landing instead of retaining a wide squat.
					if state == &"Jump": flex = lerpf(0.22,1.0,smoothstep(0.0,0.23,t))
					elif state == &"Fall": flex = lerpf(1.0,0.21,smoothstep(0.025,0.19,t))
					elif state == &"Land": flex = lerpf(0.21,0.08,smoothstep(0.0,0.40,t))
					match part:
						"Hips": e = Vector3(clampf(e.x,-8.0,8.0),clampf(e.y,-8.0,8.0),0.0)
						"UpperLeg": e = Vector3(-(68.0+side*12.0)*flex,0.0,-side*1.0)
						"LowerLeg": e = Vector3((94.0+side*12.0)*flex,0.0,0.0)
						"Foot": e = Vector3(-7.0*flex,0.0,0.0)
						"Toes": e = Vector3.ZERO
						"Spine","Chest":
							e = Vector3(clampf(e.x,-8,12),clampf(e.y,-10,10),clampf(e.z,-6,6))
						"UpperArm":
							e = Vector3(lerpf(clampf(e.x,-40.0,25.0),-18.0,flex),clampf(e.y,-12,12),clampf(e.z,-14,14))
						"LowerArm":
							e = Vector3(lerpf(clampf(e.x,-55,15),-32.0,flex),clampf(e.y,-15,15),clampf(e.z,-12,12))
						_: continue
				elif state == &"Idle":
					match part:
						"UpperArm": e *= Vector3(0.40,0.23,0.24); e.z -= side*6.0
						"LowerArm": e *= Vector3(0.32,0.20,0.22)
						"Shoulder": e *= 0.35
						"Hand": e *= 0.35
						"UpperLeg": e *= Vector3(0.20,0.12,0.12); e.z -= side*3.5
						"LowerLeg": e *= Vector3(0.15,0.12,0.12); e.z -= side*1.0
						"Hips": e *= 0.28
						"Chest","Spine","Spine1","Head","Neck": e *= Vector3(0.48,0.8,0.75)
						"Foot","Toes": e *= 0.12
						_: continue
				else:
					match part:
						"UpperArm": e = Vector3(e.x*0.85,clampf(e.y,-20,20)*0.5,clampf(e.z*0.55-side*3.0,-12,12))
						"LowerArm": e = Vector3(e.x*0.80,clampf(e.y,-22,22)*0.55,clampf(e.z,-18,18))
						"Shoulder": e *= 0.65
						"UpperLeg":
							e.z = e.z*0.40-side*(4.8 if state == &"Walk" else 3.8)
						"LowerLeg":
							e.y *= 0.42 if state == &"Walk" else 0.36
							e.z = e.z*0.40-side*(1.8 if state == &"Walk" else 1.0)
						_: continue
				clip.track_set_key_value(track,k,(rest*frame.inverse()*Quaternion.from_euler(e*PI/180.0)*frame).normalized())

# Sample low vertices of the actual skinned mesh. Bind transforms keep the
# floor correction valid for different foot sizes, even without extra markers.
func _prepare_foot_samples() -> void:
	if not model_mesh.skin or not model_mesh.mesh is ArrayMesh: return
	var skin := model_mesh.skin
	for binding in skin.get_bind_count():
		var bone := skin.get_bind_bone(binding)
		if bone < 0: bone = skeleton.find_bone(String(skin.get_bind_name(binding)))
		contact_binds.append([bone,skin.get_bind_pose(binding)])
	var bounds := model_mesh.mesh.get_aabb()
	var lo := bounds.position.y
	for surface in model_mesh.mesh.get_surface_count():
		var a := model_mesh.mesh.surface_get_arrays(surface)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		if a[Mesh.ARRAY_BONES] == null or a[Mesh.ARRAY_WEIGHTS] == null: continue
		var joints: PackedInt32Array = a[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
		var count := joints.size()/maxi(1,v.size())
		var candidates := PackedInt32Array()
		for i in v.size():
			if v[i].y < lo+bounds.size.y*0.11: candidates.append(i)
		var step := maxi(1,int(candidates.size()/400))
		for j in range(0,candidates.size(),step):
			var i := candidates[j]
			var influences: Array = []
			for k in count:
				var bind := joints[i*count+k]
				var weight := weights[i*count+k]
				if weight > 0.0001 and bind >= 0 and bind < contact_binds.size() and contact_binds[bind][0] >= 0:
					influences.append([bind,weight])
			if not influences.is_empty():
				foot_samples.append([v[i],influences])
				foot_sample_offsets.append(foot_sample_binds.size())
				for influence in influences:
					var bind: int = influence[0]
					var weight: float = influence[1]
					foot_sample_binds.append(bind)
					# Preweight coordinates once; only the Y projection of the
					# skinned position is needed by the floor solver.
					foot_sample_vectors.append(Vector4(v[i].x,v[i].y,v[i].z,1.0)*weight)
	foot_sample_offsets.append(foot_sample_binds.size())

func _foot_height() -> float:
	if foot_samples.is_empty(): return INF
	skeleton.force_update_all_bone_transforms()
	var relative := global_transform.affine_inverse()*skeleton.global_transform
	var rows := PackedVector4Array()
	rows.resize(contact_binds.size())
	for i in contact_binds.size():
		var bind: Array = contact_binds[i]
		if bind[0]<0: continue
		var t := relative*skeleton.get_bone_global_pose(bind[0])*(bind[1] as Transform3D)
		rows[i] = Vector4(t.basis.x.y,t.basis.y.y,t.basis.z.y,t.origin.y)
	var low := INF
	for i in range(foot_sample_offsets.size()-1):
		var y := 0.0
		for k in range(foot_sample_offsets[i],foot_sample_offsets[i+1]):
			y += rows[foot_sample_binds[k]].dot(foot_sample_vectors[k])
		low = minf(low,y)
	return low

func _dance_contact_point(i: int) -> Vector3:
	var foot := dance_feet[i]
	var toe := dance_toes[i]
	var point := skeleton.get_bone_global_pose(foot).origin
	if toe>=0:
		var toe_pose := skeleton.get_bone_global_pose(toe).origin
		# Anchor the ball of the foot when pivoting, rather than the ankle.
		point = point.lerp(toe_pose,0.65)
	return to_local(skeleton.to_global(point))-Vector3(_scene.position.x,0,_scene.position.z)

func _update_dance_contact(dt: float, social: bool) -> void:
	if not social or dance_feet.size()!=2 or dance_feet[0]<0 or dance_feet[1]<0:
		dance_support = -1
		dance_state = &""
		dance_previous.clear()
		dance_offset = dance_offset.lerp(Vector2.ZERO,1.0-exp(-dt*30.0))
	else:
		skeleton.force_update_all_bone_transforms()
		var points: Array[Vector3] = [_dance_contact_point(0),_dance_contact_point(1)]
		var phase := anim.current_animation_position
		if dance_state!=current or phase<dance_phase-0.05 or dance_previous.size()!=2:
			dance_support = -1
			dance_previous = points.duplicate()
			dance_state = current
		dance_phase = phase
		var height_gap := points[0].y-points[1].y
		var low := 0 if height_gap<=0 else 1
		# On equally low feet prefer the slower one. Hysteresis keeps the
		# planted foot stable while the other pivots or swings.
		var choice := low
		var speed0 := Vector2(points[0].x-dance_previous[0].x,points[0].z-dance_previous[0].z).length()/maxf(dt,0.001)
		var speed1 := Vector2(points[1].x-dance_previous[1].x,points[1].z-dance_previous[1].z).length()/maxf(dt,0.001)
		if absf(height_gap)<model_height*0.025:
			choice = 0 if speed0<speed1 else 1
			if dance_support>=0 and absf(speed0-speed1)<0.25: choice = dance_support
		if choice!=dance_support:
			dance_support = choice
			dance_anchor = Vector2(points[choice].x,points[choice].z)+dance_offset
		var raw := Vector2(points[choice].x,points[choice].z)
		var correction := (dance_anchor-raw).limit_length(model_height*0.15)
		dance_offset = dance_offset.lerp(correction,1.0-exp(-dt*45.0))
		dance_previous = points
		dance_phase = phase
	_scene.position.x = dance_offset.x
	_scene.position.z = dance_offset.y

func _update_floor_contact(dt: float) -> void:
	var source := String(current).trim_prefix("shared/")
	var social := String(current).begins_with("shared/") and source in GROUNDED_DANCES
	var standing := String(current).begins_with("shared/") and source in STANDING_SOCIAL
	_update_dance_contact(dt,social)
	var human_ground := (human_female or uses_female_motion or heavy_gait) and current in [&"Idle",&"Walk",&"Trot",&"Run",&"Backpedal",&"TrotBack",&"TurnLeft",&"TurnRight",&"shared/Sprint"] or (uses_female_motion and current==&"Land")
	var target := base_scene_y
	if social or standing or human_ground or current==&"shared/Bend and pick up":
		var lowest := _foot_height()
		if is_finite(lowest):
			target = clampf(_scene.position.y-lowest+0.004,base_scene_y-0.45,base_scene_y+0.26)
	_scene.position.y = lerpf(_scene.position.y,target,1.0-exp(-dt*(22.0 if female_profile and current in [&"Run",&"shared/Sprint"] else 26.0)))

# Build a non-destructive morph in the rest mesh; texture, joint weights and
# clothing move together. Rigs with an existing Gluteos shape use it directly.
func _glute_mask(x: float,y: float,rear: float,width: float) -> float:
	# Two smooth volumes, preserving the central contour and waist.
	return smoothstep(0.08,0.48,absf(x))*(1.0-smoothstep(0.82,1.65,absf(x)))*(1.0-smoothstep(0.15,1.0,absf(y)))*smoothstep(width*0.12,width*0.75,rear)

# Spread elbow bending across a broader region of the human mesh, instead
# of concentrating it into a tiny ring. Preserve all unrelated weights.
func _smooth_human_elbows(a: Array, centers: Dictionary) -> void:
	if not female_profile or a[Mesh.ARRAY_BONES] == null or a[Mesh.ARRAY_WEIGHTS] == null: return
	var vertices: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var joints: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var slots := int(joints.size()/maxi(1,vertices.size()))
	for side in ["Left","Right"]:
		var upper_bone := skeleton.find_bone(side+"UpperArm")
		var lower_bone := skeleton.find_bone(side+"LowerArm")
		var upper := -1
		var lower := -1
		for i in contact_binds.size():
			if contact_binds[i][0] == upper_bone: upper = i
			if contact_binds[i][0] == lower_bone: lower = i
		if upper < 0 or lower < 0 or not centers.has(lower_bone) or not centers.has(upper_bone): continue
		var elbow: Vector3 = centers[lower_bone]
		var axis: Vector3 = (centers[upper_bone]-elbow).normalized()
		for i in vertices.size():
			var q := vertices[i]-elbow
			var height := q.dot(axis)
			if absf(height)>0.055 or (q-axis*height).length()>0.095: continue
			var u := -1
			var l := -1
			var free := -1
			for k in slots:
				var j := i*slots+k
				if weights[j]<0.00001: free = j
				elif joints[j]==upper: u = j
				elif joints[j]==lower: l = j
			var total := (weights[u] if u>=0 else 0.0)+(weights[l] if l>=0 else 0.0)
			if total<0.75: continue
			if u<0:
				if free<0: continue
				u=free
				joints[u]=upper
			elif l<0:
				if free<0: continue
				l=free
				joints[l]=lower
			if u<0 or l<0: continue
			var new_upper := lerpf(weights[u],total*smoothstep(-0.055,0.055,height),0.65)
			weights[u]=new_upper
			weights[l]=total-new_upper
	a[Mesh.ARRAY_BONES]=joints
	a[Mesh.ARRAY_WEIGHTS]=weights

# Let the deltoid follow the corrected upper-arm pivot, rather than
# holding the entire shoulder cap on the clavicle during arm elevation.
func _reweight_female_shoulders(a: Array, centers: Dictionary, lateral: Vector3) -> void:
	if not shoulder_rig_corrected or a[Mesh.ARRAY_BONES]==null or a[Mesh.ARRAY_WEIGHTS]==null: return
	var chest := skeleton.find_bone("UpperChest")
	if not centers.has(chest): return
	var center: Vector3 = centers[chest]
	var vertices: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var joints: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var slots := int(joints.size()/maxi(1,vertices.size()))
	for side in ["Left","Right"]:
		var arm := skeleton.find_bone(side+"UpperArm")
		var clavicle := skeleton.find_bone(side+"Shoulder")
		if not centers.has(arm) or not centers.has(clavicle): continue
		var arm_bind := -1
		var collar_bind := -1
		for i in contact_binds.size():
			if contact_binds[i][0]==arm: arm_bind=i
			if contact_binds[i][0]==clavicle: collar_bind=i
		if arm_bind<0 or collar_bind<0: continue
		var pivot: Vector3 = centers[arm]
		var x_pivot := (pivot-center).dot(lateral)
		var width := absf(x_pivot)
		var sign_side := signf(x_pivot)
		for i in vertices.size():
			var v := vertices[i]
			var x := (v-center).dot(lateral)*sign_side
			var y := v.y-pivot.y
			var mask := smoothstep(width-model_height*0.023,width+model_height*0.005,x)
			mask *= smoothstep(-model_height*0.10,-model_height*0.055,y)*(1.0-smoothstep(model_height*0.018,model_height*0.044,y))
			if mask<0.01: continue
			var collar_slot := -1
			var arm_slot := -1
			var empty := -1
			for k in slots:
				var j := i*slots+k
				if weights[j]<0.00001: empty=j
				elif joints[j]==collar_bind: collar_slot=j
				elif joints[j]==arm_bind: arm_slot=j
			if collar_slot<0: continue
			if arm_slot<0:
				if empty<0: continue
				arm_slot=empty
				joints[arm_slot]=arm_bind
			var transfer := weights[collar_slot]*mask*0.78
			weights[collar_slot]-=transfer
			weights[arm_slot]+=transfer
	a[Mesh.ARRAY_BONES]=joints
	a[Mesh.ARRAY_WEIGHTS]=weights

# Keep the rib cage's surface following the upper chest, not the arms.
# A smooth anatomical falloff preserves the armpits, shoulders and waist.
# Binding the core to one rigid bone also prevents mixed spine weights from
# changing the apparent chest volume when the shoulders rotate.
func _stabilize_female_torso(a: Array, centers: Dictionary, lateral: Vector3, forward: Vector3) -> void:
	if not female_profile or a[Mesh.ARRAY_BONES] == null or a[Mesh.ARRAY_WEIGHTS] == null: return
	var upper_chest := skeleton.find_bone("UpperChest")
	if upper_chest<0: upper_chest = skeleton.find_bone("Chest")
	var chest := skeleton.find_bone("Chest")
	var shoulder := skeleton.find_bone("LeftUpperArm")
	if shoulder<0: shoulder = skeleton.find_bone("UpperArm.L")
	if not centers.has(upper_chest) or not centers.has(chest) or not centers.has(shoulder): return
	var center: Vector3 = centers[upper_chest]
	var width := absf((centers[shoulder]-center).dot(lateral))
	var torso_length := maxf(model_height*0.06,absf(center.y-centers[chest].y))
	if width<0.05: return
	var chest_bind := -1
	for i in contact_binds.size():
		if contact_binds[i][0]==upper_chest: chest_bind=i; break
	if chest_bind<0: return
	var vertices: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var joints: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var slots := int(joints.size()/maxi(1,vertices.size()))
	if slots<2: return
	for i in vertices.size():
		var q := vertices[i]-center
		# The chest retains its original width after moving the pivot.
		# Taper the mask near the raised shoulder so the deltoid is free.
		var chest_width := maxf(width,original_shoulder_width)
		var side_width := lerpf(chest_width,width,smoothstep(torso_length*0.40,torso_length*0.90,q.y))
		var side_mask := 1.0-smoothstep(side_width*0.79,side_width*1.04,absf(q.dot(lateral)))
		var height_mask := smoothstep(-torso_length*1.90,-torso_length*1.28,q.y)*(1.0-smoothstep(torso_length*0.65,torso_length*1.02,q.y))
		var depth := q.dot(forward)
		# Strong on the front of the rib cage, gentle on the back so
		# normal spinal articulation and hair remain intact.
		var front_mask := smoothstep(width*0.04,width*0.20,depth)
		var back_mask := smoothstep(width*0.04,width*0.35,-depth)*0.65
		var mask := side_mask*height_mask*maxf(front_mask,back_mask)
		if mask<0.01: continue
		var target := -1
		var smallest := i*slots
		var largest := i*slots
		for k in slots:
			var j := i*slots+k
			if joints[j]==chest_bind and weights[j]>0.00001: target=j
			if weights[j]<weights[smallest]: smallest=j
			if weights[j]>weights[largest]: largest=j
		if target<0:
			# If all slots are occupied, merge the least influence into
			# the largest existing one before introducing the chest bind.
			if smallest==largest: continue
			weights[largest]+=weights[smallest]
			weights[smallest]=0.0
			joints[smallest]=chest_bind
			target=smallest
		for k in slots:
			var j := i*slots+k
			if j==target: continue
			var transfer := weights[j]*mask
			weights[j]-=transfer
			weights[target]+=transfer
	a[Mesh.ARRAY_BONES]=joints
	a[Mesh.ARRAY_WEIGHTS]=weights

func _prepare_body_shape() -> void:
	var original := model_mesh.mesh as ArrayMesh
	if original == null: return
	for i in original.get_blend_shape_count():
		if String(original.get_blend_shape_name(i)).to_lower() in ["gluteos","glúteos","glutes"]:
			body_shape_index = i
			return
	if original.get_blend_shape_count() != 0 or contact_binds.is_empty(): return
	var hip := skeleton.find_bone("Hips")
	var left := -1
	var right := -1
	var foot := -1
	var toes := -1
	for b in skeleton.get_bone_count():
		match SHARED.source_bone(skeleton.get_bone_name(b),skeleton):
			"LeftUpperLeg": left = b
			"RightUpperLeg": right = b
			"LeftFoot": foot = b
			"LeftToes": toes = b
	if hip < 0 or left < 0 or right < 0 or foot < 0 or toes < 0: return
	var centers := {}
	for binding in contact_binds:
		centers[binding[0]] = (binding[1] as Transform3D).affine_inverse().origin
	for b in [hip,left,right,foot,toes]:
		if not centers.has(b): return
	var pelvis: Vector3 = centers[hip]
	var lateral: Vector3 = (centers[left]-centers[right]).normalized()
	var forward: Vector3 = centers[toes]-centers[foot]
	forward.y = 0
	if forward.length() < 0.01: return
	forward = forward.normalized()
	var half_width: float = maxf(0.05,Vector3(centers[left]-centers[right]).length()*0.5)
	var changed := 0
	var morphed := ArrayMesh.new()
	morphed.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
	morphed.add_blend_shape(&"Gluteos")
	for surface in original.get_surface_count():
		var a := original.surface_get_arrays(surface)
		if not elf_profile:
			_smooth_human_elbows(a,centers)
			_reweight_female_shoulders(a,centers,lateral)
			_stabilize_female_torso(a,centers,lateral,forward)
		var vertices: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var shape := []
		shape.resize(Mesh.ARRAY_MAX)
		var displaced := vertices.duplicate()
		var normals: PackedVector3Array = a[Mesh.ARRAY_NORMAL] if a[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
		var tangents: PackedFloat32Array = a[Mesh.ARRAY_TANGENT] if a[Mesh.ARRAY_TANGENT] != null else PackedFloat32Array()
		var new_normals := normals.duplicate()
		var new_tangents := tangents.duplicate()
		var y_scale := model_height*0.09
		var epsilon := 0.001
		for i in vertices.size():
			var q := vertices[i]-pelvis
			var x := q.dot(lateral)/half_width
			var y := (q.y+model_height*0.030)/y_scale
			var rear := -q.dot(forward)
			var mask := _glute_mask(x,y,rear,half_width)
			if mask < 0.001: continue
			var direction := -forward*half_width*0.42+lateral*signf(x)*half_width*0.13
			displaced[i] += direction*mask
			# Update normals/tangents with the local deformation Jacobian so the
			# material does not acquire stretched highlights from the morph.
			var dx := (_glute_mask(x+epsilon,y,rear,half_width)-_glute_mask(x-epsilon,y,rear,half_width))/(2.0*epsilon*half_width)
			var dy := (_glute_mask(x,y+epsilon,rear,half_width)-_glute_mask(x,y-epsilon,rear,half_width))/(2.0*epsilon*y_scale)
			var dz := (_glute_mask(x,y,rear+epsilon,half_width)-_glute_mask(x,y,rear-epsilon,half_width))/(2.0*epsilon)
			var gradient := lateral*dx+Vector3.UP*dy-forward*dz
			if i < normals.size():
				var normal := normals[i]
				var divisor := 1.0+gradient.dot(direction)
				if absf(divisor)>0.05: new_normals[i] = (normal-gradient*(direction.dot(normal)/divisor)).normalized()
				if i*4+3 < tangents.size():
					var tangent := Vector3(tangents[i*4],tangents[i*4+1],tangents[i*4+2])
					tangent += direction*gradient.dot(tangent)
					tangent = (tangent-new_normals[i]*new_normals[i].dot(tangent)).normalized()
					new_tangents[i*4] = tangent.x
					new_tangents[i*4+1] = tangent.y
					new_tangents[i*4+2] = tangent.z
			changed += 1
		shape[Mesh.ARRAY_VERTEX] = displaced
		shape[Mesh.ARRAY_NORMAL] = new_normals if not normals.is_empty() else null
		shape[Mesh.ARRAY_TANGENT] = new_tangents if not tangents.is_empty() else null
		morphed.add_surface_from_arrays(original.surface_get_primitive_type(surface),a,[shape])
		morphed.surface_set_material(surface,original.surface_get_material(surface))
	if changed == 0 or morphed.get_surface_count() != original.get_surface_count(): return
	model_mesh.mesh = morphed
	body_shape_index = 0

func set_glutes(value: float) -> void:
	if body_shape_index < 0: return
	glute_value = clampf(value,-0.5,1.0)
	model_mesh.set_blend_shape_value(body_shape_index,glute_value)

func _center_hips(clip: Animation, keep_grounded := false) -> void:
	var rest := skeleton.get_bone_rest(skeleton.find_bone("Hips")).origin
	for track in clip.get_track_count():
		if clip.track_get_type(track) != Animation.TYPE_POSITION_3D or not String(clip.track_get_path(track)).ends_with(":Hips"): continue
		for k in clip.track_get_key_count(track):
			var v: Vector3 = clip.track_get_key_value(track,k)
			v.x = rest.x
			v.z = rest.z
			if keep_grounded: v.y = minf(v.y,rest.y)
			clip.track_set_key_value(track,k,v)

# Retain rotations, duration and flight phase of the Corvino animation.
# Only the local pelvis height is calibrated to the fox's different feet.
func _align_fox_contact() -> void:
	for state in FOX_CONTACT_OFFSETS:
		if not _names.has(StringName(state)): continue
		var clip := anim.get_animation(_names[StringName(state)])
		for track in clip.get_track_count():
			if clip.track_get_type(track) != Animation.TYPE_POSITION_3D or not String(clip.track_get_path(track)).ends_with(":Hips"): continue
			for k in clip.track_get_key_count(track):
				var value: Vector3 = clip.track_get_key_value(track,k)
				value.y -= FOX_CONTACT_OFFSETS[state]
				clip.track_set_key_value(track,k,value)

# Keep the local sway/weight transfer of a dance, removing only the net
# displacement over its cycle. Other gameplay animations stay in-place.
func _dance_hips(clip: Animation) -> void:
	var rest := skeleton.get_bone_rest(skeleton.find_bone("Hips")).origin
	for t in clip.get_track_count():
		if clip.track_get_type(t)!=Animation.TYPE_POSITION_3D or not String(clip.track_get_path(t)).ends_with(":Hips"): continue
		var count := clip.track_get_key_count(t)
		if count<2: continue
		var first: Vector3 = clip.track_get_key_value(t,0)
		var last: Vector3 = clip.track_get_key_value(t,count-1)
		var peak := 0.0
		var offsets: Array[Vector2] = []
		for k in count:
			var value: Vector3 = clip.track_get_key_value(t,k)
			var phase := clip.track_get_key_time(t,k)/maxf(0.001,clip.length)
			var baseline := first.lerp(last,phase)
			var offset := Vector2(value.x-baseline.x,value.z-baseline.z)
			offsets.append(offset)
			peak = maxf(peak,offset.length())
		var factor := minf(1.0,model_height*0.37/maxf(0.001,peak))
		for k in count:
			var value: Vector3 = clip.track_get_key_value(t,k)
			value.x = rest.x+offsets[k].x*factor
			value.z = rest.z+offsets[k].y*factor
			clip.track_set_key_value(t,k,value)

# Keep social gestures but reduce extreme clavicle and upper torso rotation.
func _calibrate_female_dance(clip: Animation) -> void:
	for track in clip.get_track_count():
		if clip.track_get_type(track)!=Animation.TYPE_ROTATION_3D: continue
		var bone := skeleton.find_bone(String(clip.track_get_path(track)).get_slice(":",1))
		if bone<0: continue
		var part := _gait_bone(skeleton.get_bone_name(bone)).get_slice(".",0)
		var amount := 1.0
		if part=="Shoulder":
			if uses_custom_art: continue
			amount = 0.48
		elif part in ["Chest","Spine1"]: amount = 0.65
		elif part=="Spine": amount = 0.82
		else: continue
		var rest := skeleton.get_bone_rest(bone).basis.get_rotation_quaternion()
		for k in clip.track_get_key_count(track):
			var original: Quaternion = clip.track_get_key_value(track,k)
			clip.track_set_key_value(track,k,rest.slerp(original,amount).normalized())

# Social clips sometimes have different start/end poses even when the UI
# repeats them. Blend the tail into the first pose to remove the hard reset.
func _smooth_social_loop(clip: Animation) -> void:
	if clip.length<0.30: return
	var end := clip.length
	var start := end-minf(0.24,end*0.10)
	for track in clip.get_track_count():
		var kind := clip.track_get_type(track)
		if kind not in [Animation.TYPE_ROTATION_3D,Animation.TYPE_POSITION_3D]: continue
		if clip.track_get_key_count(track)<2: continue
		var first: Variant = clip.track_get_key_value(track,0)
		var boundary: Variant
		if kind==Animation.TYPE_ROTATION_3D: boundary = clip.rotation_track_interpolate(track,start)
		else: boundary = clip.position_track_interpolate(track,start)
		clip.track_insert_key(track,start,boundary)
		for k in clip.track_get_key_count(track):
			var time := clip.track_get_key_time(track,k)
			if time<=start: continue
			var t := smoothstep(start,end,time)
			if kind==Animation.TYPE_ROTATION_3D:
				var q: Quaternion = clip.track_get_key_value(track,k)
				clip.track_set_key_value(track,k,q.slerp(first,t).normalized())
			else:
				var v: Vector3 = clip.track_get_key_value(track,k)
				clip.track_set_key_value(track,k,v.lerp(first,t))
		clip.track_insert_key(track,end,first)

# Keep the reach gesture but use a shallower squat for loot and herbs.
# Apply only to the private pickup clip, never to the rig or running gait.
func _shallow_pickup(clip: Animation) -> void:
	var idle: Animation
	if anim and _names.has(&"Idle") and anim.has_animation(_names[&"Idle"]):
		idle=anim.get_animation(_names[&"Idle"])
	for t in clip.get_track_count():
		var path:=clip.track_get_path(t)
		var bone:=skeleton.find_bone(String(path).get_slice(":",1))
		if bone<0 or clip.track_get_key_count(t)==0: continue
		var part:=_gait_bone(skeleton.get_bone_name(bone)).get_slice(".",0)
		var kind:=clip.track_get_type(t)
		var idle_track:=idle.find_track(path,kind) if idle else -1
		if kind==Animation.TYPE_POSITION_3D and part=="Hips":
			var standing: Vector3=clip.track_get_key_value(t,0)
			if idle_track>=0: standing=idle.position_track_interpolate(idle_track,0.0)
			for k in clip.track_get_key_count(t):
				var pos: Vector3=clip.track_get_key_value(t,k)
				pos.y=lerpf(standing.y,pos.y,0.58)
				clip.track_set_key_value(t,k,pos)
		elif kind==Animation.TYPE_ROTATION_3D:
			var weight:=1.0
			match part:
				"Hips","UpperLeg","LowerLeg","Foot","Toes","Toe": weight=0.60
				"Spine","Spine1","Chest","UpperChest","Neck","Head": weight=0.74
				_: continue # Keep the hand and arm reaching motion as authored.
			var standing: Quaternion=clip.track_get_key_value(t,0)
			if idle_track>=0: standing=idle.rotation_track_interpolate(idle_track,0.0)
			for k in clip.track_get_key_count(t):
				var pose: Quaternion=clip.track_get_key_value(t,k)
				clip.track_set_key_value(t,k,standing.slerp(pose,weight).normalized())

func _install_shared_clip(state: StringName) -> bool:
	var source := String(state).trim_prefix("shared/")
	var clip: Animation
	if uses_native_pack and anim.has_animation(source):
		clip = anim.get_animation(source).duplicate(true) as Animation
		clip.loop_mode = Animation.LOOP_LINEAR if source in SHARED.LOOPS else Animation.LOOP_NONE
	else:
		clip = SHARED.retarget(source,skeleton,anim,source in GROUNDED_DANCES,female_profile and uses_custom_art)
	if not clip: return false
	if source in GROUNDED_DANCES:
		_dance_hips(clip)
	else: _center_hips(clip)
	if source=="Bend and pick up": _shallow_pickup(clip)
	if female_profile and (source in GROUNDED_DANCES or source in STANDING_SOCIAL): _calibrate_female_dance(clip)
	if source in GROUNDED_DANCES or source=="Arms folded": _smooth_social_loop(clip)
	if not anim.has_animation_library(&"shared"):
		anim.add_animation_library(&"shared",AnimationLibrary.new())
	anim.get_animation_library(&"shared").add_animation(source,clip)
	_names[state] = state
	return true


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
	if hip < 0:
		hip = skeleton.find_bone("LeftUpperLeg")
		toes = skeleton.find_bone("LeftToes")
	if hip >= 0 and toes >= 0:
		var a := skeleton.get_bone_global_rest(hip).origin
		var b := skeleton.get_bone_global_rest(toes).origin
		leg_length = maxf(0.3, (a.y - b.y)*(_scene.scale.y if heavy_gait else 1.0))


# Normalize Marrow and the existing Mythoria rig names to the same gait anatomy.
func _gait_bone(name: String) -> String:
	if name.begins_with("Left"): return name.trim_prefix("Left")+".L"
	if name.begins_with("Right"): return name.trim_prefix("Right")+".R"
	if skeleton.find_bone("UpperChest") >= 0 and name == "UpperChest": return "Chest"
	if skeleton.find_bone("UpperChest") >= 0 and name == "Chest": return "Spine1"
	return name


# Build locomotion in the imported rig's own rest axes, not the prototype's
# bone axes. The imported fox has asymmetric local shoulder orientations.
func _rebuild_gait(state: StringName, stride: float, arm_swing: float, elbow: float) -> void:
	if not has_clip(state):
		return
	var clip := anim.get_animation(_names[state])
	var duration := clip.length
	if duration <= 0.0:
		return
	var hand_path := NodePath("")
	for track in clip.get_track_count():
		if String(clip.track_get_path(track)).ends_with(":Hand.L"):
			hand_path = clip.track_get_path(track)
			break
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
		var frame := global_rest.basis.get_rotation_quaternion()
		var anatomy := _gait_bone(bone_name)
		var side := 1.0 if anatomy.ends_with(".L") else -1.0
		var running := state == &"Run"
		for k in range(clip.track_get_key_count(track)-1, -1, -1):
			clip.track_remove_key(track, k)
		for k in range(97):
			var t := duration * k / 96.0
			var p := TAU * k / 96.0
			var swing := sin(p) * side
			var support := cos(p)
			var bounce := cos(2.0 * p)
			var leg_phase := fposmod(float(k) / 96.0 + (0.5 if side < 0.0 else 0.0), 1.0)
			var step_phase := fposmod(float(k) / 48.0, 1.0)
			# Short compression after each foot strike, followed by a softer recovery.
			var contact := pow(0.5 + 0.5 * side * cos(p - 0.38), 4.0)
			if kind == Animation.TYPE_POSITION_3D:
				var pos := rest.origin
				if bone_name == "Hips":
					pos.x += support * (0.014 if running else 0.024)
					pos.y += _run_curve(step_phase, [0.0, 0.22, 0.48, 0.72, 1.0], [0.005, -0.026, 0.002, 0.036, 0.005]) if running else (-0.018 + 0.015 * bounce)
				clip.position_track_insert_key(track, t, pos)
				continue
			# Flex the knee after toe-off, then extend it for contact.
			var recovery := pow(0.5 - 0.5 * side * cos(p + 0.42), 3.0)
			var lift := pow(0.5 - 0.5 * support * side, 2.0)
			var twist := (5.5 if running else 3.5) * sin(p)
			var roll := (2.4 if running else 1.6) * cos(p - 0.15)
			var lean := 19.0 if running else 3.0
			var angles := Vector3.ZERO
			match anatomy.get_slice(".", 0):
				"Hips":
					angles = Vector3(0.0, twist, roll)
				"Spine":
					angles = Vector3(lean * 0.6 + bounce * 0.3, -twist * 0.8, -roll)
				"Chest":
					angles = Vector3(lean * 0.4, -twist * 0.9, -roll * 0.6)
				"Neck":
					angles = Vector3(-lean * 0.35 + 0.5 * sin(2.0 * p - 0.4), twist * 0.22, roll * 0.35)
				"Head":
					angles = Vector3(-lean * 0.35 + 0.6 * sin(2.0 * p - 0.7), twist * 0.18, 1.1 * sin(p - 0.5))
				"Shoulder":
					angles = Vector3(2.5 * side * sin(p - 0.3), 2.0 * sin(p - 0.2), 1.2 * sin(p - 0.25))
				"UpperLeg":
					angles.x = stride * swing - 8.0 - lift * (14.0 if running else 8.0) - contact * (5.0 if running else 2.0)
					angles.z = -side * (7.0 if running else 5.5) - roll * (0.35 if running else 1.0)
				"LowerLeg":
					angles.x = recovery * (76.0 if running else 42.0) + 4.0 * maxf(0.0, side * support) + (15.0 if running else 5.0) * contact
				"Foot":
					angles.x = -swing * (19.0 if running else 13.0) - recovery * 9.0
				"Toes":
					angles.x = -(16.0 if running else 8.0) * pow(maxf(0.0, swing), 3.0)
				"UpperArm":
					angles.x = 5.0 - lean - arm_swing * side * sin(p - 0.10)
					angles.z = -side * 12.0
					angles.y = 0.0
				"LowerArm":
					angles.x = -elbow - 12.0 * side * sin(p - 0.48)
					angles.y = 0.0
					angles.z = -side * (15.0 if running else 5.0)
				"Hand":
					angles.x = 5.0 * side * sin(p - 0.85)
					angles.y = 0.0
			if running:
				# Reference-inspired poses, with overlapping upper-body follow-through.
				var phases: Array = [0.0, 0.10, 0.24, 0.36, 0.49, 0.62, 0.76, 0.90, 1.0]
				var arm_phase := fposmod(leg_phase - 0.045, 1.0)
				match anatomy.get_slice(".", 0):
					"Hips":
						angles = Vector3(3.0, 7.0 * cos(p - 0.3), 2.8 * sin(p - 0.4))
					"Spine":
						angles = Vector3(10.0 + 1.8 * sin(2.0 * p - 0.6), -4.0 * cos(p - 0.55), -1.6 * sin(p - 0.4))
					"Chest":
						angles = Vector3(6.0, -6.0 * cos(p - 0.7), -1.2 * sin(p - 0.6))
					"UpperLeg":
						angles.x = _run_curve(leg_phase, phases, [-31.0, -22.0, 3.0, 22.0, 17.0, -9.0, -37.0, -40.0, -31.0])
					"LowerLeg":
						angles.x = _run_curve(leg_phase, phases, [15.0, 29.0, 23.0, 16.0, 55.0, 82.0, 64.0, 29.0, 15.0])
						# Bring the recovering shin toward the midline without changing the thigh.
						angles.z = -side * _run_curve(leg_phase, phases, [2.0, 2.0, 3.0, 4.0, 9.0, 14.0, 11.0, 4.0, 2.0])
					"Foot":
						angles.x = _run_curve(leg_phase, phases, [-8.0, -12.0, -6.0, 18.0, 23.0, 12.0, -7.0, -10.0, -8.0])
					"Toes":
						angles.x = _run_curve(leg_phase, phases, [0.0, 0.0, -6.0, -17.0, -10.0, 0.0, 0.0, 0.0, 0.0])
					"UpperArm":
						angles.x = _run_curve(arm_phase, phases, [16.0, 12.0, -5.0, -23.0, -30.0, -23.0, -4.0, 13.0, 16.0])
					"LowerArm":
						angles.x = _run_curve(arm_phase, phases, [-40.0, -43.0, -52.0, -63.0, -66.0, -58.0, -47.0, -40.0, -40.0])
			var delta := Quaternion.from_euler(angles * (PI / 180.0))
			var rotation := rest.basis.get_rotation_quaternion() * frame.inverse() * delta * frame
			if uses_fox and anatomy.begins_with("Hand."):
				# Twist around the wrist-to-fingers axis, not the world vertical.
				rotation = rotation * Quaternion(Vector3.UP, deg_to_rad(side * 25.0))
			clip.rotation_track_insert_key(track, t, rotation.normalized())

	if not hand_path.is_empty():
		_add_relaxed_fingers(clip, hand_path, state == &"Run")


func _add_relaxed_fingers(clip: Animation, hand_path: NodePath, running: bool) -> void:
	for side_name in ["Left", "Right"]:
		var hand := skeleton.find_bone("Hand.L" if side_name == "Left" else "Hand.R")
		if hand < 0:
			continue
		var index := skeleton.find_bone(side_name + "HandIndex1")
		var pinky := skeleton.find_bone(side_name + "HandPinky1")
		if index < 0 or pinky < 0:
			continue
		var across := (skeleton.get_bone_global_rest(index).origin - skeleton.get_bone_global_rest(pinky).origin).normalized()
		for finger in ["Index", "Middle", "Ring", "Pinky"]:
			for joint in range(1, 4):
				var finger_bone_name: String = str(side_name) + "Hand" + str(finger) + str(joint)
				var bone := skeleton.find_bone(finger_bone_name)
				if bone < 0:
					continue
				var rest := skeleton.get_bone_rest(bone)
				var axis := (skeleton.get_bone_global_rest(bone).basis.inverse() * across).normalized()
				var angle := (48.0 if running else 8.0) * (-1.0 if side_name == "Left" else 1.0)
				var track_path := NodePath(String(hand_path).get_slice(":", 0) + ":" + finger_bone_name)
				var track := clip.find_track(track_path, Animation.TYPE_ROTATION_3D)
				if track < 0:
					track = clip.add_track(Animation.TYPE_ROTATION_3D)
					clip.track_set_path(track, track_path)
				for k in range(clip.track_get_key_count(track)-1, -1, -1):
					clip.track_remove_key(track, k)
				var q := (rest.basis.get_rotation_quaternion() * Quaternion(axis, deg_to_rad(angle))).normalized()
				clip.rotation_track_insert_key(track, 0.0, q)
				clip.rotation_track_insert_key(track, clip.length, q)


func _run_curve(phase: float, times: Array, values: Array) -> float:
	var n := times.size() - 1
	for i in range(n):
		if phase <= float(times[i + 1]):
			var span := float(times[i + 1]) - float(times[i])
			var u := clampf((phase - float(times[i])) / span, 0.0, 1.0)
			var prev := (i - 1 + n) % n
			var next := (i + 2) % n
			var t_prev := float(times[prev]) - (1.0 if i == 0 else 0.0)
			var t_next := float(times[next]) + (1.0 if i + 2 >= n else 0.0)
			var a := float(values[i])
			var b := float(values[i + 1])
			var m0 := (b - float(values[prev])) / (float(times[i + 1]) - t_prev) * span
			var m1 := (float(values[next]) - a) / (t_next - float(times[i])) * span
			var u2 := u * u
			var u3 := u2 * u
			return (2.0*u3-3.0*u2+1.0)*a + (u3-2.0*u2+u)*m0 + (-2.0*u3+3.0*u2)*b + (u3-u2)*m1
	return float(values.back())


func _build_strafe(state: StringName, direction: float, diagonal: bool = false) -> void:
	if not has_clip(&"Run"):
		return
	var base := &"Walk" if uses_shared_gait and state in [&"TurnLeft", &"TurnRight"] else &"Run"
	# Native running strafe has a fixed +/-59 degree hip yaw; for turning
	# in place use the fox step pattern over the native straight walk.
	var clip := anim.get_animation(_names[base]).duplicate(true) as Animation
	clip.loop_mode = Animation.LOOP_LINEAR
	for track in clip.get_track_count():
		var bone_name := String(clip.track_get_path(track)).get_slice(":", 1)
		var bone := skeleton.find_bone(bone_name)
		if bone < 0 or clip.track_get_type(track) != Animation.TYPE_ROTATION_3D:
			continue
		var anatomy := _gait_bone(bone_name)
		var part := anatomy.get_slice(".", 0)
		if not part in ["UpperLeg", "LowerLeg", "Foot", "Toes"]:
			continue
		var side := 1.0 if anatomy.ends_with(".L") else -1.0
		var rest := skeleton.get_bone_rest(bone).basis.get_rotation_quaternion()
		var frame := skeleton.get_bone_global_rest(bone).basis.get_rotation_quaternion()
		for key in range(clip.track_get_key_count(track)-1, -1, -1):
			clip.track_remove_key(track, key)
		for k in range(65):
			var p := fposmod(float(k)/64.0 + (0.5 if side*direction < 0.0 else 0.0),1.0)
			var swing := sin(PI*clampf((p-0.45)/0.55,0.0,1.0))
			var sweep := _run_curve(p,[0.0,0.45,0.72,1.0],[1.0,-1.0,0.0,1.0])
			var angles := Vector3.ZERO
			match part:
				"UpperLeg":
					if diagonal:
						angles = Vector3(-30.0*sweep-14.0*swing,0.0,-side*5.0-direction*(18.0 if side*direction<0 else 30.0)*swing)
					else:
						angles = Vector3(-5.0-13.0*swing,0.0,-side*4.0-direction*9.0*sweep)
				"LowerLeg":
					angles.x = 12.0+ (65.0 if diagonal else 38.0)*swing
				"Foot":
					angles.x = -15.0*swing
				"Toes":
					angles.x = -8.0*swing
			var delta := Quaternion.from_euler(angles * (PI / 180.0))
			clip.rotation_track_insert_key(track, clip.length * float(k) / 64.0, (rest * frame.inverse() * delta * frame).normalized())
	var library := AnimationLibrary.new()
	var library_name := StringName("lateral_" + String(state))
	library.add_animation(state, clip)
	anim.add_animation_library(library_name, library)
	_names[state] = StringName(String(library_name) + "/" + String(state))


# Use the elf's actual bone axes, with small distributed spine rotations
# and a simple continuous arm swing instead of compensated Corvino arms.
func _stabilize_elf_locomotion()->void:
	for state in [&"Walk",&"Trot",&"Run",&"StrafeLeft",&"StrafeRight"]:
		if not _names.has(state):continue
		if state==&"Run" and uses_female_motion:continue # Preserve the authored elf Sprint.
		var clip:=anim.get_animation(_names[state])
		for track in clip.get_track_count():
			if clip.track_get_type(track)!=Animation.TYPE_ROTATION_3D:continue
			var name:=String(clip.track_get_path(track)).get_slice(":",1)
			var b:=skeleton.find_bone(name)
			if b<0:continue
			var part:=SHARED.source_bone(name,skeleton).trim_prefix("Left").trim_prefix("Right")
			var side:=1.0 if name.begins_with("Left") else -1.0
			var rest:=skeleton.get_bone_rest(b).basis.get_rotation_quaternion()
			var frame:=skeleton.get_bone_global_rest(b).basis.get_rotation_quaternion()
			for k in clip.track_get_key_count(track):
				var q:Quaternion=clip.track_get_key_value(track,k)
				var e:Vector3=(frame*(rest.inverse()*q)*frame.inverse()).get_euler()*180.0/PI
				var phase:=clip.track_get_key_time(track,k)/maxf(clip.length,0.001)*TAU
				var run:bool=state!=&"Walk"
				match part:
					"Hips":e=Vector3(clampf(e.x,-8,10),clampf(e.y,-9,9),clampf(e.z,-4,4))
					"Spine","Chest","UpperChest":e=Vector3(clampf(e.x*0.35,-4,4),clampf(e.y*0.30,-3,3),clampf(e.z*0.25,-2,2))
					"Neck","Head":e=Vector3(clampf(e.x,-6,6),clampf(e.y,-8,8),clampf(e.z,-3,3))
					"Shoulder":e=Vector3.ZERO
					"UpperArm":e=Vector3(side*sin(phase)*(24.0 if run else 14.0)-5.0,0.0,side*3.0)
					"LowerArm":e=Vector3(-42.0-side*sin(phase)*12.0 if run else -18.0-side*sin(phase)*7.0,0.0,0.0)
					"Hand":e=Vector3.ZERO
					_:continue
				clip.track_set_key_value(track,k,(rest*frame.inverse()*Quaternion.from_euler(e*PI/180.0)*frame).normalized())

func _build_reverse_walk() -> void:
	_build_reverse(&"Walk",&"Backpedal")
	_build_reverse(&"Trot",&"TrotBack")

func _build_reverse(base: StringName, state: StringName) -> void:
	# Marrow sideways/backwards turns the hips over 90 degrees. Reverse the
	# straight native Walk instead, including all body rotations for Corvino.
	if not has_clip(base):
		return
	var clip := anim.get_animation(_names[base]).duplicate(true) as Animation
	clip.loop_mode = Animation.LOOP_LINEAR
	for track in clip.get_track_count():
		var part := _gait_bone(String(clip.track_get_path(track)).get_slice(":", 1)).get_slice(".", 0)
		if not uses_shared_gait and not part in ["UpperLeg", "LowerLeg", "Foot", "Toes", "UpperArm", "LowerArm"]:
			continue
		var kind := clip.track_get_type(track)
		if kind != Animation.TYPE_ROTATION_3D and not (uses_shared_gait and kind == Animation.TYPE_POSITION_3D):
			continue
		var times: Array[float] = []
		var values: Array = []
		for key in clip.track_get_key_count(track):
			times.append(clip.length - clip.track_get_key_time(track, key))
			values.append(clip.track_get_key_value(track, key))
		for key in range(clip.track_get_key_count(track)-1, -1, -1):
			clip.track_remove_key(track, key)
		for key in times.size():
			clip.track_insert_key(track, times[key], values[key])
	if not anim.has_animation_library(&"reverse"): anim.add_animation_library(&"reverse",AnimationLibrary.new())
	anim.get_animation_library(&"reverse").add_animation(state, clip)
	_names[state] = StringName("reverse/"+String(state))


func _refine_action(state: StringName, edge: float) -> void:
	if not has_clip(state):
		return
	var clip := anim.get_animation(_names[state])
	for track in clip.get_track_count():
		if clip.track_get_type(track) != Animation.TYPE_ROTATION_3D:
			continue
		var bone := skeleton.find_bone(String(clip.track_get_path(track)).get_slice(":", 1))
		if bone < 0:
			continue
		var rest := skeleton.get_bone_rest(bone).basis.get_rotation_quaternion()
		for key in clip.track_get_key_count(track):
			var phase := clip.track_get_key_time(track, key) / maxf(0.001, clip.length)
			var weight := smoothstep(0.0, edge, phase) * (1.0 - smoothstep(1.0-edge, 1.0, phase))
			var q: Quaternion = clip.track_get_key_value(track, key)
			clip.track_set_key_value(track, key, rest.slerp(q, 0.45 + 0.55 * weight).normalized())


func _build_combat_idle() -> void:
	if not has_clip(&"Idle"): return
	var clip := anim.get_animation(_names[&"Idle"]).duplicate(true) as Animation
	clip.loop_mode = Animation.LOOP_LINEAR
	for track in clip.get_track_count():
		if clip.track_get_type(track) != Animation.TYPE_ROTATION_3D: continue
		var name := String(clip.track_get_path(track)).get_slice(":", 1)
		var bone := skeleton.find_bone(name)
		if bone < 0: continue
		var side := 1.0 if name.ends_with(".L") else -1.0
		var angles := Vector3.ZERO
		match name.get_slice(".", 0):
			"UpperLeg": angles = Vector3(-3.0 if side > 0 else 2.0,0,side*2.0)
			"LowerLeg": angles.x = 6.0
			"Spine": angles.x = 8.0
			"Chest": angles.y = 9.0
			"UpperArm": angles = Vector3(-12.0,0,-side*12.0)
			"LowerArm": angles = Vector3(-35.0,0,-side*5.0)
			_: continue
		var rest := skeleton.get_bone_rest(bone).basis.get_rotation_quaternion()
		var frame := skeleton.get_bone_global_rest(bone).basis.get_rotation_quaternion()
		for key in clip.track_get_key_count(track):
			var t := clip.track_get_key_time(track,key)
			var pose := angles + Vector3(1.5*sin(TAU*t/clip.length),0,0)
			clip.track_set_key_value(track,key,(rest*frame.inverse()*Quaternion.from_euler(pose*PI/180.0)*frame).normalized())
	var library := AnimationLibrary.new()
	library.add_animation(&"CombatIdle",clip)
	anim.add_animation_library(&"combat",library)
	_names[&"CombatIdle"] = &"combat/CombatIdle"


func _rebuild_strike(state: StringName, hand: float) -> void:
	if not has_clip(state): return
	var clip := anim.get_animation(_names[state])
	for track in clip.get_track_count():
		if clip.track_get_type(track) != Animation.TYPE_ROTATION_3D: continue
		var name := String(clip.track_get_path(track)).get_slice(":",1)
		var bone := skeleton.find_bone(name)
		if bone < 0: continue
		var part := name.get_slice(".",0)
		if not part in ["Spine","Chest","UpperArm","LowerArm","UpperLeg","LowerLeg"]: continue
		var side := 1.0 if name.ends_with(".L") else -1.0
		var rest := skeleton.get_bone_rest(bone).basis.get_rotation_quaternion()
		var frame := skeleton.get_bone_global_rest(bone).basis.get_rotation_quaternion()
		for key in range(clip.track_get_key_count(track)-1,-1,-1): clip.track_remove_key(track,key)
		for k in range(41):
			var p := float(k)/40.0
			var strike := _run_curve(p,[0.0,0.22,0.48,0.65,1.0],[0.0,-0.55,1.0,0.45,0.0])
			var angles := Vector3.ZERO
			match part:
				"Spine": angles = Vector3(7.0+8.0*strike,hand*14.0*strike,0)
				"Chest": angles.y = hand*24.0*strike
				"UpperArm": angles = Vector3(-25.0-45.0*strike if side==hand else -25.0,0,-side*8.0)
				"LowerArm": angles.x = -75.0+60.0*strike if side==hand else -75.0
				"UpperLeg": angles.x = -8.0+side*hand*9.0*strike
				"LowerLeg": angles.x = 20.0
			clip.rotation_track_insert_key(track,p*clip.length,(rest*frame.inverse()*Quaternion.from_euler(angles*PI/180.0)*frame).normalized())


var look_twist := 0.0

func set_look_twist(angle: float) -> void:
	look_twist = angle

func _process(dt: float) -> void:
	if is_instance_valid(skeleton):
		preload("res://scripts/characters/equipment_visuals.gd").update_sword_carry(skeleton,current in GAITS or current==&"shared/Sprint",dt)
	if not uses_reference_gait or not is_instance_valid(skeleton): return
	_update_floor_contact(dt)
	var upper_chest := skeleton.find_bone("UpperChest") >= 0
	for bone_name in (["Spine","Chest","UpperChest"] if upper_chest else ["Spine","Spine1","Chest"]):
		var bone := skeleton.find_bone(bone_name)
		if bone < 0: continue
		if absf(look_twist) < 0.001:
			skeleton.set_bone_global_pose_override(bone,Transform3D.IDENTITY,0.0,false)
			continue
		var pose := skeleton.get_bone_global_pose_no_override(bone)
		var amount := look_twist * (0.40 if bone_name == "Spine" else (0.72 if bone_name in ["Spine1", "Chest"] and (upper_chest or bone_name == "Spine1") else 1.0))
		pose.basis = Basis(Vector3.UP,amount)*pose.basis
		skeleton.set_bone_global_pose_override(bone,pose,1.0,true)


# Tail bones are attached to the original mesh, retaining its fur and UVs.
const TailRig=preload("res://scripts/characters/tail_rig.gd")

# Dragonideo, lupareo, felino e o prototipo do Minotauro ja trazem os seis
# ossos; a biblioteca do Corvino nao tem trilhas para eles.
func _has_tail_bones() -> bool:
	for bone in skeleton.get_bone_count():
		var name := String(skeleton.get_bone_name(bone)).to_lower()
		if "tail" in name or "cauda" in name: return true
	return false

func _setup_tail() -> void:
	var tail:=TailRig.install(skeleton,model_mesh)
	if not tail:push_warning("Kitsune: no safely identifiable tail mesh or bones; original model preserved")

