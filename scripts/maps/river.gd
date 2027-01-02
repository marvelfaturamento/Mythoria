extends Node3D
## Water surface, depth query and positional ambience share the same terrain.
const LEVEL := 8.85
const STEP := 2
const HEARING_RANGE := 26.0
const WATER_SHADER := preload("res://scripts/maps/river.gdshader")
var floor_height: Callable
var wet_cells: Array[Vector2] = []
var fish: Array[Dictionary] = []
var audio: AudioStreamPlayer3D
var audio_elapsed := 1.0
var elapsed := 0.0
var active := false

func setup(forest_root: Node3D, height_query: Callable) -> void:
	name = "CrystalRiver"
	forest_root.add_child(self)
	floor_height = height_query
	var old_water := forest_root.get_node_or_null("Terrain3D/Water") as Node3D
	if old_water: old_water.hide()
	var original := forest_root.get_node_or_null("Terrain3D/ForestAudio/River")
	var stream: AudioStream
	if original:
		for source in original.find_children("*","AudioStreamPlayer3D",true,false):
			if not stream: stream = source.stream
			source.stop()
			source.autoplay = false
			source.stream = null
	var surface := MeshInstance3D.new()
	surface.name = "WaterSurface"
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Cache the elevations once: render only cells touched by the water.
	var grid := {}
	for z in range(0,257,STEP):
		for x in range(0,257,STEP):
			grid[Vector2i(x,z)] = depth_at(Vector2(x,z))
	for z in range(0,256,STEP):
		for x in range(0,256,STEP):
			var corners := [Vector2i(x,z),Vector2i(x+STEP,z),Vector2i(x,z+STEP),Vector2i(x+STEP,z+STEP)]
			var depths := [grid[corners[0]],grid[corners[1]],grid[corners[2]],grid[corners[3]]]
			if depths.max() <= 0.0: continue
			var center := Vector2(x+STEP*0.5,z+STEP*0.5)
			if depth_at(center)>0.1: wet_cells.append(center)
			for i in [0,1,2,1,3,2]:
				var q: Vector2i = corners[i]
				st.set_normal(Vector3.UP)
				st.set_tangent(Plane(1,0,0,1))
				st.set_uv(Vector2(q)*0.15)
				st.set_color(Color(clampf(depths[i]/4.0,0.0,1.0),0,0,1))
				st.add_vertex(Vector3(q.x,LEVEL,q.y))
	if not wet_cells.is_empty():
		var mat := ShaderMaterial.new()
		mat.shader = WATER_SHADER
		surface.mesh = st.commit()
		surface.material_override = mat
		surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(surface)
	if stream:
		audio = AudioStreamPlayer3D.new()
		audio.name = "LocalizedRiver"
		audio.stream = stream
		audio.unit_size = 5.0
		audio.max_distance = HEARING_RANGE
		audio.volume_db = -80.0
		add_child(audio)
		audio.finished.connect(func(): if active and not audio.stream_paused: audio.play())
	_make_fish()

func depth_at(p: Vector2) -> float:
	if p.x<0 or p.y<0 or p.y>255 or (p.x>255 and p.x<790) or p.x>1022: return 0.0 # do outro lado comeca o mar
	var h: float = floor_height.call(p.x,p.y)
	return maxf(0.0,LEVEL-h) if is_finite(h) else 0.0

func surface_at(p: Vector3) -> float:
	return LEVEL if depth_at(Vector2(p.x,p.z))>0.07 else NAN

func set_active(value: bool) -> void:
	active = value
	visible = value
	if audio:
		audio.stop()
		audio.volume_db = -80.0
	audio_elapsed = 1.0

