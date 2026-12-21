extends RefCounted
## Builds a single batched road mesh from regional waypoints.
## height_at must return NAN outside the loaded terrain.
static func build(parent: Node3D, origin: Vector2, routes: Array, height_at: Callable, width: float = 3.0) -> MeshInstance3D:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var triangles := 0
	for route in routes:
		for i in range(route.size()-1):
			var a: Vector2 = origin + route[i]
			var b: Vector2 = origin + route[i+1]
			var direction := (b-a).normalized()
			if direction.is_zero_approx():
				continue
			var side := Vector2(-direction.y,direction.x)*width*0.5
			var steps := maxi(1,ceili(a.distance_to(b)))
			for j in range(steps):
				var p := a.lerp(b,float(j)/steps)
				var q := a.lerp(b,float(j+1)/steps)
				var vertices := PackedVector3Array()
				for point in [p-side,p+side,q-side,q+side]:
					var h: float = height_at.call(point.x,point.y)
					if not is_finite(h):
						break
					vertices.append(Vector3(point.x,h+0.06,point.y))
				if vertices.size()!=4:
					continue
				for index in [0,2,1,1,2,3]:
					surface.add_vertex(vertices[index])
				triangles += 2
	if triangles == 0:
		return null
	surface.generate_normals()
	var instance := MeshInstance3D.new()
	instance.name = "RegionalRoads"
	instance.mesh = surface.commit()
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("#9b8060")
	material.roughness = 1.0
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	instance.material_override = material
	parent.add_child(instance)
	return instance
