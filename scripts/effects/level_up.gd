extends Node3D
## Transformacao ao subir de nivel. 0 a 0,95 s: o poder se junta, o chao treme
## e pedras sobem. 0,95 s: coluna de luz, onda de choque e raios. Depois a aura
## dourada arde em volta do corpo e se apaga. Um unico no, que se remove so.
const MagicFX := preload("res://scripts/effects/magic_fx.gd")
const CombatFX := preload("res://scripts/effects/combat_fx.gd")
const HIT := 0.95
const LENGTH := 4.2
const GOLD := Color("ffc848")
var hero: Node3D
var clock := 0.0
var struck := false
var aura: Node3D
var beam: MeshInstance3D
var ring: MeshInstance3D
var lamp: OmniLight3D
var bolts: Array[MeshInstance3D] = []
var stones: Array[MeshInstance3D] = []
var bolt_wait := 0.0
var shake := 0.0
var tall := 1.8

static func play(parent: Node3D,target: Node3D,level: int,ui: Node) -> Node3D:
	var old := parent.get_node_or_null("LevelUp")
	if old: old.name = "LevelUpOld";old.queue_free()
	var fx: Node3D = load("res://scripts/effects/level_up.gd").new()
	fx.name = "LevelUp";fx.hero = target;fx.tall = target.model_height
	parent.add_child(fx);fx._build(level,ui)
	return fx

static func _mat(path: String) -> ShaderMaterial:
	var m := ShaderMaterial.new();m.shader = load(path);return m

func _add(mesh: Mesh,material: Material) -> MeshInstance3D:
	var n := MeshInstance3D.new();n.mesh = mesh;n.material_override = material
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(n);return n

func _build(level: int,ui: Node) -> void:
	global_position = hero.global_position
	# Duas laminas de chamas viradas para a camera: uma atras, outra rente na frente.
	aura = Node3D.new();add_child(aura)
	for layer in 2:
		var sheet := QuadMesh.new();sheet.size = Vector2(tall*1.75,tall*1.85);sheet.center_offset = Vector3(0,tall*0.84,0)
		var flame := _add(sheet,_mat("res://scripts/effects/level_aura.gdshader"));flame.reparent(aura,false);flame.custom_aabb = AABB(Vector3(-2,-1,-2)*tall,Vector3(4,4,4)*tall)
		flame.material_override.set_shader_parameter("depth",tall*(-0.42 if layer==0 else 0.40));flame.material_override.set_shader_parameter("front",float(layer))
	var tube := CylinderMesh.new();tube.top_radius = tall*0.62;tube.bottom_radius = tall*0.62;tube.height = 26.0;tube.cap_top = false;tube.cap_bottom = false;tube.radial_segments = 40;tube.rings = 1
	beam = _add(tube,_mat("res://scripts/effects/level_beam.gdshader"));beam.position.y = 13.0;beam.hide()
	var plane := QuadMesh.new();plane.size = Vector2.ONE*2.0
	ring = _add(plane,_mat("res://scripts/effects/level_ring.gdshader"));ring.rotation.x = -PI/2;ring.position.y = 0.10;ring.hide()
	lamp = OmniLight3D.new();lamp.light_color = GOLD;lamp.omni_range = 9.0;lamp.light_energy = 0.0;lamp.position.y = tall*0.7;add_child(lamp)
	var rng := RandomNumberGenerator.new();rng.seed = 11
	var gray := StandardMaterial3D.new();gray.albedo_color = Color("6e675c");gray.roughness = 0.95
	for i in 12:
		var s := SphereMesh.new();s.radial_segments = 5;s.rings = 2;s.radius = rng.randf_range(0.035,0.10);s.height = s.radius*1.5
		var n := _add(s,gray);var a := rng.randf()*TAU;var r := rng.randf_range(0.55,1.5)
		n.position = Vector3(cos(a)*r,0,sin(a)*r);n.set_meta("rise",rng.randf_range(0.5,1.5));n.set_meta("spin",Vector3(rng.randf(),rng.randf(),rng.randf())*5.0);stones.append(n)
	for i in 4:
		var n := _add(ImmediateMesh.new(),_bolt_material());bolts.append(n)
	_sparks(70,1.1,false)
	var sound := AudioStreamPlayer.new();add_child(sound)
	if ResourceLoader.exists("res://assets/audio/subir_nivel.wav"): sound.stream = load("res://assets/audio/subir_nivel.wav");sound.volume_db = -2.0;sound.play()
	if ui: _title(level,ui)

func _bolt_material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new();m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED;m.albedo_color = Color(1.0,0.97,0.78);m.cull_mode = BaseMaterial3D.CULL_DISABLED;m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD;m.disable_fog = true;return m

func _sparks(amount: int,life: float,burst: bool) -> void:
	var p := CPUParticles3D.new();p.amount = amount;p.lifetime = life;p.one_shot = burst;p.explosiveness = 0.9 if burst else 0.0;p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING;p.emission_ring_axis = Vector3.UP;p.emission_ring_radius = 0.9;p.emission_ring_inner_radius = 0.3;p.emission_ring_height = 0.1
	p.direction = Vector3.UP;p.spread = 60.0 if burst else 6.0;p.gravity = Vector3(0,-3.5 if burst else 2.5,0);p.initial_velocity_min = 3.0 if burst else 1.2;p.initial_velocity_max = 8.0 if burst else 3.4;p.scale_amount_min = 0.4;p.scale_amount_max = 1.3
	var g := Gradient.new();g.set_color(0,Color(1,0.96,0.72));g.set_color(1,Color(1,0.55,0.08,0));p.color_ramp = g
	var q := QuadMesh.new();q.size = Vector2(0.07,0.20);var m := StandardMaterial3D.new();m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED;m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD;m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA;m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES;m.vertex_color_use_as_albedo = true
	var host := Node3D.new();m.albedo_texture = MagicFX.glow(host,Color.WHITE,1.0).texture;host.free()
	q.material = m;p.mesh = q;add_child(p);p.emitting = true
	if not burst: p.set_meta("steady",true)

