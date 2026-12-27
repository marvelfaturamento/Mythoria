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

# Detailed humanoid rigs use a common pelvis/spine/clavicle naming scheme.
# Their extra finger bones are preserved even though Corvino has no finger tracks.
const DETAILED_BODY := {"pelvis":"Hips","spine_01":"Spine","spine_02":"Chest","spine_03":"UpperChest","neck_01":"Neck","head":"Head"}
const DETAILED_LIMBS := {"clavicle":"Shoulder","upperarm":"UpperArm","lowerarm":"LowerArm","hand":"Hand","thigh":"UpperLeg","calf":"LowerLeg","foot":"Foot","ball":"Toes"}

static func compact_rig(rig: Skeleton3D) -> bool:
	return rig.find_bone("hips")>=0 and rig.find_bone("upperarml")>=0 and rig.find_bone("upperlegr")>=0

static func detailed_rig(rig: Skeleton3D) -> bool:
	return (rig.find_bone("pelvis")>=0 and rig.find_bone("spine_03")>=0 and rig.find_bone("upperarm_l")>=0) or compact_rig(rig)

static func target_bone(rig: Skeleton3D, anatomical_name: String) -> int:
	for i in rig.get_bone_count():
		if source_bone(rig.get_bone_name(i),rig)==anatomical_name: return i
	return -1

static func source_bone(target: String, rig: Skeleton3D) -> String:
	if target.begins_with("mixamorig_") or target.begins_with("mixamorig:"):
		var name:=target.substr(10)
		if name=="Spine1":return "Chest"
		if name=="Spine2":return "UpperChest"
		for side in ["Left","Right"]:
			if name.begins_with(side):
				var part:=name.trim_prefix(side)
				var map:Dictionary={"Arm":"UpperArm","ForeArm":"LowerArm","UpLeg":"UpperLeg","Leg":"LowerLeg","ToeBase":"Toes","Toe_End":"Toes"}
				return side+str(map.get(part,part))
		return name
	if compact_rig(rig):
		var parts := {"hips":"Hips","spine":"Spine","chest":"Chest","head":"Head"}
		if parts.has(target): return parts[target]
		var limbs := {"upperarm":"UpperArm","lowerarm":"LowerArm","wrist":"Hand","upperleg":"UpperLeg","lowerleg":"LowerLeg","foot":"Foot","toes":"Toes"}
		for side in ["l","r"]:
			if target.ends_with(side):
				var part := target.trim_suffix(side)
				if limbs.has(part): return ("Left" if side=="l" else "Right")+limbs[part]
	if detailed_rig(rig):
		var lower := target.to_lower()
		if DETAILED_BODY.has(lower): return DETAILED_BODY[lower]
		for side in ["_l","_r"]:
			if lower.ends_with(side):
				var part := lower.trim_suffix(side)
				if DETAILED_LIMBS.has(part): return ("Left" if side=="_l" else "Right")+DETAILED_LIMBS[part]
	if target == "Spine1": return "Chest"
	if target == "Chest" and rig.find_bone("Spine1") >= 0: return "UpperChest"
	for side in [".L",".R"]:
		if target.ends_with(side):
			return ("Left" if side == ".L" else "Right") + target.trim_suffix(side)
	return target