func tick(dt: float, listener: Vector3) -> void:
	if not active: return
	elapsed += dt
	audio_elapsed += dt
	if audio and audio_elapsed>=0.16:
		audio_elapsed = 0.0
		var closest := Vector3.ZERO
		var distance := INF
		for cell in wet_cells:
			var q := Vector3(cell.x,LEVEL,cell.y)
			var d := listener.distance_squared_to(q)
			if d<distance:
				closest = q
				distance = d
		distance = sqrt(distance)
		if distance>=HEARING_RANGE:
			audio.stop()
		else:
			audio.position = closest
			audio.volume_db = linear_to_db(maxf(0.001,1.0-smoothstep(3.0,HEARING_RANGE,distance)))-5.0
			if not audio.playing: audio.play()
	for f in fish:
		var node: Node3D = f.node
		var t := elapsed*float(f.speed)+float(f.phase)
		var center: Vector2 = f.center
		var q := center+Vector2(cos(t),sin(t))*float(f.radius)
		var depth := depth_at(q)
		if depth>0.65:
			var target := Vector3(q.x,LEVEL-minf(depth-0.24,0.45+0.14*sin(t*1.3)),q.y)
			var movement := target-node.position
			if movement.length()>0.001:
				node.rotation.y = atan2(movement.x,movement.z)
				node.position = target
		f.tail.rotation.y = sin(elapsed*11.0+float(f.phase))*0.40

func _make_fish() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5307
	var candidates: Array[Vector2] = []
	for cell in wet_cells:
		if depth_at(cell)>1.2 and depth_at(cell+Vector2(1.7,0))>0.8 and depth_at(cell-Vector2(1.7,0))>0.8 and depth_at(cell+Vector2(0,1.7))>0.8 and depth_at(cell-Vector2(0,1.7))>0.8:
			candidates.append(cell)
	if candidates.is_empty(): return
	# Prefer locations close to the existing central crossing, not map edges.
	candidates.sort_custom(func(a,b): return a.distance_squared_to(Vector2(140,125))<b.distance_squared_to(Vector2(140,125)))
	var body := SphereMesh.new()
	body.radial_segments = 16
	body.rings = 8
	var silver := StandardMaterial3D.new()
	silver.albedo_color = Color("829b88")
	silver.metallic = 0.24
	silver.roughness = 0.32
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color("243e39")
	dark.cull_mode = BaseMaterial3D.CULL_DISABLED
	var eye_mat := StandardMaterial3D.new()
	eye_mat.albedo_color = Color("101b19")
	for i in range(24):
		var center := candidates[mini(candidates.size()-1,int(i/3)*maxi(1,mini(60,int(candidates.size()/8))))]
		var node := Node3D.new()
		node.name = "RiverFish_%02d"%i
		add_child(node)
		node.position = Vector3(center.x,LEVEL-0.5,center.y)
		node.scale = Vector3.ONE*rng.randf_range(0.75,1.25)
		_piece(node,body,silver,Vector3.ZERO,Vector3(0.12,0.16,0.39))
		for side in [-1,1]:
			_piece(node,body,eye_mat,Vector3(0.047*side,0.03,0.116),Vector3.ONE*0.025)
		var pivot := Node3D.new()
		node.add_child(pivot)
		pivot.position.z = -0.16
		_fin(pivot,dark,[Vector3.ZERO,Vector3(0,0.09,-0.14),Vector3(0,0,-0.09),Vector3(0,-0.09,-0.14)])
		_fin(node,dark,[Vector3(0,0.065,0.09),Vector3(0,0.14,-0.015),Vector3(0,0.06,-0.095)])
		fish.append({"node":node,"tail":pivot,"center":center,"speed":rng.randf_range(0.25,0.5),"phase":rng.randf_range(0,TAU),"radius":rng.randf_range(0.7,1.6)})

func _piece(parent: Node3D, mesh: Mesh, mat: Material, p: Vector3, s: Vector3) -> void:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = mat
	parent.add_child(part)
	part.position = p
	part.scale = s

func _fin(parent: Node3D, mat: Material, points: Array) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(1,points.size()-1):
		for j in [0,i,i+1]: st.add_vertex(points[j])
	st.generate_normals()
	var part := MeshInstance3D.new()
	part.mesh = st.commit()
	part.material_override = mat
	parent.add_child(part)
	return part
