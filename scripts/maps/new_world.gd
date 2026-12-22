extends RefCounted
## User-supplied diorama meshes. The actual geometry is collidable, not a
## bounding box. Their streets remain subject to the shape of the source mesh.
const ROOT := "res://assets/new_world/"
const CITY := Vector2(670,207)
const SANCTUARY := Vector2(730,208)
static func build(game: Node3D, name: String, filename: String, center: Vector2, width: float, sink: float, yaw: float) -> Node3D:
	var path:=ROOT+filename
	if not FileAccess.file_exists(path): return null
	var doc:=GLTFDocument.new()
	var state:=GLTFState.new()
	if doc.append_from_file(path,state)!=OK: return null
	var model:=doc.generate_scene(state,30.0,false,false) as Node3D
	if not model: return null
	var root:=Node3D.new()
	root.name=name
	game.add_child(root)
	root.position=Vector3(center.x,game.land_height(center.x,center.y)-sink,center.y)
	root.rotation.y=yaw
	root.add_child(model)
	var bound:=AABB()
	var first:=true
	for node in model.find_children("*","MeshInstance3D",true,false):
		var mesh:=node as MeshInstance3D
		var b:=root.global_transform.affine_inverse()*mesh.global_transform*mesh.get_aabb()
		bound=b if first else bound.merge(b)
		first=false
	if first or bound.size.x<0.01:
		root.free()
		return null
	model.scale*=width/bound.size.x
	for node in model.find_children("*","MeshInstance3D",true,false):
		var mesh:=node as MeshInstance3D
		mesh.create_trimesh_collision()
		for child in mesh.get_children():
			if child is StaticBody3D:
				child.collision_layer=2
				child.collision_mask=0
	return root
