extends RefCounted
## Ground-conforming textured paths. No collision: the original terrain is the floor.
const PATH_TEXTURE := "res://terrain mat/ground text/path-packed_albedo_height.png"
const STEP := 0.40
const CROSS := 10
const LIFT := 0.035
const MAX_GRADE := 0.82

static func build(parent: Node3D, origin: Vector2, routes: Array, height_at: Callable, width: float=3.0) -> MeshInstance3D:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var triangles := 0
	for route in routes:
		if route.size()<2: continue
		var samples := PackedVector2Array()
		# Smooth turns using Catmull-Rom, retaining the requested waypoints.
		for i in range(route.size()-1):
			var a: Vector2 = origin+route[maxi(0,i-1)]
			var b: Vector2 = origin+route[i]
			var c: Vector2 = origin+route[i+1]
			var d: Vector2 = origin+route[mini(route.size()-1,i+2)]
			var steps := maxi(2,ceili(b.distance_to(c)/STEP))
			for j in steps:
				var t := float(j)/steps
				samples.append(0.5*((2.0*b)+(-a+c)*t+(2.0*a-5.0*b+4.0*c-d)*t*t+(-a+3.0*b-3.0*c+d)*t*t*t))
		samples.append(origin+route[-1])
		var rows: Array[PackedVector3Array] = []
		for j in samples.size():
			var direction := (samples[mini(j+1,samples.size()-1)]-samples[maxi(j-1,0)]).normalized()
			var side := Vector2(-direction.y,direction.x)*width*0.5
			var row := PackedVector3Array()
			for k in CROSS+1:
				var p := samples[j]+side*(float(k)/CROSS*2.0-1.0)
				var h: float = height_at.call(p.x,p.y)
				row.append(Vector3(p.x,h+LIFT,p.y))
			rows.append(row)
		for j in range(rows.size()-1):
			for k in CROSS:
				var v := [rows[j][k],rows[j+1][k],rows[j][k+1],rows[j+1][k+1]]
				if not _safe_cell(v): continue
				var uv2 := [Vector2(float(k)/CROSS,_end_fade(j,rows.size())),Vector2(float(k)/CROSS,_end_fade(j+1,rows.size())),Vector2(float(k+1)/CROSS,_end_fade(j,rows.size())),Vector2(float(k+1)/CROSS,_end_fade(j+1,rows.size()))]
				for index in [0,1,2,1,3,2]:
					surface.set_uv(Vector2(v[index].x,v[index].z)*0.5)
					surface.set_uv2(uv2[index])
					surface.add_vertex(v[index])
				triangles+=2
	if triangles==0: return null
	surface.generate_normals()
	var instance := MeshInstance3D.new()
	instance.name="RegionalRoads"
	instance.mesh=surface.commit()
	instance.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var shader := Shader.new()
	shader.code = "shader_type spatial; render_mode cull_disabled, depth_draw_never; uniform sampler2D dirt : source_color, filter_linear_mipmap, repeat_enable; uniform bool has_dirt = false; void fragment(){ float edge = min(UV2.x,1.0-UV2.x); float noise = fract(sin(dot(floor(UV*48.0),vec2(127.1,311.7)))*43758.5453); ALBEDO = has_dirt ? texture(dirt,UV).rgb*0.92 : mix(vec3(0.26,0.21,0.15),vec3(0.47,0.37,0.25),noise); ROUGHNESS=1.0; ALPHA = smoothstep(0.015,0.20,edge+(noise-0.5)*0.065)*UV2.y; }"
	var material := ShaderMaterial.new()
	material.shader=shader
	if ResourceLoader.exists(PATH_TEXTURE):
		material.set_shader_parameter("dirt",load(PATH_TEXTURE))
		material.set_shader_parameter("has_dirt",true)
	instance.material_override=material
	parent.add_child(instance)
	return instance

static func _end_fade(i: int,count: int) -> float:
	return smoothstep(0.0,5.0,float(mini(i,count-1-i)))

static func _safe_cell(v: Array) -> bool:
	for p in v:
		if not p.is_finite(): return false
	for edge in [[0,1],[0,2],[1,3],[2,3]]:
		var a: Vector3=v[edge[0]]
		var b: Vector3=v[edge[1]]
		var run := Vector2(a.x-b.x,a.z-b.z).length()
		if absf(a.y-b.y)>maxf(0.12,run*MAX_GRADE): return false
	return true