func _title(level: int,ui: Node) -> void:
	var box := Control.new();box.name = "LevelTitle";box.mouse_filter = Control.MOUSE_FILTER_IGNORE;box.position = Vector2(340,150);box.size = Vector2(600,130);box.pivot_offset = box.size*0.5;box.modulate.a = 0.0;ui.add_child(box)
	for row in [["NÍVEL %d"%level,64,0,Color("ffe7a0")],["Seu poder despertou",20,84,Color("f6efe0")]]:
		var l := Label.new();l.text = row[0];l.size = Vector2(600,80);l.position.y = row[2];l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER;l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var serif := SystemFont.new();serif.font_names = PackedStringArray(["Georgia","Times New Roman"]);l.add_theme_font_override("font",serif)
		l.add_theme_font_size_override("font_size",row[1]);l.add_theme_color_override("font_color",row[3]);l.add_theme_color_override("font_outline_color",Color("5a2c05"));l.add_theme_constant_override("outline_size",12 if row[1]>40 else 6);box.add_child(l)
	var tw := box.create_tween();tw.tween_interval(HIT)
	tw.tween_callback(func(): box.scale = Vector2.ONE*2.0)
	tw.tween_property(box,"modulate:a",1.0,0.10);tw.parallel().tween_property(box,"scale",Vector2.ONE,0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(2.1);tw.tween_property(box,"modulate:a",0.0,0.5);tw.tween_callback(box.queue_free)

func _strike() -> void:
	struck = true;beam.show();ring.show();shake = 0.20;_sparks(120,1.3,true)
	CombatFX.flash(hero.find_children("*","MeshInstance3D",true,false),Color("fff0b0"),1.0,0.9)

## Raio em ziguezague, feito de duas fitas cruzadas.
func _zap(mesh: ImmediateMesh) -> void:
	mesh.clear_surfaces();var a := randf()*TAU;var r := tall*randf_range(0.30,0.55)
	var from := Vector3(cos(a)*r,randf_range(0.0,0.5)*tall,sin(a)*r);a += randf_range(0.8,2.2);var to := Vector3(cos(a)*r*1.25,randf_range(0.6,1.5)*tall,sin(a)*r*1.25)
	var pts: Array[Vector3] = []
	for i in 9: pts.append(from.lerp(to,i/8.0)+Vector3(randf()-0.5,randf()-0.5,randf()-0.5)*0.26*(1.0 if i>0 and i<8 else 0.0))
	for side in [Vector3.UP,Vector3.RIGHT]:
		mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in pts.size():
			var w: Vector3 = side*0.018*(1.0-absf(i/8.0-0.5)*1.5);mesh.surface_add_vertex(pts[i]-w);mesh.surface_add_vertex(pts[i]+w)
		mesh.surface_end()

func _process(dt: float) -> void:
	clock += dt
	if not is_instance_valid(hero): queue_free();return
	global_position = hero.global_position
	if clock>=HIT and not struck: _strike()
	var build := clampf(clock/HIT,0.0,1.0);var after := maxf(0.0,clock-HIT);var fade := 1.0-smoothstep(2.1,LENGTH-HIT,after)
	var power := (0.25+0.55*build if not struck else 1.15)*fade
	for flame in aura.get_children(): flame.material_override.set_shader_parameter("power",power);flame.material_override.set_shader_parameter("clock",clock)
	aura.scale = Vector3.ONE*(0.72+0.28*build+(0.22*exp(-after*3.0) if struck else 0.0))
	if struck:
		beam.material_override.set_shader_parameter("power",exp(-after*1.25)*1.25*fade);var wide := 0.35+0.65*minf(after*9.0,1.0);beam.scale = Vector3(wide,1,wide)
		ring.scale = Vector3.ONE*(0.6+7.0*(1.0-exp(-after*3.2)));ring.material_override.set_shader_parameter("power",exp(-after*2.0)*1.4)
	lamp.light_energy = (1.2*build if not struck else 5.0*exp(-after*1.6)+1.6)*fade
	bolt_wait -= dt
	if bolt_wait<=0.0:
		bolt_wait = 0.055
		for b in bolts:
			b.visible = randf()<(0.25+0.6*build)*fade
			if b.visible: _zap(b.mesh)
	for s in stones:
		var up: float = s.get_meta("rise")*(build*0.7 if not struck else maxf(0.0,0.7+after*1.6-after*after*3.4));s.position.y = maxf(0.02,up);s.rotation += Vector3(s.get_meta("spin"))*dt*(1.0 if up>0.03 else 0.0)
	shake = maxf(0.0,(0.035*build if not struck else shake-dt*0.28))
	var cam := get_viewport().get_camera_3d()
	if cam: cam.h_offset = randf_range(-1,1)*shake;cam.v_offset = randf_range(-1,1)*shake
	if after>2.0:
		for c in get_children():
			if c is CPUParticles3D: c.emitting = false
	if clock>=LENGTH: queue_free()

func _exit_tree() -> void:
	var cam := get_viewport().get_camera_3d() if get_viewport() else null
	if cam: cam.h_offset = 0.0;cam.v_offset = 0.0
