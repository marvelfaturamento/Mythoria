extends Node3D
const Collision = preload("res://scripts/world_collision.gd")
var deposits: Array[Dictionary] = []
func _ready() -> void:
	var rock := Color("#55534e")
	var wood := Color("#62462e")
	for i in range(6):
		var z := -float(i)*4.0
		for side in [-1.0,1.0]:
			piece(Vector3(side*3.0,2.0,z),Vector3(1.0,4.0,4.1),rock)
			piece(Vector3(side*2.45,1.8,z),Vector3(0.25,3.6,0.35),wood)
		piece(Vector3(0,4.1,z),Vector3(7.0,0.7,4.1),rock)
		piece(Vector3(0,3.65,z),Vector3(5.2,0.3,0.35),wood)
		if i%2==1:
			var lamp := OmniLight3D.new()
			lamp.position = Vector3(2.0,2.7,z)
			lamp.light_color = Color("#ffc37c")
			lamp.omni_range = 7.0
			lamp.light_energy = 1.4
			add_child(lamp)
			var kind: String = ["copper","tin","iron"][int(i/2)]
			var ore := MeshInstance3D.new()
			var mesh := SphereMesh.new()
			mesh.radius = 0.45
			mesh.height = 0.65
			mesh.radial_segments = 7
			mesh.rings = 4
			var mat := StandardMaterial3D.new()
			mat.albedo_color = [Color("#b66e42"),Color("#aab8b6"),Color("#777e91")][int(i/2)]
			mesh.material = mat
			ore.mesh = mesh
			ore.position = Vector3(-2.1,0.4,z)
			add_child(ore)
			deposits.append({"node":ore,"kind":kind,"remaining":3})
	piece(Vector3(0,2,-22.5),Vector3(7,4,1),rock)
func piece(center: Vector3, dimensions: Vector3, color: Color) -> void:
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.95
	mesh.material = mat
	var node := MeshInstance3D.new()
	node.mesh = mesh
	add_child(node)
	node.position = center
	Collision.box(self,dimensions,center,2)
