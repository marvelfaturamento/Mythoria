extends Node3D
## Visual NPC adapter. Independent of the player-character controller.
const Shared := preload("res://scripts/characters/shared_animations.gd")
var skeleton: Skeleton3D
var animation_player: AnimationPlayer
var model: Node3D
var library: AnimationLibrary
var current := ""

func setup(path: String) -> bool:
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	if doc.append_from_file(path,state)!=OK: return false
	var instance := doc.generate_scene(state,30.0,false,false) as Node3D
	if not instance: return false
	var rigs := instance.find_children("*","Skeleton3D",true,false)
	if rigs.size()!=1 or not Shared.compatible(rigs[0],true):
		instance.free()
		return false
	if model: model.free()
	model=instance
	current=""
	add_child(model)
	skeleton=rigs[0]
	animation_player=AnimationPlayer.new()
	animation_player.name="NPCAnimations"
	model.add_child(animation_player)
	animation_player.root_node=NodePath("..")
	library=AnimationLibrary.new()
	animation_player.add_animation_library(&"corvino",library)
	return play_clip("Idle",0.0)

func play_clip(name: String, blend := 0.15, restart := false) -> bool:
	if not is_instance_valid(animation_player): return false
	if current==name and animation_player.is_playing() and not restart: return true
	var source: String = Shared.ALIASES.get(name,name)
	if not library.has_animation(name):
		var clip := Shared.retarget(source,skeleton,animation_player)
		if not clip: return false
		if name in ["Idle","Walk","Run","CombatIdle","Backpedal"]: clip.loop_mode=Animation.LOOP_LINEAR
		library.add_animation(name,clip)
	if restart: animation_player.stop()
	animation_player.play("corvino/"+name,blend)
	current=name
	return true