## Required mapping for the reusable humanoid gameplay rig (fingers/tails optional).
static func compatible(rig: Skeleton3D, allow_detailed := false) -> bool:
	# Player controller still requires its original rig names. NPC adapter opts in.
	if detailed_rig(rig) and not allow_detailed: return false
	var names := {}
	for bone in rig.get_bone_count():
		names[source_bone(rig.get_bone_name(bone),rig)] = true
	for required in ["Hips","Spine","Chest","Neck","Head","LeftUpperArm","LeftLowerArm","LeftHand","RightUpperArm","RightLowerArm","RightHand","LeftUpperLeg","LeftLowerLeg","LeftFoot","RightUpperLeg","RightLowerLeg","RightFoot"]:
		if not names.has(required) and not (compact_rig(rig) and required=="Neck"): return false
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
	var detailed := detailed_rig(target)
	var arm_alignment := _detailed_alignment(target,source_rig) if detailed else (_arm_alignment(target,source_rig) if standard_arms else {})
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
			if source_name == "Chest" and (not detailed or compact_rig(target)) and target.find_bone("UpperChest") < 0 and target.find_bone("Spine1") < 0 and src_tracks.has("UpperChest"):
				delta *= original.rotation_track_interpolate(src_tracks["UpperChest"],time)
			var q := target_rest*axes*delta*axes.inverse()
			# Convert authored arm directions, not just rotations. Parent
			# compensation prevents an elbow/wrist from inheriting the
			# same rest-direction correction twice.
			if arm_alignment.has(bone): q *= arm_alignment[bone] as Quaternion
			var parent := target.get_bone_parent(bone)
			if arm_alignment.has(parent): q = (arm_alignment[parent] as Quaternion).inverse()*q
			clip.rotation_track_insert_key(out,time,q.normalized())
	var hips := target_bone(target,"Hips") if detailed else target.find_bone("Hips")
	var src_hips := source_rig.find_bone("Hips")
	if hips >= 0 and src_hips >= 0:
		var rest := target.get_bone_rest(hips).origin
		var src_rest := source_rig.get_bone_rest(src_hips).origin
		var ratio := rest.y/maxf(0.01,src_rest.y)
		var target_parent := Basis.IDENTITY
		var source_parent := Basis.IDENTITY
		if detailed:
			ratio = target.get_bone_global_rest(hips).origin.y/maxf(0.01,source_rig.get_bone_global_rest(src_hips).origin.y)
			var tp := target.get_bone_parent(hips)
			var sp := source_rig.get_bone_parent(src_hips)
			if tp>=0: target_parent = target.get_bone_global_rest(tp).basis
			if sp>=0: source_parent = source_rig.get_bone_global_rest(sp).basis
		for i in original.get_track_count():
			if original.track_get_type(i) != Animation.TYPE_POSITION_3D or not String(original.track_get_path(i)).ends_with(":Hips"): continue
			var out := clip.add_track(Animation.TYPE_POSITION_3D)
			clip.track_set_path(out,NodePath(path+":"+target.get_bone_name(hips)))
			for k in original.track_get_key_count(i):
				var v: Vector3 = original.track_get_key_value(i,k)
				var movement := source_parent*(v-src_rest)
				if not preserve_horizontal: movement = Vector3.UP*movement.y
				clip.position_track_insert_key(out,original.track_get_key_time(i,k),rest+target_parent.inverse()*movement*ratio)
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

# For T-pose imports, compensate each linked limb in its own local axes.
# The target mesh, all 65 bones and inverse binds remain unchanged.
static func _detailed_alignment(target: Skeleton3D, source: Skeleton3D) -> Dictionary:
	var result := {}
	for side in ["Left","Right"]:
		for pair in [["UpperArm","LowerArm"],["LowerArm","Hand"],["UpperLeg","LowerLeg"],["LowerLeg","Foot"],["Foot","Toes"]]:
			var b := target_bone(target,side+pair[0])
			var child := target_bone(target,side+pair[1])
			var sb := source.find_bone(side+pair[0])
			var sc := source.find_bone(side+pair[1])
			if mini(mini(b,child),mini(sb,sc))<0: continue
			if target.get_bone_parent(child)!=b or source.get_bone_parent(sc)!=sb: continue
			var a := target.get_bone_rest(child).origin.normalized()
			var axes := target.get_bone_global_rest(b).basis.get_rotation_quaternion().inverse()*source.get_bone_global_rest(sb).basis.get_rotation_quaternion()
			var d := axes*source.get_bone_rest(sc).origin.normalized()
			if a.length_squared()<0.9 or d.length_squared()<0.9: continue
			var q := Quaternion(a,d)
			if q.get_angle()<deg_to_rad(125.0): result[b]=q
		# Carry the lower arm correction into the wrist and foot correction
		# into the toes; unmapped finger bones continue following the hand.
		for pair in [["LowerArm","Hand"],["Foot","Toes"]]:
			var parent := target_bone(target,side+pair[0])
			var child := target_bone(target,side+pair[1])
			if not result.has(parent) or child<0 or target.get_bone_parent(child)!=parent: continue
			var local := target.get_bone_rest(child).basis.get_rotation_quaternion()
			result[child]=(local.inverse()*(result[parent] as Quaternion)*local).normalized()
	return result

