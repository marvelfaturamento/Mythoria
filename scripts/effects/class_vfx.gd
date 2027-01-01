extends RefCounted
## Adapter for four licensed packs. Dynamic loading keeps a procedural fallback
## independently usable while a new installation imports its textures and WAVs.
const Native := preload("res://scripts/effects/magic_fx.gd")
const PATHS := {
	"gold_bolt":"res://assets/BinbunVFX/magic_projectiles/effects/mprojectile_basic/mprojectile_basic_vfx_01.tscn",
	"arrow":"res://assets/BinbunVFX/magic_projectiles/effects/mprojectile_javelin/mprojectile_javelin_vfx_01.tscn",
	"fireball":"res://fx/fireball/fireball.tscn",
	"ice":"res://fx/ice_impact/ice_impact.tscn",
	"lightning":"res://fx/lightning_strike/lightning_strike.tscn",
	"magic_circle":"res://addons/pd_arcane_vfx/effects/Magic_Circle.tscn",
	"sparkles":"res://addons/pd_arcane_vfx/effects/Arcane_Sparkles.tscn",
	"slash":"res://addons/edgeflux_fx/presets/3d/slash_crescent_azure.tscn",
	"hit":"res://addons/edgeflux_fx/presets/3d/hit_spark_steel.tscn",
	"dark_bolt":"res://addons/glyphlux_fx/presets/3d/dark_bolt_orb.tscn",
	"shock":"res://addons/blastlux_fx/presets/3d/shockwave_dust_ring.tscn"
}
static var scenes: Dictionary = {}

static func instance(key: String) -> Node3D:
	if not PATHS.has(key): return null
	if not scenes.has(key):
		if not ResourceLoader.exists(PATHS[key]): return null
		var packed := ResourceLoader.load(PATHS[key]) as PackedScene
		if not packed: return null
		scenes[key] = packed
	return scenes[key].instantiate() as Node3D

static func place(parent: Node3D,key: String,pos: Vector3,scale_factor: float,seconds: float,angle := 0.0) -> Node3D:
	var node := instance(key)
	if not node: return null
	node.name = "ClassEffect_"+key
	node.position = parent.to_local(pos)
	node.scale = Vector3.ONE*scale_factor
	node.rotation.y = angle
	parent.add_child(node)
	node.get_tree().create_timer(seconds).timeout.connect(func():
		if is_instance_valid(node): node.queue_free())
	return node

static func projectile(parent: Node3D,key: String,origin: Vector3,dest: Vector3,color: Color) -> void:
	var imported := instance(key) if key in ["gold_bolt","arrow","fireball"] else null
	if not imported:
		Native.projectile(parent,origin,dest,color)
		return
	var wrapper := Node3D.new()
	wrapper.name = "MagicProjectile"
	parent.add_child(wrapper)
	wrapper.global_position = origin
	wrapper.add_child(imported)
	var dir := dest-origin
	if dir.length_squared()>0.001:
		wrapper.look_at(dest,Vector3.UP if absf(dir.normalized().dot(Vector3.UP))<0.98 else Vector3.FORWARD)
	# Binbun's trail points down local -X. Rotate the model to face -Z.
	if key in ["gold_bolt","arrow"]: imported.rotation.y = -PI/2
	imported.scale = Vector3.ONE*(0.40 if key in ["gold_bolt","arrow"] else 0.64)
	var tw := wrapper.create_tween()
	tw.tween_property(wrapper,"global_position",dest,flight_time(origin,dest))
	if key=="fireball" and imported.has_method("stop"):
		tw.tween_callback(func(): if is_instance_valid(imported): imported.call("stop"))
		tw.tween_interval(0.7)
	tw.tween_callback(wrapper.queue_free)

static func release(parent: Node3D,key: String,origin: Vector3,dest: Vector3,color: Color,radius: float,angle: float) -> void:
	match key:
		"rage":
			impact(parent,dest,Color("d94e49"),"physical")
		"slash","spin","dagger","sap","hammer","bash","poison":
			var slash := place(parent,"slash",origin+Vector3.UP*0.85,0.75 if key in ["dagger","sap","poison"] else 1.0,0.7,angle)
			if slash and key=="spin": slash.rotation.x = 0.15
			impact(parent,dest,color,"physical")
			if key=="hammer":
				place(parent,"shock",dest-Vector3.UP*0.8,0.22,1.1)
				Native.burst(parent,dest-Vector3.UP*0.8,color,1.8,"holy")
			elif key in ["sap","bash"]: place(parent,"hit",dest,0.7,0.8)
			elif key=="poison": Native.burst(parent,dest-Vector3.UP*0.8,color,1.0,"nature")
			elif not slash: Native.burst(parent,dest-Vector3.UP*0.8,color,1.0,"arcane")
		"shock","explosive":
			place(parent,"shock",dest-Vector3.UP*0.8,0.32,1.1)
			Native.burst(parent,dest-Vector3.UP*0.8,color,2.5,"fire")
		"gold_bolt","arrow","fireball","dark_bolt":
			projectile(parent,key,origin,dest,color)
			if key=="fireball":
				parent.get_tree().create_timer(flight_time(origin,dest)).timeout.connect(func():
					if is_instance_valid(parent): impact(parent,dest,color,key))
		"ice":
			projectile(parent,"",origin,dest,color)
			place(parent,"ice",dest,0.72,1.7)
		"lightning":
			place(parent,"lightning",dest-Vector3.UP*0.8,0.75,1.8)
		"holy_circle","holy_nova","heal_gold","heal_green","shield","arcane":
			var circle := place(parent,"magic_circle",dest-Vector3.UP*0.8,clampf(radius*0.38,0.65,1.8),1.2)
			if circle:
				var disc := circle.get_node_or_null("Disc") as MeshInstance3D
				if disc:
					var material := disc.mesh.surface_get_material(0).duplicate() as ShaderMaterial
					material.set_shader_parameter("tint",color)
					disc.material_override = material
			place(parent,"sparkles",dest,0.75,1.1)
			Native.burst(parent,dest-Vector3.UP*0.8,color,radius,"holy")
		"holy_bolt","drain":
			projectile(parent,"dark_bolt" if key=="drain" else "gold_bolt",origin,dest,color)
		"fear","curse":
			var circle := place(parent,"magic_circle",dest-Vector3.UP*0.8,0.65,1.3)
			if not circle: Native.burst(parent,dest-Vector3.UP*0.8,color,1.5,"shadow")
			Native.burst(parent,dest-Vector3.UP*0.8,color,1.3,"shadow")
		"volley":
			projectile(parent,"arrow",origin,dest,color)
		"trap","roots":
			Native.burst(parent,dest-Vector3.UP*0.8,color,2.1,"nature" if key=="roots" else "frost")
			if key=="trap": place(parent,"ice",dest,0.70,1.7)
		_:
			Native.burst(parent,dest-Vector3.UP*0.8,color,radius,"nature" if key in ["nature","regen","spirit"] else "arcane")

