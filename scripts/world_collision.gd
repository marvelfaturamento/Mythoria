extends RefCounted
## Explicit simplified colliders for medieval scenery.
## Attach to the visual object's Node3D; dimensions are local units.
static func box(parent: Node3D, dimensions: Vector3, center: Vector3 = Vector3.ZERO, layer: int = 1) -> StaticBody3D:
	var shape := BoxShape3D.new()
	shape.size = dimensions.abs().max(Vector3(0.01, 0.01, 0.01))
	return _attach(parent, shape, center, layer)

static func trunk(parent: Node3D, radius: float, height: float, base: Vector3 = Vector3.ZERO, layer: int = 1) -> StaticBody3D:
	var shape := CylinderShape3D.new()
	shape.radius = maxf(radius, 0.01)
	shape.height = maxf(height, 0.01)
	return _attach(parent, shape, base + Vector3.UP * shape.height * 0.5, layer)

static func _attach(parent: Node3D, shape: Shape3D, center: Vector3, layer: int) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = layer
	body.collision_mask = 0
	var collider := CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)
	parent.add_child(body)
	body.position = center
	return body
