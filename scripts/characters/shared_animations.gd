extends RefCounted
## Fonte única de movimentos do Corvino. Retarget sob demanda; nunca duplica o GLB.
const SOURCE := "res://assets/characters/corvo/corvo_M_marrow.glb"
const FEMALE_SOURCE := "res://assets/characters/elfa_noturna/elfa_noturna_F_rigged.glb"
const MANIFEST := "res://assets/characters/corvo/animations.json"
const ALIASES := {
	"Idle":"Idle", "Walk":"Walk", "Run":"Jog", "Jump":"Jump takeoff",
	"Fall":"Jump airborne", "Land":"Ninja jump landing",
	"Attack_Slap":"Cross punch", "Attack_Punch":"Cross punch", "Attack_Kick":"Unarmed kick",
	"Shield_Block":"Blocking", "Cast_Spell":"Spell cast", "Hit_React":"Hit", "Death":"Death",
	"CombatIdle":"Sword ready", "Backpedal":"Walk sideways and backwards",
	"StrafeLeft":"Running strafe left", "StrafeRight":"Running strafe right"
}
const EXTRA_GAMEPLAY := {
	"CombatIdle":"Sword ready", "RangedIdle":"Bow draw", "MagicIdle":"Spell charge", "RangedAttack":"Bow release",
	"MagicAttack":"Magic shoot", "Parry":"Sword block", "Block":"Blocking"
}
const LOOPS := ["Idle","Walk","Jog","Swim forward","Tread water","Crouch walk",
	"Running strafe left","Running strafe right","Walk sideways and backwards","Sword ready","Fishing idle","Jump airborne"]
static var _source: Node3D
static var _player: AnimationPlayer
static var _rig: Skeleton3D
static var _catalog: PackedStringArray
static var _female_source: Node3D
static var _female_player: AnimationPlayer
static var _female_rig: Skeleton3D

static func catalog() -> PackedStringArray:
	if _catalog.is_empty():
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(MANIFEST))
		if parsed is Array:
			_catalog = PackedStringArray(parsed)
	return _catalog

static func _load_source() -> bool:
	if is_instance_valid(_source):
		return true
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	if FileAccess.file_exists(SOURCE) and doc.append_from_file(SOURCE,state) == OK:
		_source = doc.generate_scene(state,30.0,false,false)
	elif ResourceLoader.exists(SOURCE):
		_source = (load(SOURCE) as PackedScene).instantiate()
	if not _source: return false
	_source.hide()
	_source.process_mode = Node.PROCESS_MODE_DISABLED
	(Engine.get_main_loop() as SceneTree).root.add_child(_source)
	_player = _source.find_child("AnimationPlayer",true,false) as AnimationPlayer
	_rig = _source.find_child("Skeleton3D",true,false) as Skeleton3D
	return _player != null and _rig != null

static func _load_female() -> bool:
	if is_instance_valid(_female_source): return is_instance_valid(_female_player) and is_instance_valid(_female_rig)
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	if FileAccess.file_exists(FEMALE_SOURCE) and doc.append_from_file(FEMALE_SOURCE,state) == OK:
		_female_source = doc.generate_scene(state,30.0,false,false)
	elif ResourceLoader.exists(FEMALE_SOURCE):
		_female_source = (load(FEMALE_SOURCE) as PackedScene).instantiate()
	if not _female_source: return false
	_female_source.hide()
	_female_source.process_mode = Node.PROCESS_MODE_DISABLED
	(Engine.get_main_loop() as SceneTree).root.add_child(_female_source)
	_female_player = _female_source.find_child("AnimationPlayer",true,false) as AnimationPlayer
	_female_rig = _female_source.find_child("Skeleton3D",true,false) as Skeleton3D
	return _female_player != null and _female_rig != null

static func female_retarget(name: String, target: Skeleton3D, player: AnimationPlayer) -> Animation:
	if not _load_female() or not _female_player.has_animation(name): return null
	return _retarget_from(name,target,player,_female_player,_female_rig)

static func source_bone(target: String, rig: Skeleton3D) -> String:
	if target == "Spine1": return "Chest"
	if target == "Chest" and rig.find_bone("Spine1") >= 0: return "UpperChest"
	for side in [".L",".R"]:
		if target.ends_with(side):
			return ("Left" if side == ".L" else "Right") + target.trim_suffix(side)
	return target

## Required mapping for the reusable humanoid gameplay rig (fingers/tails optional).
static func compatible(rig: Skeleton3D) -> bool:
	var names := {}
	for bone in rig.get_bone_count():
		names[source_bone(rig.get_bone_name(bone),rig)] = true
	for required in ["Hips","Spine","Chest","Neck","Head","LeftUpperArm","LeftLowerArm","LeftHand","RightUpperArm","RightLowerArm","RightHand","LeftUpperLeg","LeftLowerLeg","LeftFoot","RightUpperLeg","RightLowerLeg","RightFoot"]:
		if not names.has(required): return false
	return true

## Transfer rotation deltas between global rest axes, retaining target bone lengths.
## The game controls world movement, so only proportional vertical hips motion is copied.
static func retarget(name: String, target: Skeleton3D, player: AnimationPlayer, preserve_horizontal := false, standard_arms := false) -> Animation:
	if not _load_source() or not _player.has_animation(name): return null
	return _retarget_from(name,target,player,_player,_rig,preserve_horizontal,standard_arms)