static func flight_time(origin: Vector3,dest: Vector3) -> float:
	return clampf(origin.distance_to(dest)*0.026,0.15,0.55)

static func solid(parent: Node3D,mesh: Mesh,color: Color,at: Vector3) -> MeshInstance3D:
	var n:=MeshInstance3D.new()
	n.mesh=mesh
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=color
	mat.metallic=0.6 if color.b>color.r else 0.1
	mat.roughness=0.4
	n.material_override=mat
	n.position=at
	parent.add_child(n)
	return n

static func physical_projectile(parent: Node3D,key: String,origin: Vector3,dest: Vector3,travel: float):
	var wrapper:=Node3D.new()
	wrapper.name="PhysicalProjectile_"+key
	parent.add_child(wrapper)
	wrapper.global_position=origin
	if origin.distance_to(dest)>0.001: wrapper.look_at(dest)
	var obj:=Node3D.new()
	wrapper.add_child(obj)
	if key=="knife":
		var blade:=PrismMesh.new()
		blade.size=Vector3(0.075,0.34,0.022)
		solid(obj,blade,Color("dfe7f2"),Vector3(0,0,-0.17)).rotation.x=-PI/2
		var grip:=BoxMesh.new()
		grip.size=Vector3(0.035,0.035,0.15)
		solid(obj,grip,Color("3c2c3e"),Vector3(0,0,0.07))
	elif key=="axe":
		var handle:=BoxMesh.new()
		handle.size=Vector3(0.055,0.49,0.055)
		solid(obj,handle,Color("795334"),Vector3.ZERO)
		var head:=BoxMesh.new()
		head.size=Vector3(0.28,0.22,0.065)
		solid(obj,head,Color("c1cbd3"),Vector3(0.12,0.18,0))
		var edge:=BoxMesh.new()
		edge.size=Vector3(0.045,0.27,0.075)
		solid(obj,edge,Color("eeeff3"),Vector3(0.26,0.18,0))
	else:
		var shaft:=BoxMesh.new()
		shaft.size=Vector3(0.022,0.022,0.66)
		solid(obj,shaft,Color("ac7849"),Vector3.ZERO)
		var tip:=CylinderMesh.new()
		tip.top_radius=0.0
		tip.bottom_radius=0.041
		tip.height=0.12
		solid(obj,tip,Color("d2e1e6"),Vector3(0,0,-0.39)).rotation.x=-PI/2
		for i in 3:
			var feather:=BoxMesh.new()
			feather.size=Vector3(0.1,0.012,0.13)
			solid(obj,feather,Color("eee3ca"),Vector3(0,0,0.29)).rotation.z=float(i)*TAU/3
	var tw:=wrapper.create_tween().set_parallel(true)
	tw.tween_property(wrapper,"global_position",dest,travel)
	if key in ["axe","knife"]: tw.tween_property(obj,"rotation:z",TAU*2,travel)
	tw.chain().tween_callback(wrapper.queue_free)

static func impact(parent: Node3D,pos: Vector3,color: Color,kind: String):
	# Compact impact centered on the body, never an expanding ground ring.
	if kind=="ice": place(parent,"ice",pos,0.65,1.0)
	if kind=="physical":
		place(parent,"hit",pos,0.75,0.7)
	var fx:=Node3D.new()
	fx.name="ContactImpact"
	parent.add_child(fx)
	fx.global_position=pos
	var tw:=fx.create_tween().set_parallel(true)
	for i in (9 if kind=="physical" else 16):
		var spark:=Native.glow(fx,color.lerp(Color.WHITE,0.45),0.16 if kind=="physical" else 0.27)
		var angle:=float(i)*TAU/13
		tw.tween_property(spark,"position",Vector3(cos(angle)*0.52,randf_range(-0.22,0.55),sin(angle)*0.52),0.24)
		tw.tween_property(spark,"modulate:a",0.0,0.28)
	tw.chain().tween_callback(fx.queue_free)
