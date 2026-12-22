extends RefCounted
## Optional local Terrain3D scene. The original valley remains the fallback.
const SCENE := "res://forest_world.tscn"
const SPAWN := Vector3(116.5, 0, 97.25)
const MIN_COORD := 4.0
const MAX_COORD := 250.0
var max_x: float = MAX_COORD
var node: Node3D
var terrain: Node3D
var river: Node3D
const River := preload("res://scripts/maps/river.gd")

func load_map(parent: Node3D) -> bool:
	if "--mapa-original" in OS.get_cmdline_user_args(): return false
	if not FileAccess.file_exists("res://forest_local.txt"): return false
	if not ClassDB.class_exists("Terrain3D") or not ResourceLoader.exists(SCENE):
		push_warning("Floresta: execute a importação no Godot. Usando o mapa original.")
		return false
	var packed := ResourceLoader.load(SCENE) as PackedScene
	if not packed: return false
	node = packed.instantiate() as Node3D
	if not node: return false
	terrain = node.get_node_or_null("Terrain3D") as Node3D
	if not terrain:
		node.free()
		node = null
		return false
	parent.add_child(node)
	var y := height(SPAWN.x, SPAWN.z)
	if not is_finite(y):
		node.free()
		node = null
		terrain = null
		push_warning("Floresta: dados do terreno indisponíveis. Usando mapa original.")
		return false
	river = River.new()
	river.setup(node,height)
	set_active(false)
	return true

func set_active(active: bool) -> void:
	if not is_instance_valid(node): return
	node.visible = active
	for audio in node.find_children("*","AudioStreamPlayer3D",true,false):
		audio.stream_paused = not active
	if river: river.set_active(active)

func height(x: float, z: float) -> float:
	if not is_instance_valid(terrain): return NAN
	var data: Object = terrain.get("data")
	if not data: return NAN
	return float(data.call("get_height", Vector3(x,0,z)))

func clamp_position(p: Vector3) -> Vector3:
	p.x = clampf(p.x, MIN_COORD, max_x)
	p.z = clampf(p.z, MIN_COORD, MAX_COORD)
	return p

func floor_at(p: Vector3, reference_y: float, space: PhysicsDirectSpaceState3D) -> float:
	var y := height(p.x,p.z)
	if not is_finite(y): return y
	# Solid geometry (bridges/rocks) may be slightly above the terrain.
	var query := PhysicsRayQueryParameters3D.create(
		Vector3(p.x, reference_y+0.55, p.z), Vector3(p.x, minf(reference_y-3.0,y-0.2),p.z),2)
	var hit := space.intersect_ray(query)
	if not hit.is_empty() and hit.normal.y > 0.55:
		y = maxf(y, hit.position.y)
	return y