static func _retarget_from(name: String, target: Skeleton3D, player: AnimationPlayer, source_player: AnimationPlayer, source_rig: Skeleton3D, preserve_horizontal := false, standard_arms := false) -> Animation:
	var original := source_player.get_animation(name)
	var clip := Animation.new()
	clip.length = original.length
	clip.loop_mode = Animation.LOOP_LINEAR if name in LOOPS else Animation.LOOP_NONE
	var root := player.get_node_or_null(player.root_node)
	if not root: return null
	var path := String(root.get_path_to(target))
	var arm_alignment := _arm_alignment(target,source_rig) if standard_arms else {}
	var src_tracks := {}
	for i in original.get_track_count():
		if original.track_get_type(i) == Animation.TYPE_ROTATION_3D:
			src_tracks[String(original.track_get_path(i)).get_slice(":",1)] = i
	for bone in target.get_bone_count():
		var target_name := target.get_bone_name(bone)
		var source_name := source_bone(target_name,target)
		if not src_tracks.has(source_name): continue
		var src := source_rig.find_bone(source_name)
		if src < 0: continue
		var track: int = src_tracks[source_name]
		var target_rest := target.get_bone_rest(bone).basis.get_rotation_quaternion()
		var source_rest := source_rig.get_bone_rest(src).basis.get_rotation_quaternion()
		var axes := target.get_bone_global_rest(bone).basis.get_rotation_quaternion().inverse() * source_rig.get_bone_global_rest(src).basis.get_rotation_quaternion()
		var out := clip.add_track(Animation.TYPE_ROTATION_3D)
		clip.track_set_path(out,NodePath(path+":"+target_name))
		for k in original.track_get_key_count(track):
			var time := original.track_get_key_time(track,k)
			var value: Quaternion = original.track_get_key_value(track,k)
			var delta := source_rest.inverse()*value
			# The older prototype rigs have no upper chest bone.
			if source_name == "Chest" and target.find_bone("UpperChest") < 0 and target.find_bone("Spine1") < 0 and src_tracks.has("UpperChest"):
				delta *= original.rotation_track_interpolate(src_tracks["UpperChest"],time)
			var q := target_rest*axes*delta*axes.inverse()
			# Convert authored arm directions, not just rotations. Parent
			# compensation prevents an elbow/wrist from inheriting the
			# same rest-direction correction twice.
			if arm_alignment.has(bone): q *= arm_alignment[bone] as Quaternion
			var parent := target.get_bone_parent(bone)
			if arm_alignment.has(parent): q = (arm_alignment[parent] as Quaternion).inverse()*q
			clip.rotation_track_insert_key(out,time,q.normalized())
	var hips := target.find_bone("Hips")
	var src_hips := source_rig.find_bone("Hips")
	if hips >= 0 and src_hips >= 0:
		var rest := target.get_bone_rest(hips).origin
		var src_rest := source_rig.get_bone_rest(src_hips).origin
		var ratio := rest.y/maxf(0.01,src_rest.y)
		for i in original.get_track_count():
			if original.track_get_type(i) != Animation.TYPE_POSITION_3D or not String(original.track_get_path(i)).ends_with(":Hips"): continue
			var out := clip.add_track(Animation.TYPE_POSITION_3D)
			clip.track_set_path(out,NodePath(path+":Hips"))
			for k in original.track_get_key_count(i):
				var v: Vector3 = original.track_get_key_value(i,k)
				clip.position_track_insert_key(out,original.track_get_key_time(i,k),rest+(v-src_rest)*ratio if preserve_horizontal else rest+Vector3.UP*(v.y-src_rest.y)*ratio)
	return clip if clip.get_track_count() > 0 else null

# The male Corvino is the reference arm chain. Keep the target's own bone
# lengths and skin binds, but account for A-pose and elbow-axis differences.
static func _arm_alignment(target: Skeleton3D, source: Skeleton3D) -> Dictionary:
	var result := {}
	for side in ["Left","Right"]:
		for pair in [["UpperArm","LowerArm"],["LowerArm","Hand"]]:
			var b := target.find_bone(side+pair[0])
			var child := target.find_bone(side+pair[1])
			var sb := source.find_bone(side+pair[0])
			var sc := source.find_bone(side+pair[1])
			if mini(mini(b,child),mini(sb,sc))<0: continue
			if target.get_bone_parent(child)!=b or source.get_bone_parent(sc)!=sb: continue
			var a := target.get_bone_rest(child).origin.normalized()
			var axes := target.get_bone_global_rest(b).basis.get_rotation_quaternion().inverse()*source.get_bone_global_rest(sb).basis.get_rotation_quaternion()
			var d := axes*source.get_bone_rest(sc).origin.normalized()
			if a.length_squared()<0.9 or d.length_squared()<0.9: continue
			var correction := Quaternion(a,d)
			# Guard malformed imports; never flip an arm to force a template.
			if correction.get_angle()>deg_to_rad(35.0): continue
			result[b]=correction
	return result
