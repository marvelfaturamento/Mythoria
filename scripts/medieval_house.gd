extends Node3D
const Collision = preload("res://scripts/world_collision.gd")

@export var width: float = 7.0
@export var depth: float = 6.0
@export var wall_height: float = 3.5
@export var roof_height: float = 2.0
@export var doorway: float = 1.5

func _ready() -> void:
	var w := maxf(width, 4.0)
	var d := maxf(depth, 4.0)
	var h := maxf(wall_height, 3.0)
	var door := clampf(doorway, 1.2, w - 1.0)
	var stone := Color("#a69b85")
	var timber := Color("#59402e")
	var tile := Color("#85483a")
	_block(Vector3(w, 0.25, d), Vector3(0, -0.125, 0), stone, true)
	_block(Vector3(w, h, 0.3), Vector3(0, h/2, -d/2), stone, true)
	for side in [-1.0, 1.0]:
		_block(Vector3(0.3, h, d), Vector3(side*w/2, h/2, 0), stone, true)
		var span := (w-door)/2
		_block(Vector3(span, h, 0.3), Vector3(side*(door/2+span/2), h/2, d/2), stone, true)
		for z in [-d/2, d/2]:
			_block(Vector3(0.24, h, 0.24), Vector3(side*w/2, h/2, z), timber, false)
		_block(Vector3(0.2, h, 0.4), Vector3(side*door/2, h/2, d/2), timber, false)
	_block(Vector3(door, h-2.3, 0.3), Vector3(0, (h+2.3)/2, d/2), stone, true)
	for z in [-d/2, d/2]:
		_block(Vector3(w+0.3, 0.25, 0.38), Vector3(0,h-0.12,z), timber, false)
	var rise := maxf(roof_height, 0.8)
	var run := w/2+0.45
	var angle := atan2(rise, run)
	var slope := sqrt(run*run+rise*rise)
	for side in [-1.0, 1.0]:
		var roof := Node3D.new()
		add_child(roof)
		roof.position = Vector3(side*run/2, h+rise/2, 0)
		roof.rotation.z = -side*angle
		_piece(roof, Vector3(slope,0.18,d+0.9), Vector3.ZERO,tile,true)
		for i in range(1, 9):
			_piece(roof,Vector3(0.06,0.06,d+0.9),Vector3(-slope/2+slope*i/9.0,0.12,0),tile.darkened(0.15),false)
	_gable(w,d,h,rise,stone)

func _gable(w: float,d: float,h: float,rise: float,color: Color) -> void:
	for side in [-1.0,1.0]:
		var z: float = float(side)*d/2
		var mesh := ImmediateMesh.new()
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES,mat)
		mesh.surface_add_vertex(Vector3(-w/2,h,z))
		mesh.surface_add_vertex(Vector3(w/2,h,z))
		mesh.surface_add_vertex(Vector3(0,h+rise,z))
		mesh.surface_end()
		var instance := MeshInstance3D.new()
		instance.mesh = mesh
		add_child(instance)

func _block(size: Vector3, center: Vector3, color: Color, solid: bool) -> void:
	_piece(self,size,center,color,solid)

func _piece(parent: Node3D,size: Vector3,center: Vector3,color: Color,solid: bool) -> void:
	var instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.9
	mesh.material = material
	instance.mesh = mesh
	parent.add_child(instance)
	instance.position = center
	if solid:
		Collision.box(parent,size,center)
