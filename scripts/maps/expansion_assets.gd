extends RefCounted
## Optional locally installed models. Static scene cache avoids repeat parsing.
const ROOT := "res://assets/expansion/"
static var scenes: Dictionary={}

static func spawn(parent: Node3D,category: String,id: String,at: Vector3=Vector3.ZERO,height: float=0.0,yaw: float=0.0,solid:=false) -> Node3D:
	var path := ROOT+category+"/"+id
	var instance: Node3D
	if not scenes.has(path):
		if not FileAccess.file_exists(path): return null
		var doc := GLTFDocument.new()
		var state := GLTFState.new()
		if doc.append_from_file(path,state)!=OK: return null
		var node := doc.generate_scene(state,30.0,false,false) as Node3D
		if not node: return null
		for child in node.find_children("*","Node",true,false): child.owner=node
		var packed := PackedScene.new()
		if packed.pack(node)!=OK:
			node.free()
			return null
		node.free()
		scenes[path]=packed
	instance=(scenes[path] as PackedScene).instantiate() as Node3D
	var holder := Node3D.new()
	holder.name=id.get_basename()
	parent.add_child(holder)
	holder.position=at
	holder.add_child(instance)
	var bounds := AABB()
	var started := false
	var members:=instance.find_children("*","MeshInstance3D",true,false)
	for m in members:
		var mesh := m as MeshInstance3D
		if "_LOD1" in mesh.name or "_LOD2" in mesh.name or "_LOD1" in str(mesh.mesh.resource_name) or "_LOD2" in str(mesh.mesh.resource_name):
			mesh.hide()
			continue
		var b: AABB=holder.global_transform.affine_inverse()*mesh.global_transform*mesh.get_aabb()
		bounds=bounds.merge(b) if started else b
		started=true
	if not started or bounds.size.y<0.001:
		holder.free()
		return null
	var factor := height/bounds.size.y if height>0.0 else 1.0
	instance.scale*=factor
	instance.position.y-=bounds.position.y*factor
	holder.rotation.y=yaw
	if solid:
		# Solid shell: retain the existing walk-in houses for accessible interiors.
		var body:=StaticBody3D.new()
		body.collision_layer=2
		var shape:=CollisionShape3D.new()
		var box:=BoxShape3D.new()
		box.size=bounds.size*factor
		shape.shape=box
		body.position=(bounds.get_center()-Vector3.UP*bounds.position.y)*factor
		holder.add_child(body)
		body.add_child(shape)
	return holder
