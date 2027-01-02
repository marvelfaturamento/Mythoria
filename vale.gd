extends Node3D

const UnitFrame := preload("res://scripts/ui/unit_frame.gd")
const WorldIcons := preload("res://scripts/ui/world_icons.gd")
const Backpack := preload("res://scripts/ui/backpack.gd")
const Skills := preload("res://scripts/combat/class_skills.gd")
const Timing := preload("res://scripts/combat/action_timing.gd")
const SaveStore := preload("res://scripts/save_store.gd")
const ClassVFX := preload("res://scripts/effects/class_vfx.gd")
const CombatFX := preload("res://scripts/effects/combat_fx.gd")
const WeaponTrail := preload("res://scripts/effects/weapon_trail.gd")
const Legendaries := preload("res://scripts/combat/legendaries.gd")
const HomeBuilder := preload("res://scripts/maps/city/house.gd")
const StoneCity := preload("res://scripts/maps/city/stone_city.gd")
const Scenery := preload("res://scripts/maps/scenery.gd")
const Port := preload("res://scripts/maps/coast/port.gd")
const Ocean := preload("res://scripts/maps/coast/ocean.gd")
const MagicFX := preload("res://scripts/effects/magic_fx.gd")
const ItemCatalog := preload("res://scripts/characters/item_catalog.gd")
const EquipmentPanel := preload("res://scripts/ui/equipment_panel.gd")
const AdminCatalog := preload("res://scripts/ui/admin_catalog.gd")
const ItemIcons := preload("res://scripts/ui/item_icons.gd")
const Model = preload("res://scripts/characters/character_model.gd")
const BossModel = preload("res://scripts/bosses/boss_model.gd")
const BossMoves = preload("res://scripts/bosses/boss_moves.gd")
const Appearance = preload("res://scripts/characters/appearance.gd")
const EquipmentVisuals = preload("res://scripts/characters/equipment_visuals.gd")
const Spells = preload("res://scripts/spell_bar.gd")
const Forest = preload("res://scripts/maps/forest_map.gd")
const ExpansionAssets = preload("res://scripts/maps/expansion_assets.gd")
const Routine := preload("res://scripts/characters/npc_routine.gd")
const NPCVisual = preload("res://scripts/characters/npc_model.gd")
var forest: Forest
var world_expansion: RefCounted
var merchant_stations: Array[Node3D] = []
var forge_stations: Array[Node3D] = []
var spawn_point := Vector3.ZERO
const STAGE_Y = 70.0
const SEXES = ["M","F"]
const TYPES = ["Masculino", "Feminino"]
const PREVIEW = [&"Idle", &"Walk", &"Run", &"Attack_Punch", &"Cast_Spell"]
const ATTACKS = [&"Attack_Punch", &"Attack_Slap", &"Attack_Kick"]
const PORTRAITS = "res://retratos.png"
const CAP = ["a52c41","175790","297560","643593","272539"]
const GOLD = "eab464"
const DARK = "202538"
const ICE = "75ffff"
var hero: Model
var sex = "M"
var preview = 0
var preview_buttons = []
var animation_picker: OptionButton
var shared_preview := false
var body_button: Button
var body_panel: Panel
const LOOK_TABS := ["Cabelo","Barba","Olhos","Pele","Marcas"]
var look_buttons: Array[Button] = []
var look_tab := ""
const SOCIAL_ACTIONS = [
	["Dançar", "Dance", true], ["Dança livre", "Freestyle dance", true],
	["Twist", "The twist", true], ["Lindy hop", "Lindy hop", true],
	["Breakdance", "Breakdance with flips", true], ["Passos de breakdance", "Breakdance footwork", true],
	["Balé", "Ballet_ side arabesque_ turn step", true], ["Cruzar os braços", "Arms folded", true],
	["Relaxar", "Relax on the ground", false], ["Sentar e levantar", "Sit down and get up", false],
	["Negar com a cabeça", "Shaking head no", false], ["Beber", "Drink and take a break", false]
]
var social_panel: Panel
var social_clip: StringName = &""
var hud_elapsed := 0.0
var last_clouds := -1.0
var last_game_cursor := -1
var performance_label: Label
var performance_elapsed := 0.0
var performance_peak := 0.0
var social_button: Button
var bag_buttons: Array[Button] = []
var bag_icon: Texture2D
var empty_bag_icon: Texture2D
var sex_buttons = []
var thumbnails = []
var atlas_texture: Texture2D
var entry: Button
var spell_bar: Spells
var velocity = Vector3.ZERO
var action_time = 0.0
# Seconds of preparation, by class and ability. Zero means immediate.
var casting_slot := -1
var cast_remaining := 0.0
var cast_duration := 0.0
var cast_target = null
var cast_panel: Panel
var cast_progress: ProgressBar
var cast_label: Label
var cast_fx: Node3D
var cast_orbs: Array[Node3D] = []
var cast_sparks: Array[MeshInstance3D] = []
var cast_ring: MeshInstance3D
var cast_halos: Array[Sprite3D] = []
var melee_cd = 0.0
var combo = 0
var respawn_time = 0.0
var camera_arm = 6.0
var face_view = false
var detail_button
var dais
var studio
var key_light
var edge_light
var pointer_origin = Vector2.ZERO
var dragging = false
var cam = Camera3D.new()
var sun = DirectionalLight3D.new()
var ui = CanvasLayer.new()
var mats = {}
var mobs = []
var residents: Array[Dictionary] = []
var blocks = []
var race = 0
var dye = 1
var selected_class = 1
var combat_epoch := 0
const CLASSES = Skills.CLASSES
const CLASS_DESC = ["Combate físico","Juramento da Luz","Magia elemental","Combate à distância","Furtividade e agilidade","Cura e suporte","Magia sombria","Magia da natureza"]
var class_description: Label
var menu = true
var face = 0.0
var auto_run = false
var hold_left = false
var hold_right = false
var combat_target = null
var selected_target = null
var selected_npc: Dictionary = {}
var selection_ring: MeshInstance3D
var selection_material: StandardMaterial3D
var portrait_target = null
var player_frame: UnitFrame
var target_frame: UnitFrame
var combat_cursor: ImageTexture
var combat_time := 0.0
var moved = 0.0
var yaw = 0.0
var pitch = 0.3
var zoom = 6.0
var vy = 0.0
var grounded := true
## Flexao antes do impulso, e se o corpo saiu do chao em movimento.
const JUMP_WINDUP := 0.075
const RUN_JUMP_WINDUP := 0.04
const JUMP_SPEED := 7.0
var jump_windup := 0.0
var leaping := false
const BREATH_MAX := 30.0
var swimming := false
var underwater := false
var scenery: Node3D
var stone_city: Node3D
var port: Node3D
var sea_warning := 0.0
var homes: Array = []
var home_plots: Array = []
var homes_check := 0.0
var wade_distance := 0.0
var swim_ripple := 0.0
var camera_shake := 0.0
var weapon_trail: Node3D
var hurt_veil: ColorRect
var hurt_tween: Tween
var breath := BREATH_MAX
var dive_depth := 0.0
var breath_panel: Panel
var breath_progress: ProgressBar
var breath_label: Label
const GROUND_SNAP := 0.40
var clock = 0.0
var hp = 120.0
var mp = 100.0
var cd = [0.0,0.0,0.0,0.0,0.0,0.0,0.0,0.0,0.0,0.0]
var xp = 0
var kills = 0
var boss = false
var gear = 0
var info
var quest
var notice
var quest_station: Node3D
var city_quest_stage: int = 0
var city_quest_kills: int = 0
var supply_quest_stage: int = 0
var merchant_station: Node3D
var forge_station: Node3D
var herb_nodes: Array[Dictionary] = []
var mining_gallery: Node3D
var mining_materials: Dictionary = {}
var mining_xp: int = 0
const MINING_SAVE = "user://mining.cfg"
var namebox
var title
var life
var mana
var file = ConfigFile.new()
var rain = CPUParticles3D.new()
var wet = false
var clouds = 0.0
var nick = "Auren"

func pivot(parent,p):
	var n = Node3D.new()
	parent.add_child(n)
	n.position = p
	return n

func part(parent,p,s,c,shape=0):
	var n = MeshInstance3D.new()
	var m
	if shape == 0:
		m = BoxMesh.new()
	elif shape == 3:
		m = SphereMesh.new()
		m.radial_segments = 16
		m.rings = 10
	else:
		m = CylinderMesh.new()
		m.radial_segments = 8
		m.top_radius = 0 if shape == 1 else 0.5
		m.height = 1
	n.mesh = m
	if not mats.has(c):
		var mat = StandardMaterial3D.new()
		mat.albedo_color = Color(c)
		if c in [ICE,"ff743e",GOLD]:
			mat.emission_enabled = true
			mat.emission = Color(c)
			mat.emission_energy_multiplier = 0.25 if c == GOLD else 1.0
		mats[c] = mat
	n.material_override = mats[c]
	parent.add_child(n)
	n.position = p
	n.scale = s
	return n


func strand(parent,c,points,r):
	var curve = Curve3D.new()
	for i in range(points.size()):
		var tangent = (points[min(i+1,points.size()-1)]-points[max(0,i-1)])*0.18
		curve.add_point(points[i],-tangent,tangent)
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var axis = Vector3.FORWARD
	for i in range(33):
		var t = i/32.0
		var f = t*(points.size()-1)
		var dir = (curve.samplef(minf(f+0.01,points.size()-1))-curve.samplef(maxf(0,f-0.01))).normalized()
		axis = (axis-dir*axis.dot(dir)).normalized()
		for j in range(12):
			var angle = TAU*j/12
			st.add_vertex(curve.samplef(f)+axis.rotated(dir,-angle)*r*pow(1.005-t,0.74))
			if i:
				var a = (i-1)*12+j
				var b = (i-1)*12+(j+1)%12
				for k in [a,b,a+12,b,b+12,a+12]: st.add_index(k)
	st.generate_normals()
	var n = MeshInstance3D.new()
	n.mesh = st.commit()
	parent.add_child(n)
	n.material_override = mats[c]
	return n

func oval(parent,x,y,z,w,h,d,c):
	return part(parent,Vector3(x,y,z),Vector3(w,h,d),c,3)

func metal(c,metallic,roughness):
	var mat = StandardMaterial3D.new()
	mat.albedo_color = Color(c)
	mat.metallic = metallic
	mat.roughness = roughness
	mat.rim_enabled = true
	mat.rim = 0.38
	mats[c] = mat

func glove():
	var sword := Image.create(40,40,false,Image.FORMAT_RGBA8)
	var blade := PackedVector2Array([Vector2(3,2),Vector2(13,5),Vector2(29,23),Vector2(23,29),Vector2(5,12)])
	var guard := PackedVector2Array([Vector2(17,26),Vector2(26,17),Vector2(30,21),Vector2(21,30)])
	var grip := PackedVector2Array([Vector2(25,27),Vector2(29,23),Vector2(38,32),Vector2(33,38)])
	for x in range(40):
		for y in range(40):
			var p := Vector2(x,y)
			if Geometry2D.is_point_in_polygon(p,blade): sword.set_pixel(x,y,Color("f4f8ff") if x<y+2 else Color("8299b4"))
			if Geometry2D.is_point_in_polygon(p,grip): sword.set_pixel(x,y,Color("75452c"))
			if Geometry2D.is_point_in_polygon(p,guard): sword.set_pixel(x,y,Color("e5b85a"))
	combat_cursor = ImageTexture.create_from_image(sword)
	Input.set_custom_mouse_cursor(combat_cursor,Input.CURSOR_CROSS,Vector2(3,2))
	var img=Image.create(30,34,false,Image.FORMAT_RGBA8)
	var outline=PackedVector2Array([Vector2(3,2),Vector2(7,2),Vector2(12,13),Vector2(16,11),Vector2(23,13),Vector2(26,17),Vector2(23,26),Vector2(24,30),Vector2(12,32),Vector2(10,27),Vector2(2,20),Vector2(2,16),Vector2(8,18)])
	for x in range(30):
		for y in range(34):
			if Geometry2D.is_point_in_polygon(Vector2(x,y),outline):
				var edge = false
				for off in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
					if not Geometry2D.is_point_in_polygon(Vector2(x,y)+off*1.6,outline): edge=true
				var color=Color("281828") if edge else Color("ffe7ad")
				if not edge and (y>=26 or (x%5==0 and y>12 and y<20)): color=Color("a4692b")
				img.set_pixel(x,y,color)
	var image = ImageTexture.create_from_image(img)
	for shape in [Input.CURSOR_ARROW,Input.CURSOR_POINTING_HAND]:
		Input.set_custom_mouse_cursor(image,shape,Vector2(3,2))
	Input.set_custom_mouse_cursor(WorldIcons.icon("pouch",true),Input.CURSOR_CAN_DROP,Vector2(8,5))
	Input.set_custom_mouse_cursor(WorldIcons.icon("flower",true),Input.CURSOR_HELP,Vector2(8,5))
	var pick := Image.new()
	pick.load_svg_from_string('<svg xmlns="http://www.w3.org/2000/svg" width="36" height="36"><g transform="translate(6 4) scale(.82)"><path d="M7 32 25 10" stroke="#3a281b" stroke-width="7" stroke-linecap="round"/><path d="M7 32 25 10" stroke="#bd8754" stroke-width="4" stroke-linecap="round"/><path d="M5 9Q18-1 30 7L35 19 26 12Q17 6 5 9Z" fill="#b7c7d5" stroke="#263541" stroke-width="2"/></g><path d="M1 1 1 7 7 1Z" fill="#fff2c6" stroke="#392a22" stroke-width=".8"/></svg>')
	Input.set_custom_mouse_cursor(ImageTexture.create_from_image(pick),Input.CURSOR_MOVE,Vector2(1,1))

func guardian(a):
	for child in a.get_children(): child.queue_free()
	for c in ["483026","68513c","627045","385038","9a9278","b577bc"]:
		metal(c,0.0,0.95)
	oval(a,0,1.1,0,1.1,1.2,0.76,"483026")
	oval(a,0,1.56,0.28,0.62,0.77,0.48,"9a9278")
	for x in [-1,1]:
		oval(a,x*0.116,1.61,0.496,0.173,0.045,0.045,ICE).rotation.z=x*0.39
		for j in range(5):
			var z = j*0.092-0.16
			strand(a,"68513c" if j%2 else "483026",[Vector3(x*0.14,1.45,z),Vector3(x*0.33,0.86,z),Vector3(x*0.45,0.21,z),Vector3(x*(0.61+j*0.08),0.04,z+0.39)],0.163)
			strand(a,"483026",[Vector3(x*0.25,1.41,z),Vector3(x*0.88,1.36,z),Vector3(x*1.1,0.7,z+0.183),Vector3(x*1.19,0.24,z+0.4)],0.188)
			strand(a,"68513c",[Vector3(x*0.3,1.52,z),Vector3(x*(0.69+j*0.09),1.93,z),Vector3(x*(0.56+j*0.18),2.28-j*0.06,z+0.12)],0.062)
		for j in range(20):
			oval(a,x*randf_range(0.26,0.95),randf_range(1.4,1.69),randf_range(-0.24,0.28),0.44,0.3,0.41,["385038","627045"].pick_random())
		for j in range(7):
			oval(a,x*randf_range(0.32,0.94),randf_range(1.5,1.75),0.37,0.086,0.082,0.08,"b577bc")
		part(a,Vector3(0.052*x,1.79,0.493),Vector3(0.022,0.148,0.025),ICE).rotation.z=x*0.78
		part(a,Vector3(0.052*x,1.69,0.493),Vector3(0.022,0.148,0.025),ICE).rotation.z=-x*0.78


func land_height(x: float,z: float) -> float:
	if forest:
		var height := forest.height(x,z)
		return height if is_finite(height) else spawn_point.y
	var h = 0.0
	for peak in [Vector3(-65,17,-75),Vector3(72,26,-73),Vector3(-78,13,56),Vector3(75,9,62)]:
		var d = Vector2(x-peak.x,z-peak.z).length()
		h += peak.y * pow(maxf(0.0,1.0-d/37.0),2.0)
	var river = absf(x-35.0-7.0*sin(z*0.045))
	h = lerpf(-0.48,h,smoothstep(3.8,9.0,river))
	return h

func landscape():
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x in range(-110,110,2):
		for z in range(-110,110,2):
			for q in [Vector2(x,z),Vector2(x+2,z),Vector2(x,z+2),Vector2(x+2,z),Vector2(x+2,z+2),Vector2(x,z+2)]:
				var h = land_height(q.x,q.y)
				st.set_color(Color("718d4d").lerp(Color("9da6b1"),clampf(h/18.0,0,1)))
				st.add_vertex(Vector3(q.x,h-0.025,q.y))
	st.generate_normals()
	var terrain = MeshInstance3D.new()
	terrain.mesh = st.commit()
	var material = StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	terrain.material_override = material
	add_child(terrain)
	for z in range(-106,106,2):
		var x = 35.0+7.0*sin(z*0.045)
		var water = part(self,Vector3(x,-0.38,z),Vector3(7.5,0.04,2.15),"368eaa")
		water.rotation.y = atan(0.315*cos(z*0.045))
	for z in [-48,12,68]:
		var x = 35.0+7.0*sin(z*0.045)
		part(self,Vector3(x,0.12,z),Vector3(17,0.24,4),"896b49")
		for side in [-1,1]:
			part(self,Vector3(x,0.7,z+side*1.9),Vector3(17,0.35,0.22),"5a4638")
	for center in [Vector3(-47,0,-49),Vector3(65,0,34)]:
		var castle = pivot(self,center)
		for x in [-10,10]:
			for z in [-10,10]:
				part(castle,Vector3(x,5,z),Vector3(5,10,5),"777985",2)
				part(castle,Vector3(x,11,z),Vector3(6,4,6),"344968",1)
		for x in [-10,10]:
			part(castle,Vector3(x,2.5,0),Vector3(1.3,5,20),"93949a")
		part(castle,Vector3(0,2.5,-10),Vector3(20,5,1.3),"93949a")
		for x in [-6,6]:
			part(castle,Vector3(x,2.5,10),Vector3(8,5,1.3),"93949a")
		for i in range(-9,10,2):
			part(castle,Vector3(i,5.5,-10),Vector3(1,1,1.5),"777985")
		part(castle,Vector3(0,6,-3),Vector3(8,12,8),"a1a0a1")
		part(castle,Vector3(0,14,-3),Vector3(10,5,10),"344968",1)
		for x in [-2,2]:
			part(castle,Vector3(x,8,1.05),Vector3(1,3,0.12),"24334d")
		var sign = Label3D.new()
		castle.add_child(sign)
		sign.position = Vector3(0,7,11)
		sign.text = "Fortaleza do Norte" if center.x<0 else "Castelo Real"
		sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sign.font_size = 64

func grove():
	landscape()
	var soil = part(self,Vector3(0,-3.2,0),Vector3(220,0.2,220),"719156")
	var shader = Shader.new()
	shader.code = """shader_type spatial;
	varying vec3 wp;
	void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
	float hash(vec2 p){return fract(sin(dot(p,vec2(41.73,289.1)))*43758.54);}
	float noise(vec2 p){vec2 i=floor(p),u=fract(p);u=u*u*(3.-2.*u);
	return mix(mix(hash(i),hash(i+vec2(1,0)),u.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1)),u.x),u.y);}
	void fragment(){
	vec2 p=wp.xz;
	float n=noise(p*1.4)*.36+noise(p*5.)*.24+noise(p*31.)*.24+noise(p*107.)*.16;
	float road=smoothstep(1.35,2.83,abs(p.x+.52*sin(p.y*.48))+n*1.8-.7);
	ALBEDO=mix(vec3(.36,.226,.136),vec3(.101,.156,.045),road)*(.12+n*n*3.1);
	ROUGHNESS=.96;
	}"""
	var sm = ShaderMaterial.new()
	sm.shader=shader
	soil.material_override=sm
	for i in range(220):
		var p = Vector3(randf_range(-3,3),0,randf_range(-39,7))
		part(self,p,Vector3(randf_range(0.08,0.48),randf_range(0.025,0.103),0.22),["746659","948376","534b45"].pick_random(),3)
	for i in range(42):
		var p = Vector3([-1,1].pick_random()*randf_range(2.9,6.4),0,randf_range(-36,6))
		for j in range(5):
			var base = p+Vector3(randf_range(-0.45,0.45),0,randf_range(-0.45,0.45))
			var h = randf_range(0.28,0.83)
			part(self,base+Vector3.UP*h*0.44,Vector3(0.027,h,0.027),"546337",2)
			part(self,base+Vector3.UP*h,Vector3(0.119,h*0.5,0.132),["9456a5","c087cb","d7a6e5"].pick_random(),3)

func arch(z):
	for j in range(19):
		var ang = (j+0.5)*PI/19
		var s = 1.18 if j==9 else 0.83
		part(self,Vector3(3.8*cos(ang),4.38+3.8*sin(ang),z),Vector3(0.65,s,1.28),["77726a","69635f","88847b"][j%3]).rotation.z=ang-PI/2
		if j%3:
			oval(self,3.8*cos(ang),4.88+3.8*sin(ang),z,0.96,0.58,1.42,"445535")

func world():
	add_child(rain)
	rain.amount = 1900
	rain.lifetime = 1.15
	rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	rain.emission_box_extents = Vector3(10,0.25,10)
	rain.direction = Vector3(0.12,-1,0.04)
	rain.spread = 3
	rain.initial_velocity_min = 13
	rain.initial_velocity_max = 17
	rain.local_coords = false
	var drop = BoxMesh.new()
	drop.size = Vector3(0.009,0.21,0.009)
	var water = StandardMaterial3D.new()
	water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water.albedo_color = Color("c2e9ff9c")
	drop.material = water
	rain.mesh = drop
	rain.emitting = false
	var env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	var sky = ProceduralSkyMaterial.new()
	sky.sky_top_color = Color("397aca")
	sky.sky_horizon_color = Color("ffdfbb")
	env.sky.sky_material = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("a5bbd6")
	env.ambient_light_energy = 0.68
	env.fog_enabled = true
	env.fog_density = 0.012
	env.fog_light_color = Color("adceda")
	get_viewport().world_3d.environment = env
	add_child(sun)
	sun.rotation_degrees = Vector3(-44,-36,0)
	sun.light_color = Color("ffe4b4")
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 45
	var candidate := Forest.new()
	if candidate.load_map(self):
		forest = candidate
		spawn_point = Forest.SPAWN
		spawn_point.y = land_height(spawn_point.x,spawn_point.z)
		sun.directional_shadow_max_distance = 90
	else:
		grove()
		seed(142)
		for i in range(48):
			var p = Vector3(sin(i),0,cos(i))*randf_range(105,120)
			part(self,p,Vector3(39,randf_range(19,54),43),"495370",3)
		for i in range(900):
			var p = Vector3(randf_range(-94,94),0,randf_range(-94,94))
			if abs(p.x)<4 or p.length()<7 or absf(p.x-35.0-7.0*sin(p.z*0.045))<10: continue
			if p.distance_to(Vector3(-47,0,-49))<17 or p.distance_to(Vector3(65,0,34))<17: continue
			p.y = land_height(p.x,p.z)
			var h = randf_range(3,8)
			if i<300:
				blocks.append(p)
				part(self,p+Vector3.UP*h*0.22,Vector3(0.55,h*0.5,0.55),"664834",2)
				for j in range(5):
					var offset = Vector3(cos(j*2.4)*h*0.22,h*(0.46+j*0.072),sin(j*2.4)*h*0.22)
					part(self,p+offset,Vector3(0.76,0.497,0.68)*h,["264335","385438","536536","6b703b","81743a"][j],3)
				for x in [-1,1]:
					part(self,p+Vector3(0.48*x,h*0.35,0),Vector3(0.28,h*0.41,0.28),"57412d",2).rotation.z=-x*0.62
			else:
				part(self,p,Vector3(1.3,0.64,1.2),"869181" if i%4==0 else "527c44",3)
		for i in range(210):
			var p = Vector3([-1,1].pick_random()*randf_range(2.6,9),0,randf_range(-37,7))
			part(self,p,Vector3(0.32,randf_range(0.35,0.94),0.3),"5c8539",1)
			if i%2: part(self,p+Vector3.UP*0.24,Vector3.ONE*0.17,["faad42","f4dbcb","b687ea"].pick_random(),3)
		for z in [4,-9,-21,-33]:
			for x in [-1,1]:
				var p = Vector3(x*3.8,0,z)
				blocks.append(p)
				for j in range(5):
					part(self,p+Vector3.UP*(0.59+1.2*j),Vector3(1.28,1.17,1.3),"767782" if j%2 else "939196")
				for y in [0.4,5.9]:
					part(self,p+Vector3.UP*y,Vector3(1.77,0.48,1.77),"585c6a")
				part(self,p+Vector3(0,4,0.69),Vector3(0.93,2.95,0.08),"8a253c")
				part(self,p+Vector3(0,4,0.75),Vector3(0.58,0.58,0.08),GOLD).rotation.z = PI/4
				part(self,p+Vector3.UP*6.68,Vector3(0.9,1.5,0.9),ICE,1)
			if z!=-21: arch(z)
	build_regional_settlement()
	if forest:
		world_expansion = preload("res://scripts/maps/world_expansion.gd").new()
		if not world_expansion.setup(self,forest): world_expansion = null
		build_scenery()
	build_mining_gallery()
	build_herbs()
	var initial_index := 0
	for p in [Vector3(0,0,-7),Vector3(2,0,-15),Vector3(-2,0,-18),Vector3(1,0,-26),Vector3(0,0,-30)]:
		var big = p.z==-30
		if forest:
			p += spawn_point
			p = _dry_spawn(p)
			p.y = land_height(p.x,p.z)
		var a = pivot(self,p)
		if big: a.scale = Vector3.ONE*2.1
		var visual: NPCVisual
		var kind: String="thorn-knight" if big else ["orc","orc-female","skeleton-warrior","puglin"][initial_index%4]
		visual = _new_npc(a,kind)
		if not visual: build_sentinel(a)
		initial_index+=1
		var label = Label3D.new()
		a.add_child(label)
		label.position.y = 2.42
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.font_size = 40
		label.modulate = Color("ffd8b1")
		mobs.append({"node":a,"hp":240 if big else 60,"big":big,"wait":0.5,"label":label,"home":p,"stun":0.0,"visual":visual,"kind":kind,"display_name":"Cavaleiro dos Espinhos" if big else "Sentinela","main_boss":big,"action_wait":0.0})

	build_regional_encounters()
	if world_expansion: spawn_world_boss(Vector2(548,174),"iron-colossus","Colosso de Ferro",520,7,2.35)
	# Chefes da saga. Ficam no campo ate a regiao de cada um existir.
	if world_expansion:
		for spot in [["guardiao",Vector2(300,146)],["tharok",Vector2(420,140)],["kaelvar",Vector2(700,222)],["seraphyne",Vector2(318,34)],["inominavel",Vector2(664,30)],["aurelius",Vector2(300,222)],["malreth",Vector2(108,202)],["vharzun",Vector2(730,76)]]:
			if not BossMoves.known(spot[0]): continue
			var about: Dictionary = BossMoves.SPECS[spot[0]]
			spawn_world_boss(spot[1],spot[0],about.name,about.hp,about.level,about.scale)
			if not mobs.is_empty() and mobs[-1].kind==spot[0]: mobs[-1]["attack_damage"] = about.damage
			if not mobs.is_empty() and mobs[-1].kind==spot[0]: mobs[-1]["girth"] = float(about.get("girth",maxf(0.0,0.34*float(about.scale)-1.0)))

func spawn_world_boss(q: Vector2,kind: String,name_text: String,max_hp: int,level: int,height_scale: float):
	if not forest or not is_finite(forest.height(q.x,q.y)): return
	var p:=_dry_spawn(Vector3(q.x,land_height(q.x,q.y),q.y))
	var a:=Node3D.new()
	add_child(a)
	a.position=p
	a.scale=Vector3.ONE*height_scale
	var visual:=_new_npc(a,kind)
	if not visual:
		a.queue_free()
		return
	var label:=Label3D.new()
	label.position.y=2.62 if visual is BossModel else 2.15
	label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size=38
	label.modulate=Color("ffd8b1")
	a.add_child(label)
	mobs.append({"node":a,"hp":max_hp,"max_hp":max_hp,"big":true,"main_boss":false,"wait":0.8,"label":label,"home":p,"stun":0.0,"visual":visual,"kind":kind,"display_name":name_text,"level":level,"action_wait":0.0})

func register_resident(node: Node3D,visual,role: String,radius: float,service:=false):
	if not is_instance_valid(visual): return
	residents.append({"node":node,"visual":visual,"role":role,"home":node.global_position,"patrol_radius":radius,"service":service,"routine_left":randf_range(0.1,4.0)})

func _dry_spawn(p: Vector3) -> Vector3:
	if not forest or not forest.river or not is_finite(forest.river.surface_at(p)): return p
	for radius in range(2,32,2):
		for i in range(16):
			var angle := i*TAU/16.0
			var q := p+Vector3(cos(angle),0,sin(angle))*radius
			if is_finite(forest.height(q.x,q.z)) and not is_finite(forest.river.surface_at(q)):
				q.y = land_height(q.x,q.z)
				return q
	return p

# Mobilia e luzes de dentro so existem para quem esta por perto.
func register_home(node: Node3D) -> void:
	node.visible = false
	homes.append(node)

func _tick_homes(dt: float) -> void:
	homes_check -= dt
	if homes_check>0.0: return
	homes_check = 0.25
	for node in homes: node.visible = node.global_position.distance_to(hero.global_position)<26.0

# Casa habitavel no terreno: assenta no ponto mais alto da base.
func build_home(at: Vector2,yaw: float,index: int,parent: Node3D=null) -> Node3D:
	var top := -INF
	for x in [-5.5,0.0,5.5]:
		for z in [-4.5,0.0,4.5]:
			var q := at+Vector2(x,z).rotated(-yaw)
			var y: float = forest.height(q.x,q.y) if forest else land_height(q.x,q.y)
			if is_finite(y): top = maxf(top,y)
	if not is_finite(top): return null
	var made := HomeBuilder.build(parent if parent else self,index)
	made.root.global_position = Vector3(at.x,top,at.y)
	made.root.rotation.y = yaw
	register_home(made.inside)
	home_plots.append([at,yaw])
	return made.root

# Calcada, plantas, borboletas e luz da floresta.
func build_scenery() -> void:
	Scenery.atmosphere(get_viewport().world_3d.environment,sun)
	var routes: Array = []
	if world_expansion:
		routes.append([world_expansion.approach,3.2])
		routes.append([world_expansion.highway,4.2])
		for center in world_expansion.centers:
			routes.append([PackedVector2Array([center+Vector2(0,-25),center,center+Vector2(0,25)]),3.0])
		routes.append([PackedVector2Array(StoneCity.ROAD),5.0])
		for side in [-1.0,1.0]:
			routes.append([PackedVector2Array([StoneCity.CENTER+Vector2(side*2,8),StoneCity.CENTER+Vector2(side*27,7),StoneCity.CENTER+Vector2(side*27,-13)]),3.0])
			routes.append([PackedVector2Array([StoneCity.CENTER+Vector2(side*2,21.5),StoneCity.CENTER+Vector2(side*22,21),StoneCity.CENTER+Vector2(side*22,36)]),2.6])
		routes.append([PackedVector2Array([StoneCity.CENTER+Vector2(0,2),StoneCity.CENTER+Vector2(0,-3),StoneCity.CENTER+Vector2(0,-9)]),7.0])
		for i in 5:
			routes.append([PackedVector2Array([StoneCity.CENTER+Vector2(-10,-1.0+i*4.4),StoneCity.CENTER+Vector2(10,-1.0+i*4.4)]),4.8])
		for route in Port.ROUTES: routes.append([PackedVector2Array(route[0]),route[1]])
	scenery = Scenery.new()
	scenery.setup(self,land_height,func(p: Vector2) -> float: return forest.river.depth_at(p) if forest and forest.river else 0.0,routes)
	if world_expansion:
		stone_city = StoneCity.new()
		stone_city.setup(self)
		for h in StoneCity.HOUSES: scenery.block(StoneCity.CENTER+Vector2(h[0],h[1]),Vector2(12,10),h[2])
		scenery.block(StoneCity.CENTER+Vector2(0,-25.5),Vector2(43,21))
		scenery.block(StoneCity.CENTER+Vector2(0,8),Vector2(6,6))
		Ocean.new().setup(self,land_height)
		port = Port.new()
		port.setup(self)
		for h in Port.HOUSES: scenery.block(Vector2(h[0],h[1]),Vector2(12,10),h[2])
		scenery.block(Port.HALL+Vector2(-1.5,1),Vector2(30,20))
	for plot in home_plots: scenery.block(plot[0],Vector2(12,10),plot[1])

func build_regional_encounters():
	var regions = preload("res://scripts/maps/expansion_regions.gd")
	var origin := Vector2(spawn_point.x,spawn_point.z)
	for region in regions.REGIONS:
		if not region["hostile"]: continue
		var points: PackedVector2Array = regions.encounter_points(region,8,142+int(region["level"]))
		var population: Array = region["population"]
		for i in range(points.size()):
			var q := origin + points[i]
			if forest:
				if q.x < Forest.MIN_COORD+3 or q.x > Forest.MAX_COORD-3 or q.y < Forest.MIN_COORD+3 or q.y > Forest.MAX_COORD-3: continue
				if not is_finite(forest.height(q.x,q.y)): continue
			elif absf(q.x)>85 or absf(q.y)>85: continue
			var p := _dry_spawn(Vector3(q.x,land_height(q.x,q.y),q.y))
			if p.distance_to(spawn_point)<20: continue
			var a = pivot(self,p)
			var kind: String = population[i%population.size()]
			var visual := _new_npc(a,kind)
			if not visual: build_sentinel(a)
			var label := Label3D.new()
			a.add_child(label)
			label.position.y = 2.42
			label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			label.font_size = 40
			label.modulate = Color("ffd8b1")
			var names := {"forest-ranger":"Patrulheiro hostil","scout":"Batedor hostil","hooded-rogue":"Bandido","orc":"Orc","barbarian":"Bárbaro","orc-female":"Guerreira orc","skeleton-minion":"Esqueleto","skeleton-warrior":"Guerreiro esqueleto","skeleton-mage":"Mago esqueleto","skeleton-rogue":"Assassino esqueleto","imp":"Demônio menor"}
			mobs.append({"node":a,"hp":60+12*(int(region["level"])-1),"big":false,"wait":0.5,"label":label,"home":p,"stun":0.0,"region":region["id"],"kind":kind,"display_name":names.get(kind,kind),"level":region["level"],"visual":visual,"action_wait":0.0})

func build_herbs():
	var rng := RandomNumberGenerator.new()
	rng.seed = 7123
	for i in range(24):
		var q := Vector2(spawn_point.x,spawn_point.z)+Vector2(rng.randf_range(-30,55),rng.randf_range(-35,35))
		if forest and not is_finite(forest.height(q.x,q.y)): continue
		if forest and forest.river and is_finite(forest.river.surface_at(Vector3(q.x,0,q.y))): continue
		if not forest and (absf(q.x)>85 or absf(q.y)>85): continue
		var plant := Node3D.new()
		add_child(plant)
		plant.position = Vector3(q.x,land_height(q.x,q.y),q.y)
		if not ExpansionAssets.spawn(plant,"nature","Flower_4_Group.gltf",Vector3.ZERO,0.55):
			for j in range(5):
				var angle := float(j)*TAU/5.0
				part(plant,Vector3(cos(angle)*0.18,0.24,sin(angle)*0.18),Vector3(0.18,0.4,0.12),"397d43",3)
			part(plant,Vector3(0,0.43,0),Vector3(0.23,0.18,0.23),"e4c46d",3)
		var label := Label3D.new()
		label.text = "Erva-dourada"
		label.position.y = 0.85
		label.font_size = 28
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		plant.add_child(label)
		var marker := Sprite3D.new()
		marker.texture=WorldIcons.icon("flower")
		marker.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		marker.pixel_size=0.012
		marker.position.y=1.18
		marker.no_depth_test=false
		plant.add_child(marker)
		herb_nodes.append({"node":plant,"ready_at":0.0,"marker":marker})
		label.hide()

func gather_resource():
	if not is_instance_valid(hero): return
	for herb in herb_nodes:
		if clock>=float(herb.ready_at) and hero.global_position.distance_to(herb.node.global_position)<=2.8:
			start_gather("herb",herb)
			return
	mine_nearby()

func brew_potion():
	if not near_merchant():
		notice.text = "Procure o mercador para preparar poções"
		return
	if int(mining_materials.get("herb",0))<2 or not bag_has_space({"name":"Poção de vida artesanal","kind":"consume","power":45,"rarity":1,"price":4}):
		notice.text = "Necessário: 2 ervas-douradas e espaço na bolsa"
		return
	mining_materials["herb"] -= 2
	bag_items.append({"name":"Poção de vida artesanal","kind":"consume","power":45,"rarity":1,"price":4})
	save_mining()
	refresh_bags()
	notice.text = "Poção de vida fabricada"

func mine_nearby():
	if not is_instance_valid(mining_gallery) or not is_instance_valid(hero): return
	var nearest: Dictionary = {}
	var distance := 2.8
	for deposit in mining_gallery.deposits:
		if int(deposit.remaining)<=0: continue
		var d: float = hero.global_position.distance_to(deposit.node.global_position)
		if d<distance:
			distance = d
			nearest = deposit
	if nearest.is_empty():
		notice.text = "Aproxime-se de um depósito de minério"
		return
	start_gather("mine",nearest)

func start_gather(kind: String, target: Dictionary):
	if is_instance_valid(item_window) or not grounded or swimming or gather_left>0 or respawn_time>0: return
	if hero.global_position.distance_to(target.node.global_position)>2.8:
		notice.text="Aproxime-se para coletar"
		return
	if kind=="herb" and clock<float(target.ready_at): return
	if kind=="mine":
		if int(target.remaining)<=0 or clock<float(target.get("next_hit",0.0)): return
		var required: int = int({"copper":1,"tin":2,"iron":3}.get(target.kind,1))
		if mining_level()<required:
			notice.text = "Mineração requer nível %d"%required
			return
	_cancel_cast()
	combat_target = null
	auto_run = false
	velocity = Vector3.ZERO
	release_mouse()
	gather_kind = kind
	gather_target = target
	gather_total = 1.5 if kind=="herb" else 2.4
	gather_left = gather_total
	face_point(target.node.global_position)
	animate_action(&"shared/Bend and pick up" if kind=="herb" else &"Attack_Punch",gather_total+0.1,0.8)
	cast_label.text = "Coletando erva-dourada" if kind=="herb" else "Extraindo minério"
	var fill := cast_progress.get_theme_stylebox("fill") as StyleBoxFlat
	fill.bg_color=Color("91d096") if kind=="herb" else Color("e4bc7a")
	cast_progress.max_value = gather_total
	cast_progress.value = 0
	cast_panel.show()

func cancel_gather(reason := ""):
	if gather_left<=0: return
	gather_left=0
	gather_target={}
	gather_kind=""
	action_time=0
	cast_panel.hide()
	if not reason.is_empty(): notice.text=reason

func tick_gather(dt: float):
	if gather_left<=0: return
	if _cast_moving() or not grounded or swimming or respawn_time>0 or not is_instance_valid(gather_target.get("node")) or hero.global_position.distance_to(gather_target.node.global_position)>2.8:
		cancel_gather("Coleta interrompida")
		return
	gather_left=maxf(0,gather_left-dt)
	cast_progress.value=gather_total-gather_left
	if gather_left>0: return
	var target := gather_target
	var kind := gather_kind
	gather_target={}
	gather_kind=""
	action_time=0
	cast_panel.hide()
	if kind=="herb":
		if clock<float(target.ready_at): return
		mining_materials["herb"]=int(mining_materials.get("herb",0))+1
		target.ready_at=clock+60.0
		target.node.hide()
		notice.text="+1 Erva-dourada"
	else:
		if int(target.remaining)<=0: return
		target.next_hit=clock+0.4
		var ore: String=target.kind
		mining_materials[ore]=int(mining_materials.get(ore,0))+1
		target.remaining-=1
		mining_xp+=10
		notice.text="+1 minério de "+mineral_name(ore)+" | +10 XP"
		if target.remaining<=0:
			target.node.hide()
			target.restore_at=clock+90.0
	save_mining()
	refresh_bags()

func refresh_mining_deposits():
	for herb in herb_nodes:
		if clock>=float(herb["ready_at"]): herb["node"].show()
		if is_instance_valid(herb.get("marker")) and is_instance_valid(hero):
			herb.marker.visible=not menu and hero.global_position.distance_to(herb.node.global_position)<=45.0
	if not is_instance_valid(mining_gallery): return
	for deposit in mining_gallery.deposits:
		if int(deposit["remaining"])<=0 and clock>=float(deposit.get("restore_at",INF)):
			deposit["remaining"] = 3
			deposit["node"].show()

func mineral_name(kind: String) -> String:
	return str({"copper":"cobre","tin":"estanho","iron":"ferro"}.get(kind,kind))

func mining_level() -> int:
	return 1+int(mining_xp/30.0)

func save_mining():
	var cfg := ConfigFile.new()
	cfg.set_value("mining","xp",mining_xp)
	cfg.set_value("mining","materials",mining_materials)
	if cfg.save(MINING_SAVE)!=OK:
		push_warning("Não foi possível salvar a mineração.")

func load_mining():
	var cfg := ConfigFile.new()
	if cfg.load(MINING_SAVE)!=OK: return
	mining_xp = maxi(0,int(cfg.get_value("mining","xp",0)))
	var stored = cfg.get_value("mining","materials",{})
	if stored is Dictionary:
		for kind in ["copper","tin","iron","copper_bar","bronze_bar","iron_bar","herb"]:
			mining_materials[kind] = maxi(0,int(stored.get(kind,0)))

func show_mining_materials():
	if not is_instance_valid(notice): return
	notice.text = "Mineração Nv. %d | XP %d | Cobre %d | Estanho %d | Ferro %d" % [mining_level(),mining_xp,mining_materials.get("copper",0),mining_materials.get("tin",0),mining_materials.get("iron",0)]

func build_mining_gallery():
	var gallery_script = preload("res://scripts/maps/mining_gallery.gd")
	var origin := Vector2(spawn_point.x,spawn_point.z)
	var q := origin + Vector2(-55,-78)
	if forest:
		if not is_finite(forest.height(q.x,q.y)): return
	else:
		q.y = maxf(q.y,-60.0)
	var gallery = gallery_script.new()
	mining_gallery = gallery
	gallery.position = Vector3(q.x,land_height(q.x,q.y),q.y)
	add_child(gallery)
	var sign := Label3D.new()
	sign.text = "Mina da Pedra Negra"
	sign.font_size = 48
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign.position = Vector3(0,4.8,1)
	gallery.add_child(sign)

func build_regional_settlement():
	var regions = preload("res://scripts/maps/expansion_regions.gd")
	var roads = preload("res://scripts/maps/region_roads.gd")
	var house_script = preload("res://scripts/medieval_house.gd")
	var origin := Vector2(spawn_point.x,spawn_point.z)
	roads.build(self,origin,regions.ROUTES,func(x: float,z: float) -> float:
		if forest: return forest.height(x,z)
		return land_height(x,z)
	)
	var center := origin + Vector2(-48,24)
	var plots := [Vector2(-12.5,-8),Vector2(12.5,-8),Vector2(-12.5,9),Vector2(12.5,9)] if forest else [Vector2(-9,-7),Vector2(9,-7),Vector2(-9,8),Vector2(9,8)]
	for i in plots.size():
		var offset: Vector2 = plots[i]
		var p: Vector2 = center + offset
		var h := land_height(p.x,p.y)
		if forest and not is_finite(forest.height(p.x,p.y)): continue
		if forest:
			build_home(p,PI if offset.y>0 else 0.0,i)
			continue
		var house = house_script.new()
		house.position = Vector3(p.x,h,p.y)
		house.rotation.y = PI if offset.y > 0 else 0.0
		add_child(house)
		for body in house.find_children("*","StaticBody3D",true,false):
			body.collision_layer = 2
	if forest:
		# Decorate existing village without replacing its traversable buildings.
		for spec in [["Barrel.gltf",Vector2(-4,4)],["Crate_Wooden.gltf",Vector2(4,4)],["Bench.gltf",Vector2(5,-4)],["Barrel_Apples.gltf",Vector2(-5,5)]]:
			var point: Vector2=center+spec[1]
			var y := forest.height(point.x,point.y)
			if is_finite(y): ExpansionAssets.spawn(self,"props",spec[0],Vector3(point.x,y,point.y),0.8)
	build_forge(center + Vector2(0,-8))
	build_merchant(center + Vector2(0,8))
	build_quest_guard(center + Vector2(0,0))
	for spec in [["villager",Vector2(-4,4)],["farmer",Vector2(-6,5)],["scout",Vector2(5,3)],["elf-ranger",Vector2(7,-4)]]:
		var q: Vector2=center+spec[1]
		if forest and not is_finite(forest.height(q.x,q.y)): continue
		var npc: Node3D=pivot(self,Vector3(q.x,land_height(q.x,q.y),q.y))
		var visual:=_new_npc(npc,spec[0])
		if visual: register_resident(npc,visual,spec[0],3.0)
		else: npc.queue_free()
	var label := Label3D.new()
	label.text = "Cidade de Âmbar"
	label.font_size = 64
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = Vector3(center.x,land_height(center.x,center.y)+5,center.y)
	add_child(label)

func build_quest_guard(q: Vector2):
	if forest and not is_finite(forest.height(q.x,q.y)): return
	quest_station = Node3D.new()
	add_child(quest_station)
	quest_station.position = Vector3(q.x,land_height(q.x,q.y),q.y)
	if not _new_npc(quest_station,"elf-ranger"): build_sentinel(quest_station)
	var label := Label3D.new()
	label.text = "Capitão de Âmbar"
	label.position.y = 2.8
	label.font_size = 48
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	quest_station.add_child(label)
	register_npc(quest_station,quest_station,"guard",3.45)

func near_quest_guard() -> bool:
	return is_instance_valid(quest_station) and is_instance_valid(hero) and hero.global_position.distance_to(quest_station.global_position)<=4.0

func interact_city_quest():
	if not near_quest_guard():
		notice.text = "Patrulha de Âmbar: %d/5 | Procure o capitão"%city_quest_kills if city_quest_stage==1 else "Procure o capitão de Âmbar"
		return
	close_items()
	release_mouse()
	auto_run = false
	item_mode = "quest"
	item_window = box(370,145,540,390)
	var heading := Label.new()
	heading.text = "Capitão de Âmbar"
	heading.position = Vector2(22,18)
	heading.add_theme_font_size_override("font_size",24)
	heading.add_theme_color_override("font_color",Color(GOLD))
	item_window.add_child(heading)
	item_button(item_window,"Fechar",Vector2(420,15),Vector2(100,32),close_items)
	var description := Label.new()
	description.position = Vector2(22,65)
	description.size = Vector2(490,160)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.text = "PATRULHA DE ÂMBAR\n\nAs criaturas ameaçam nossas estradas. Ajude a proteger os viajantes derrotando cinco criaturas comuns. Retorne a mim quando terminar."
	if city_quest_stage==2: description.text = "MISSÃO CONCLUÍDA\n\nObrigado por proteger Âmbar, aventureiro!"
	item_window.add_child(description)
	var progress := Label.new()
	progress.position = Vector2(22,235)
	progress.text = "Criaturas derrotadas: %d / 5"%city_quest_kills
	item_window.add_child(progress)
	var bar_progress := ProgressBar.new()
	bar_progress.position = Vector2(22,265)
	bar_progress.size = Vector2(490,20)
	bar_progress.max_value = 5
	bar_progress.value = city_quest_kills
	bar_progress.show_percentage = false
	item_window.add_child(bar_progress)
	var reward := Label.new()
	reward.position = Vector2(22,300)
	reward.text = "Recompensa: 50 gold  •  150 XP"
	item_window.add_child(reward)
	if city_quest_stage==0:
		item_button(item_window,"Aceitar missão",Vector2(22,340),Vector2(490,36),accept_city_quest)
	elif city_quest_stage==1:
		var claim = item_button(item_window,"Entregar missão",Vector2(22,340),Vector2(490,36),claim_city_quest)
		claim.disabled = city_quest_kills<5
	else:
		item_button(item_window,"Concluir diálogo",Vector2(22,340),Vector2(490,36),close_items)

func accept_city_quest():
	if not near_quest_guard() or city_quest_stage!=0: return
	city_quest_stage = 1
	city_quest_kills = 0
	save_inventory()
	notice.text = "Missão aceita: Patrulha de Âmbar"
	close_items()

func claim_city_quest():
	if not near_quest_guard() or city_quest_stage!=1 or city_quest_kills<5: return
	city_quest_stage = 2
	coins += 50
	xp += 150
	refresh_bags()
	save_inventory()
	notice.text = "Missão concluída! +50 gold | +150 XP"
	interact_city_quest()

func build_merchant(q: Vector2):
	if forest and not is_finite(forest.height(q.x,q.y)): return
	merchant_station = Node3D.new()
	add_child(merchant_station)
	merchant_stations.append(merchant_station)
	merchant_station.position = Vector3(q.x,land_height(q.x,q.y),q.y)
	if not ExpansionAssets.spawn(merchant_station,"props","Stall_Empty.gltf",Vector3.ZERO,2.8):
		part(merchant_station,Vector3(0,0.6,0),Vector3(2.5,1.2,1.1),"775438")
		for x in [-1.15,1.15]:
			part(merchant_station,Vector3(x,1.5,0),Vector3(0.14,3,0.14),"59402e")
		part(merchant_station,Vector3(0,3,0),Vector3(2.8,0.18,1.8),"a65342")
	ExpansionAssets.spawn(merchant_station,"props","Potion_1.gltf",Vector3(-0.65,1.15,0),0.26)
	ExpansionAssets.spawn(merchant_station,"props","Bag.gltf",Vector3(0.60,1.15,0),0.40)
	var npc = pivot(merchant_station,Vector3(0,0,-1.1))
	if not _new_npc(npc,"villager"): build_sentinel(npc)
	var label := Label3D.new()
	label.text = "Mercador de Âmbar"
	label.position.y = 3.6
	label.font_size = 48
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	merchant_station.add_child(label)
	register_npc(merchant_station,npc,"merchant",0.0)

func near_merchant() -> bool:
	if not is_instance_valid(hero): return false
	for station in merchant_stations:
		if is_instance_valid(station) and hero.global_position.distance_to(station.global_position)<=4.0:
			merchant_station=station
			return true
	return false

func open_merchant():
	if near_merchant(): open_trade("merchant")
	else: notice.text = "Aproxime-se do mercador"

func is_trade_open() -> bool:
	return not active_trade.is_empty() and is_instance_valid(item_window)

func trade_near() -> bool:
	return near_forge() if active_trade=="forge" else near_merchant()

func open_trade(kind: String):
	cancel_gather()
	_cancel_cast()
	combat_target=null
	close_items()
	release_mouse()
	auto_run=false
	active_trade=kind
	item_mode="merchant" if kind=="merchant" else "forge_shop"
	item_window=box(110,142,460,438)
	var heading := Label.new()
	heading.text="Armas da ferraria" if kind=="forge" else "Mercador de Âmbar"
	heading.position=Vector2(22,16)
	heading.add_theme_font_size_override("font_size",23)
	item_window.add_child(heading)
	item_button(item_window,"×",Vector2(410,10),Vector2(36,32),close_items)
	var products: Array=[]
	if kind=="forge":
		var names := ["Espada de treino","Espada de aprendiz","Cajado de aprendiz","Arco de aprendiz","Adaga de aprendiz","Cajado devoto","Cajado sombrio","Cajado da floresta"]
		for grade in [0,1]:
			var item := {"name":names[selected_class] if grade==0 else ["Espada de ferro","Espada de ferro polido","Cajado de mago","Arco reforçado","Adaga de ferro","Cajado sagrado","Cajado do abismo","Cajado ancestral"][selected_class],"kind":"equip","slot":"Arma à distância" if selected_class==3 else "Arma principal","class":selected_class,"power":3+grade*4,"rarity":1+grade,"price":5+grade*5}
			products.append([item,15+grade*15])
		if selected_class in [0,1]:
			products.append([{"name":"Escudo de madeira","kind":"equip","slot":"Arma secundária","class":selected_class,"power":2,"block":1.5,"rarity":1,"price":6},18])
	else:
		products.append([{"name":"Poção de vida","kind":"consume","power":45,"rarity":1,"price":4},8])
	for i in range(products.size()):
		var item: Dictionary=ItemCatalog.fresh(products[i][0])
		var price: int=products[i][1]
		var b=item_button(item_window,"%s  ·  %d gold"%[item.name,price],Vector2(20,65+i*55),Vector2(420,48),merchant_buy.bind(item,price))
		b.icon=ItemIcons.for_item(item,self)
		b.add_theme_constant_override("icon_max_width",34)
		b.tooltip_text="Poder +%d | Comprar por %d gold"%[item.power,price]
	if kind=="merchant":
		item_button(item_window,"Bolsa de 12 espaços  ·  30 gold",Vector2(20,125),Vector2(420,48),merchant_bag)
	var drop := Label.new()
	drop.text="Vender itens\nArraste um item aqui ou clique nele com o botão direito na mochila."
	drop.position=Vector2(22,250)
	drop.size=Vector2(416,95)
	drop.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	drop.add_theme_color_override("font_color",Color("d4c8b4"))
	item_window.add_child(drop)
	var balance := Label.new()
	balance.text="%d gold"%coins
	balance.position=Vector2(22,391)
	balance.add_theme_color_override("font_color",Color(GOLD))
	item_window.add_child(balance)
	open_trade_bag()

func open_trade_bag():
	if is_instance_valid(trade_bag):
		remember_window("bag",trade_bag)
		trade_bag.hide()
		trade_bag.queue_free()
	var backpack := Backpack.new()
	ui.add_child(backpack)
	trade_bag=backpack
	backpack.setup(self)
	restore_window("bag",backpack)

func merchant_buy(item: Dictionary, price: int):
	if not is_trade_open() or not trade_near(): return
	if coins<price or not bag_has_space(item):
		notice.text = "Ouro insuficiente ou bolsa cheia"
		return
	coins -= price
	bag_items.append(ItemCatalog.enrich(item.duplicate(true)))
	refresh_bags()
	open_trade(active_trade)

func merchant_bag():
	if not is_trade_open() or active_trade!="merchant" or not trade_near(): return
	var index = bag_sizes.find(0)
	if index<0 or coins<30: return
	coins -= 30
	bag_sizes[index] = 12
	refresh_bags()
	open_trade(active_trade)

func merchant_sell(index: int):
	if not is_trade_open() or not trade_near() or index<0 or index>=bag_items.size(): return
	coins += maxi(0,int(bag_items[index].get("price",0)))
	bag_items.remove_at(index)
	refresh_bags()
	open_trade(active_trade)

func build_forge(q: Vector2):
	if forest and not is_finite(forest.height(q.x,q.y)): return
	forge_station = Node3D.new()
	add_child(forge_station)
	forge_stations.append(forge_station)
	forge_station.position = Vector3(q.x,land_height(q.x,q.y),q.y)
	part(forge_station,Vector3(0,0.6,0),Vector3(2.2,1.2,1.6),"55504a")
	part(forge_station,Vector3(0,1.25,0),Vector3(1.4,0.2,1.0),"e47735")
	if not ExpansionAssets.spawn(forge_station,"props","Anvil_Log.gltf",Vector3(1.8,0,0),1.15):
		part(forge_station,Vector3(1.8,0.45,0),Vector3(0.55,0.9,0.55),"65513c")
		part(forge_station,Vector3(1.8,1.0,0),Vector3(1.1,0.25,0.5),"343b42")
	ExpansionAssets.spawn(forge_station,"props","Workbench.gltf",Vector3(-2.1,0,0),1.15)
	ExpansionAssets.spawn(forge_station,"weapons","sword_A.gltf",Vector3(-2.1,1.16,0),0.8,PI/2)
	ExpansionAssets.spawn(forge_station,"weapons","shield_A.gltf",Vector3(-2.7,0,0.6),0.8)
	var npc = pivot(forge_station,Vector3(0,0,-1.3))
	_new_npc(npc,"farmer")
	var light := OmniLight3D.new()
	light.light_color = Color("#ff913f")
	light.omni_range = 5.0
	light.position.y = 1.5
	forge_station.add_child(light)
	var label := Label3D.new()
	label.text = "Ferreiro de Âmbar"
	label.position.y = 2.6
	label.font_size = 48
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	forge_station.add_child(label)
	register_npc(forge_station,npc,"forge",3.25)

func near_forge() -> bool:
	if not is_instance_valid(hero): return false
	for station in forge_stations:
		if is_instance_valid(station) and hero.global_position.distance_to(station.global_position)<=4.0:
			forge_station=station
			return true
	return false

func open_supply_quest():
	if not near_forge():
		notice.text = "Procure a ferraria de Âmbar para a missão de suprimentos"
		return
	close_items()
	release_mouse()
	auto_run = false
	item_mode = "supply_quest"
	item_window = box(390,150,500,350)
	var heading := Label.new()
	heading.position = Vector2(20,18)
	heading.text = "Suprimentos para Âmbar"
	heading.add_theme_font_size_override("font_size",22)
	item_window.add_child(heading)
	var description := Label.new()
	description.position = Vector2(20,65)
	description.size = Vector2(460,110)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.text = "A ferraria precisa de cobre para abastecer os guardas. Entregue 3 barras de cobre."
	if supply_quest_stage==2: description.text = "Obrigado! Os guardas já receberam os suprimentos."
	item_window.add_child(description)
	var progress := Label.new()
	progress.position = Vector2(20,185)
	progress.text = "Barras disponíveis: %d / 3"%int(mining_materials.get("copper_bar",0))
	item_window.add_child(progress)
	var reward := Label.new()
	reward.position = Vector2(20,220)
	reward.text = "Recompensa: 40 gold e 100 XP"
	item_window.add_child(reward)
	if supply_quest_stage==0:
		item_button(item_window,"Aceitar missão",Vector2(20,260),Vector2(460,36),accept_supply_quest)
	elif supply_quest_stage==1:
		var claim = item_button(item_window,"Entregar 3 barras",Vector2(20,260),Vector2(460,36),claim_supply_quest)
		claim.disabled = int(mining_materials.get("copper_bar",0))<3
	item_button(item_window,"Fechar",Vector2(20,305),Vector2(460,32),close_items)

func accept_supply_quest():
	if supply_quest_stage!=0 or not near_forge(): return
	supply_quest_stage = 1
	save_inventory()
	close_items()
	notice.text = "Missão aceita: Suprimentos para Âmbar"

func claim_supply_quest():
	if supply_quest_stage!=1 or not near_forge(): return
	if int(mining_materials.get("copper_bar",0))<3: return
	mining_materials["copper_bar"] -= 3
	supply_quest_stage = 2
	coins += 40
	xp += 100
	save_mining()
	refresh_bags()
	save_inventory()
	open_supply_quest()

func open_forge():
	if not near_forge():
		notice.text = "Aproxime-se da ferraria"
		return
	close_items()
	release_mouse()
	auto_run = false
	item_mode = "forge"
	item_window = box(420,170,440,350)
	item_button(item_window,"Fechar",Vector2(325,10),Vector2(100,30),close_items)
	item_button(item_window,"Fundir cobre (2 minérios)",Vector2(20,55),Vector2(400,42),func(): forge_recipe({"copper":2},"copper_bar",""))
	item_button(item_window,"Fundir bronze (1 cobre + 1 estanho)",Vector2(20,105),Vector2(400,42),func(): forge_recipe({"copper":1,"tin":1},"bronze_bar",""))
	item_button(item_window,"Fundir ferro (2 minérios)",Vector2(20,155),Vector2(400,42),func(): forge_recipe({"iron":2},"iron_bar",""))
	item_button(item_window,"Arma de bronze (3 barras)",Vector2(20,205),Vector2(400,42),func(): forge_recipe({"bronze_bar":3},"","Arma principal"))
	item_button(item_window,"Arma de ferro (3 barras)",Vector2(20,255),Vector2(400,42),func(): forge_recipe({"iron_bar":3},"","Arma principal"))

func forge_recipe(cost: Dictionary, output: String, slot: String):
	if not near_forge(): return
	for kind in cost:
		if int(mining_materials.get(kind,0))<int(cost[kind]):
			notice.text = "Materiais insuficientes"
			return
	if not slot.is_empty() and bag_used()>=bag_capacity():
		notice.text = "Bolsa cheia"
		return
	for kind in cost:
		mining_materials[kind] -= cost[kind]
	if not output.is_empty():
		mining_materials[output] = int(mining_materials.get(output,0))+1
		notice.text = "Barra produzida"
	else:
		var iron := cost.has("iron_bar")
		bag_items.append(ItemCatalog.fresh({"name":("Arma de ferro" if iron else "Arma de bronze")+" • "+CLASSES[selected_class],"kind":"equip","slot":slot,"class":selected_class,"power":10 if iron else 6,"rarity":2 if iron else 1,"price":15 if iron else 10}))
		refresh_bags()
		notice.text = "Equipamento fabricado"
	save_mining()

func box(x,y,w,h):
	var n = Panel.new()
	ui.add_child(n)
	n.position = Vector2(x,y)
	n.size = Vector2(w,h)
	var style = StyleBoxFlat.new()
	style.bg_color = Color("111c28ed")
	style.set_border_width_all(1)
	style.border_color = Color("8c795b")
	style.shadow_color = Color("00000088")
	style.shadow_size = 8
	style.set_corner_radius_all(16)
	n.add_theme_stylebox_override("panel",style)
	return n

func txt(x,y,s,size=18,c="ffffff"):
	var n = Label.new()
	ui.add_child(n)
	n.position = Vector2(x,y)
	n.text = s
	n.add_theme_font_size_override("font_size",size)
	n.add_theme_color_override("font_color",Color(c))
	n.add_theme_constant_override("outline_size",4)
	return n

func btn(x,y,w,s,f):
	var n = Button.new()
	ui.add_child(n)
	n.position = Vector2(x,y)
	n.size = Vector2(w,39)
	n.text = s
	n.pressed.connect(f)
	n.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	n.focus_mode = Control.FOCUS_NONE
	n.add_theme_color_override("font_color",Color("ffdc96"))
	return n

func clear():
	body_panel = null
	for n in ui.get_children():
		ui.remove_child(n)
		n.queue_free()

var art

var choices = []
var dye_buttons = []


var stats
var serif = SystemFont.new()

func portrait(parent,region,extent):
	var atlas = AtlasTexture.new()
	atlas.atlas = art
	atlas.region = region
	var pic = TextureRect.new()
	parent.add_child(pic)
	pic.texture = atlas
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.size = extent
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return pic

func frame(n,active):
	var style = StyleBoxFlat.new()
	style.bg_color = Color("392b20" if active else "11172a")
	style.border_color = Color("ffcd67" if active else "75654c")
	style.set_border_width_all(3 if active else 1)
	style.set_corner_radius_all(6)
	style.shadow_color = Color("dca64788" if active else "00000055")
	style.shadow_size = 7 if active else 2
	n.add_theme_stylebox_override("normal",style)
	var hover = style.duplicate()
	hover.border_color = Color("ffe6a6")
	hover.bg_color = style.bg_color.lightened(0.12)
	n.add_theme_stylebox_override("hover",hover)
	n.add_theme_stylebox_override("pressed",hover)


func studio_setup():
	dais=pivot(self,Vector3.ZERO)
	for j in range(5):
		var mat=["202534","bd9454","2a3041","bb8a46","1e2736"][j]
		var r=[4.8,2.76,2.716,2.42,2.4][j]
		var disk=part(dais,Vector3(0,-.029+j*.002,0),Vector3(r,.084,r),mat,2)
		disk.mesh.radial_segments=96
	for j in range(24):
		var t=TAU*j/24
		part(dais,Vector3(1.29*cos(t),.022,1.29*sin(t)),Vector3(.059,.004,.059),"c09c62").rotation.y=.785-t
	studio = pivot(self,Vector3(0,STAGE_Y,0))
	# Rotunda de pedra, com arcadas abertas e vitrais.
	part(studio,Vector3(0,-0.16,0),Vector3(32,0.25,32),"777c89")
	for x in range(-7,8):
		for z in range(-7,8):
			part(studio,Vector3(x*1.5,-0.025,z*1.5),Vector3(1.47,0.06,1.47),"a3a6ae" if (x+z)%2==0 else "626b80")
	for j in range(12):
		var ang = TAU*j/12.0
		var p = Vector3(cos(ang)*9.5,0,sin(ang)*9.5)
		var bay = pivot(studio,p)
		bay.rotation.y = -ang
		for k in range(14):
			part(bay,Vector3(0,0.25+k*0.48,0),Vector3(0.85,0.46,0.85),["a8a9ad","9298a4","b5b6ba"][k%3],2)
		for y in [0.25,0.65,6.6,7.0]:
			part(bay,Vector3(0,y,0),Vector3(1.28,0.28,1.28),"d1c3a4",2)
		for k in range(15):
			var t = PI*(k+0.5)/15.0
			var stone = part(bay,Vector3(-0.65,4.3+2.45*sin(t),2.45+2.45*cos(t)),Vector3(0.8,0.64,0.55),["a8a9ad","9298a4","b5b6ba"][k%3])
			stone.rotation.x = t-PI/2
		for row in range(3):
			for k in range(5):
				part(bay,Vector3(-0.45,0.25+row*0.48,0.6+k*0.83),Vector3(0.48,0.45,0.80),"858d9d")
		var banner = part(bay,Vector3(-0.68,3.25,0),Vector3(0.08,2.7,0.8),"304b72")
		part(bay,Vector3(-0.74,3.25,0),Vector3(0.07,0.65,0.12),GOLD)
		part(bay,Vector3(-0.74,3.25,0),Vector3(0.07,0.12,0.48),GOLD)
		var lamp = OmniLight3D.new()
		studio.add_child(lamp)
		lamp.position = p*0.83+Vector3.UP*2.6
		lamp.light_color = Color("ffd19a")
		lamp.light_energy = 1.5
		lamp.omni_range = 6.0
		part(bay,Vector3(-0.95,2.6,0),Vector3(0.19,0.38,0.19),"ff743e",3)
	key_light=OmniLight3D.new()
	edge_light=OmniLight3D.new()
	add_child(key_light)
	add_child(edge_light)
	key_light.position=Vector3(1.8,3.2,-1.48)
	key_light.light_color=Color("ffe3c5")
	key_light.light_energy=3.6
	key_light.omni_range=5
	edge_light.position=Vector3(-1.54,2.71,.91)
	edge_light.omni_range=4
	edge_light.light_color=Color("90cbff")
	edge_light.light_energy=3.6


	for node in [dais, key_light, edge_light]:
		node.position.y += STAGE_Y

func centered(x,y,width,label,size=16,color="ffdfa1",classic=false):
	var n = txt(x,y,label,size,color)
	n.size.x = width
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if classic: n.add_theme_font_override("font",serif)
	return n

func load_portraits():
	if atlas_texture: return
	if ResourceLoader.exists(PORTRAITS):
		atlas_texture = load(PORTRAITS)
	if not atlas_texture and FileAccess.file_exists(PORTRAITS):
		var image = Image.new()
		if image.load_png_from_buffer(FileAccess.get_file_as_bytes(PORTRAITS)) == OK:
			image.generate_mipmaps()
			atlas_texture = ImageTexture.create_from_image(image)

func creation():
	clear_selection()
	cancel_gather()
	combat_epoch += 1
	_cancel_cast()
	close_social_menu()
	stop_social()
	close_items()
	menu = true
	if forest: forest.set_active(false)
	face_view = false
	preview = 0
	shared_preview = false
	release_mouse()
	auto_run = false
	velocity = Vector3.ZERO
	rain.emitting = false
	rain.hide()
	sun.light_energy = 0.32
	get_viewport().world_3d.environment.fog_enabled = false
	get_viewport().world_3d.environment.ambient_light_energy = 0.68
	for node in [studio,dais,key_light,edge_light]: node.show()
	clear()
	choices.clear()
	sex_buttons.clear()
	dye_buttons.clear()
	preview_buttons.clear()
	thumbnails.clear()
	load_portraits()
	serif.font_names = PackedStringArray(["Georgia","Times New Roman"])
	box(8,8,326,704)
	box(946,8,326,704)
	centered(0,24,342,"M Y T H O R I A",28,"ffda92",true)
	centered(0,77,342,"ESCOLHA A LINHAGEM",15,"d7c2a0")
	for i in RaceDB.order.size():
		var id = RaceDB.order[i]
		var x = 15+79*(i%4)
		var y = 108+121*(i/4)
		var b = btn(x,y,75,"",select.bind(i))
		b.size.y = 115
		b.tooltip_text = RaceDB.get_race(id).summary
		var pic = TextureRect.new()
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		pic.position = Vector2(5,5)
		pic.size = Vector2(65,80)
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		var portrait_path: String = RaceDB.get_race(id).get("portrait", "")
		if not portrait_path.is_empty():
			if ResourceLoader.exists(portrait_path):
				pic.texture = load(portrait_path) as Texture2D
			elif FileAccess.file_exists(portrait_path):
				var portrait := Image.load_from_file(portrait_path)
				if portrait and not portrait.is_empty():
					portrait.generate_mipmaps()
					pic.texture = ImageTexture.create_from_image(portrait)
		b.add_child(pic)
		thumbnails.append(pic)
		centered(x-4,y+89,83,RaceDB.get_race(id).name,12,"ffe4ba")
		choices.append(b)
	for i in 2:
		var b = btn(20+154*i,596,148,TYPES[i],change_sex.bind(SEXES[i]))
		sex_buttons.append(b)
	var available := 0
	for id in RaceDB.order:
		for option in SEXES:
			if RaceDB.model_exists(id,option): available += 1
	centered(0,660,342,"%d linhagens    ·    %d personagens" % [RaceDB.order.size(),available],15,"c2cbdd")
	centered(938,29,342,"ESCOLHA A CLASSE",23,"ffda92",true)
	var class_buttons = []
	var symbols = ["⚔","🛡","🔥","🏹","🗡","✨","💀","🌿"]
	for i in CLASSES.size():
		var class_button = btn(975,68+i*43,268,symbols[i]+"   "+CLASSES[i],func():
			selected_class = i
			for j in class_buttons.size(): frame(class_buttons[j],j==i)
			class_description.text = CLASS_DESC[i]
			entry.disabled = not is_instance_valid(hero) or not hero.visible
			entry.text = "ENTRAR NO VALE    ›"
		)
		class_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		class_button.add_theme_font_size_override("font_size",17)
		class_buttons.append(class_button)
		frame(class_button,i==selected_class)
	class_description = centered(950,419,320,CLASS_DESC[selected_class],15,"efe1c9")
	txt(976,457,"NOME",14,GOLD)
	namebox = LineEdit.new()
	ui.add_child(namebox)
	namebox.position = Vector2(975,485)
	namebox.size = Vector2(268,45)
	namebox.max_length = 16
	namebox.text = nick
	namebox.text_submitted.connect(func(_s): play())
	detail_button = btn(975,560,268,"Ver rosto em 3D",toggle_detail)
	frame(detail_button,false)
	entry = btn(975,626,268,"ENTRAR NO VALE    ›",play)
	entry.size.y = 60
	frame(entry,true)
	animation_picker = OptionButton.new()
	ui.add_child(animation_picker)
	animation_picker.position = Vector2(365,562)
	animation_picker.size = Vector2(550,36)
	animation_picker.add_item("Testar animações (biblioteca compartilhada)")
	for clip in Model.SHARED.catalog():
		animation_picker.add_item(clip)
	animation_picker.item_selected.connect(func(index):
		if not hero: return
		shared_preview = index > 0
		hero.play(StringName("shared/"+animation_picker.get_item_text(index)) if index > 0 else &"Idle",0.15)
	)
	box(350,608,580,104)
	title = centered(342,622,596,"",23,GOLD,true)
	stats = centered(342,17,596,"Arraste para girar o personagem",14,"c4d0dc")
	look_buttons.clear()
	for j in LOOK_TABS.size():
		var b = btn(361+92*j,663,87,LOOK_TABS[j],toggle_look.bind(LOOK_TABS[j]))
		b.add_theme_font_size_override("font_size",14)
		b.disabled = true
		look_buttons.append(b)
	body_button = btn(821,663,101,"Corpo",toggle_body_config)
	body_button.disabled = true
	select(race)

func close_body_config():
	if is_instance_valid(body_panel):
		body_panel.hide()
		body_panel.queue_free()
	body_panel = null
	look_tab = ""

func look_key() -> String: return RaceDB.order[race]+"_"+sex

## Guarda a escolha e redesenha o personagem na hora.
func set_look(part: String, value: Variant):
	if not menu or not hero: return
	hero.look[part] = value
	Appearance.apply(hero,hero.look)
	Appearance.write(file,look_key(),hero.look)

func look_heading(text: String, height: float):
	close_body_config()
	body_panel = box(355,600-height,570,height)
	var heading := Label.new()
	body_panel.add_child(heading)
	heading.position = Vector2(15,8)
	heading.text = text
	heading.add_theme_color_override("font_color",Color(GOLD))
	item_button(body_panel,"×",Vector2(526,5),Vector2(33,29),close_body_config)

func look_chips(names: Array, chosen: int, y: float, pick: Callable) -> float:
	var at := Vector2(15,y)
	for i in names.size():
		var wide := 26.0+9.0*String(names[i]).length()
		if at.x+wide>555: at = Vector2(15,at.y+37)
		var b = item_button(body_panel,names[i],at,Vector2(wide,31),pick.bind(i))
		b.add_theme_font_size_override("font_size",14)
		frame(b,i==chosen)
		at.x += wide+7
	return at.y+40

func look_swatches(colors: Array, chosen: int, y: float, pick: Callable) -> float:
	var at := Vector2(15,y)
	for i in colors.size():
		var entry_color: Array = colors[i]
		var plain: bool = entry_color[1]==""
		var b = item_button(body_panel,"Original" if plain else "",at,Vector2(78 if plain else 34,31),pick.bind(i))
		b.add_theme_font_size_override("font_size",13)
		b.tooltip_text = entry_color[0]
		frame(b,i==chosen)
		if not plain:
			for state in ["normal","hover","pressed"]:
				var skin: StyleBoxFlat = b.get_theme_stylebox(state).duplicate()
				skin.bg_color = Color(entry_color[1])
				b.add_theme_stylebox_override(state,skin)
		at.x += (84 if plain else 41)
	return y+40

func toggle_look(tab: String):
	if is_instance_valid(body_panel) and look_tab==tab:
		close_body_config()
		return
	if not hero or hero.look.is_empty(): return
	if not face_view and tab!="Pele": toggle_detail()
	var look: Dictionary = hero.look
	var id: String = RaceDB.order[race]
	var again := func(part: String, value: Variant):
		set_look(part,value)
		look_tab = ""
		toggle_look(tab)
	match tab:
		"Cabelo":
			var styles: Array = Appearance.hair_options(look_key())
			look_heading("Penteado e cor",158)
			var y := look_chips(styles,styles.find(look.cabelo),42,func(i): again.call("cabelo",styles[i]))
			look_swatches(Appearance.HAIR_COLORS,look.cor_cabelo,y,func(i): again.call("cor_cabelo",i))
		"Barba":
			var styles: Array = Appearance.beard_options(look_key())
			look_heading("Barba (usa a cor do cabelo)",162)
			var y := look_chips(styles,styles.find(look.barba),42,func(i): again.call("barba",styles[i]))
			look_swatches(Appearance.HAIR_COLORS,look.cor_cabelo,y,func(i): again.call("cor_cabelo",i))
		"Olhos":
			look_heading("Cor dos olhos",86)
			look_swatches(Appearance.EYES,look.olhos,42,func(i): again.call("olhos",i))
		"Pele":
			look_heading("Cor da pelagem" if id in Appearance.FUR else "Tom de pele",86)
			var tones: Array = [["Original",""]]
			for c in Appearance.skins(id): tones.append(["Tom %d"%tones.size(),c])
			look_swatches(tones,look.pele,42,func(i): again.call("pele",i))
		"Marcas":
			look_heading("Pinturas de guerra",125)
			var y := look_chips(Appearance.MARKS,look.marca,42,func(i): again.call("marca",i))
			look_swatches(Appearance.MARK_COLORS,look.cor_marca,y,func(i): again.call("cor_marca",i))
	look_tab = tab

func toggle_body_config():
	if is_instance_valid(body_panel) and look_tab=="Corpo":
		close_body_config()
		return
	if not hero: return
	var rows: Array = []
	if not hero.look.is_empty(): rows = [["Músculos","musculos",-0.6],["Porte","porte",-0.6]]
	if hero.body_shape_index >= 0: rows.append(["Glúteos","gluteos",-0.5])
	if rows.is_empty(): return
	look_heading("Corpo",52+38*rows.size())
	look_tab = "Corpo"
	if face_view: toggle_detail()
	for i in rows.size():
		var row: Array = rows[i]
		var label := Label.new()
		body_panel.add_child(label)
		label.position = Vector2(15,45+38*i)
		label.text = row[0]
		var slider := HSlider.new()
		body_panel.add_child(slider)
		slider.position = Vector2(115,46+38*i)
		slider.size = Vector2(360,26)
		slider.min_value = row[2]
		slider.max_value = 1.0
		slider.step = 0.05
		slider.value = hero.glute_value if row[1]=="gluteos" else float(hero.look[row[1]])
		slider.tooltip_text = "Intensidade do ajuste de volume (não é uma medida corporal)"
		var value_label := Label.new()
		body_panel.add_child(value_label)
		value_label.position = Vector2(487,45+38*i)
		value_label.text = "%+d%%" % roundi(slider.value*100)
		slider.value_changed.connect(func(value):
			if not menu or not hero: return
			value_label.text = "%+d%%" % roundi(value*100)
			if row[1]=="gluteos":
				hero.set_glutes(value)
				file.set_value("corpo",look_key()+"_gluteos",value)
			else:
				hero.look[row[1]] = value
				Appearance.body(hero,true)
				Appearance.write(file,look_key(),hero.look)
		)

func change_sex(value):
	if sex == value: return
	sex = value
	select(race)

func change_color(value):
	if dye == value: return
	dye = value
	var angle = hero.rotation.y if hero else -0.35
	select(race)
	if hero: hero.rotation.y = angle

func select(i):
	if not menu: return
	close_body_config()
	if is_instance_valid(body_button): body_button.disabled = true
	var id = RaceDB.order[i]
	race = i
	if not RaceDB.model_exists(id,sex):
		var other := "F" if sex == "M" else "M"
		if RaceDB.model_exists(id,other):
			sex = other
	for j in sex_buttons.size():
		var available := RaceDB.model_exists(id,SEXES[j])
		sex_buttons[j].disabled = not available
		sex_buttons[j].tooltip_text = "" if available else "Modelo 3D ainda não instalado"
	if not RaceDB.model_exists(id,sex):
		entry.disabled = true
		title.text = RaceDB.get_race(id).name.to_upper()
		stats.text = "Modelo 3D ainda não instalado"
		if hero: hero.hide()
		for j in choices.size(): frame(choices[j],j==i)
		return
	var model = Model.new()
	add_child(model)
	if not model.setup(id,sex):
		model.free()
		entry.disabled = true
		stats.text = "Não foi possível carregar %s (%s)" % [id,sex]
		if hero: hero.hide()
		return
	if hero: hero.free()
	hero = model
	hero.set_glutes(float(file.get_value("corpo",id+"_"+sex+"_gluteos",0.0)))
	var custom: bool = Appearance.ready_for(hero)
	if custom: Appearance.apply(hero,Appearance.read(file,id+"_"+sex))
	if is_instance_valid(body_button): body_button.disabled = not custom and hero.body_shape_index < 0
	for j in look_buttons.size():
		if not is_instance_valid(look_buttons[j]): continue
		look_buttons[j].disabled = not custom or (LOOK_TABS[j]=="Barba" and Appearance.beard_options(id+"_"+sex).is_empty()) or (LOOK_TABS[j]=="Cabelo" and not Appearance.can_dye(id+"_"+sex))
		look_buttons[j].tooltip_text = "" if not look_buttons[j].disabled else (("Este corpo não tem barba separada" if LOOK_TABS[j]=="Barba" else "Esta linhagem não tem cabelo") if custom else "Disponível quando o modelo final desta raça chegar")
	race = i
	GameState.selected_race = id
	GameState.selected_sex = sex
	hero.name = "Heroi"
	hero.position = Vector3(0,STAGE_Y+0.022,0)
	hero.rotation.y = -0.35
	hero.clip_finished.connect(finished_preview)
	entry.disabled = false
	entry.text = "ENTRAR NO VALE    ›"
	stats.text = "Terra natal: %s    ·    arraste para girar" % RaceDB.get_race(id).get("home","Vale")
	var index = SEXES.find(sex)
	title.text = RaceDB.get_race(id).name.to_upper()+"    ·    "+TYPES[index]
	for j in choices.size():
		frame(choices[j],j==i)
		var portrait_variant: String = RaceDB.get_race(RaceDB.order[j]).get("portrait_"+sex, "")
		if not portrait_variant.is_empty():
			if ResourceLoader.exists(portrait_variant):
				thumbnails[j].texture = load(portrait_variant) as Texture2D
			elif FileAccess.file_exists(portrait_variant):
				var portrait := Image.load_from_file(portrait_variant)
				if portrait and not portrait.is_empty():
					portrait.generate_mipmaps()
					thumbnails[j].texture = ImageTexture.create_from_image(portrait)
		elif atlas_texture and j < 12:
			var atlas = AtlasTexture.new()
			atlas.atlas = atlas_texture
			atlas.region = Rect2((j%3)*180,(j/3+index*4)*150,180,150)
			thumbnails[j].texture = atlas
	for j in sex_buttons.size(): frame(sex_buttons[j],index==j)
	for j in dye_buttons.size(): frame(dye_buttons[j],j==dye)
	if is_instance_valid(animation_picker):
		var normal_count := Model.SHARED.catalog().size()+1
		while animation_picker.item_count>normal_count: animation_picker.remove_item(animation_picker.item_count-1)
		if hero.uses_female_motion:
			for clip in ["Sprint","Jump forward","Run, jump, stop, run"]:
				if not clip in Model.SHARED.catalog() and hero.has_clip(StringName("shared/"+clip)):
					animation_picker.add_item(clip)
		animation_picker.select(0)
	shared_preview = false
	preview_clip(preview)
	portrait_camera()
	# Atualiza a interface antes dos complementos visuais opcionais.
	if not model.uses_custom_art:
		preload("res://scripts/characters/face.gd").fit(model.skeleton,model.model_mesh,id,sex)
		preload("res://scripts/characters/regalia.gd").fit(model.skeleton,model.model_mesh,id,sex,Color(CAP[dye]))

func preview_clip(index):
	if not hero or not menu: return
	preview = index
	for j in preview_buttons.size(): frame(preview_buttons[j],index==j)
	hero.play(PREVIEW[index],0.15)

func finished_preview(_state):
	if menu:
		if shared_preview and is_instance_valid(animation_picker):
			animation_picker.select(0)
			shared_preview = false
		preview_clip(0)

func toggle_detail():
	face_view = not face_view
	portrait_camera()

func portrait_camera():
	if not hero: return
	var h = maxf(hero.model_height,hero.head_height * 1.10)
	var focus = h * 0.425
	var height_in_view = h * 1.435
	var distance = 4.40
	if face_view:
		focus = hero.head_height - h * 0.042
		height_in_view = h * 0.42
		distance = 1.86
		detail_button.text = "Ver corpo inteiro"
	else:
		detail_button.text = "Ver rosto em 3D"
	var center = hero.position + Vector3.UP * focus
	cam.position = center + Vector3(0,h*(0.027 if face_view else 0.195),-distance)
	cam.fov = rad_to_deg(2*atan(height_in_view/(2*distance)))
	cam.look_at(center)

func bar(y,c):
	var n = ProgressBar.new()
	n.add_theme_font_size_override("font_size",9)
	ui.add_child(n)
	n.position = Vector2(38,y)
	n.size = Vector2(261,16)
	n.show_percentage = false
	var style = StyleBoxFlat.new()
	style.bg_color = Color(c)
	style.set_corner_radius_all(8)
	var background := StyleBoxFlat.new()
	background.bg_color = Color("283444")
	background.set_corner_radius_all(8)
	n.add_theme_stylebox_override("background",background)
	n.add_theme_stylebox_override("fill",style)
	n.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return n

func play():
	combat_epoch += 1
	combat_target = null
	selected_target=null
	selected_npc={}
	portrait_target=null
	combat_time = 0.0
	if not menu or not hero or entry.disabled: return
	# Retarget the social animations at the entrance, not in the middle of
	# gameplay when the player clicks an emote for the first time.
	if hero.uses_shared_gait:
		for action in SOCIAL_ACTIONS: hero.prepare_clip(StringName("shared/"+action[1]))
		for clip in [&"shared/Swim forward",&"shared/Tread water",&"shared/Bend and pick up"]: hero.prepare_clip(clip)
	hud_elapsed = 0.0
	last_clouds = -1.0
	last_game_cursor = -1
	for node in [studio,dais,key_light,edge_light]: node.hide()
	nick = namebox.text.strip_edges()
	if nick.is_empty(): nick = "Auren"
	for pair in [["nome",nick],["race_id",RaceDB.order[race]],["sex",sex],["classe",CLASSES[selected_class]]]:
		file.set_value("heroi",pair[0],pair[1])
	if OS.get_cmdline_user_args().is_empty(): file.save("user://avatar.cfg")
	menu = false
	clear()
	release_mouse()
	if forest: forest.set_active(true)
	# Transfer the same instance from the studio to the valley.
	hero.position = spawn_point
	hero.rotation = Vector3.ZERO
	hero.play(&"Idle",0.0)
	hero.anim.advance(0)
	velocity = Vector3.ZERO
	cam.fov = 60
	zoom = 5.25
	camera_arm = zoom
	yaw = 0
	pitch = 0.25
	face = 0
	auto_run = false
	action_time = 0
	respawn_time = 0
	melee_cd = 0
	combo = 0
	get_viewport().world_3d.environment.fog_enabled = true
	rain.show()
	rain.emitting = wet
	hp = 120
	fury_time = 0.0
	ward_time = 0.0
	stealth_time = 0.0
	regen_time = 0.0
	spirit_time = 0.0
	mp = 0 if selected_class==0 else 100
	vy = 0
	jump_windup = 0.0
	leaping = false
	grounded = true
	_reset_swimming()
	xp = 0
	gear = 0
	kills = 0
	boss = false
	cd = []
	cd.resize(Skills.TABLE[selected_class].size())
	cd.fill(0.0)
	skill_state.clear()
	shown_level = 0
	for m in mobs:
		m.node.position = m.home
		m.node.show()
		m.wait = 0.65
		m.stun = 0
		m.label.hide()
		reset_enemy(m)
	player_frame=UnitFrame.new()
	ui.add_child(player_frame)
	player_frame.position=Vector2(18,18)
	player_frame.setup(get_world_3d(),true)
	info=player_frame.heading
	title=player_frame.subtitle
	life=player_frame.life
	mana=player_frame.resource
	player_frame.capture(hero,hero.global_position+Vector3.UP*(hero.head_height+hero.model_height*0.055),hero.model_height*0.68,Vector3.FORWARD)
	target_frame=UnitFrame.new()
	ui.add_child(target_frame)
	target_frame.position=Vector2(509,18)
	target_frame.setup(get_world_3d(),false)
	target_frame.hide()
	box(946,18,315,145)
	txt(967,33,"O PORTÃO DE CINZAS",19,GOLD)
	quest = txt(967,70,"",16)
	spell_bar = Spells.new()
	ui.add_child(spell_bar)
	spell_bar.setup(press_skill, Skills.TABLE[selected_class],resource_name().to_lower())
	cast_panel = box(533,522,214,25)
	var cast_back := StyleBoxFlat.new()
	cast_back.bg_color = Color("101923dc")
	cast_back.set_corner_radius_all(7)
	cast_back.border_color = Color("6b6559")
	cast_back.set_border_width_all(1)
	cast_panel.add_theme_stylebox_override("panel",cast_back)
	cast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cast_label = Label.new()
	cast_label.position = Vector2(8,1)
	cast_label.size = Vector2(198,16)
	cast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cast_label.add_theme_font_size_override("font_size",11)
	cast_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cast_panel.add_child(cast_label)
	cast_progress = ProgressBar.new()
	cast_progress.position = Vector2(8,18)
	cast_progress.size = Vector2(198,4)
	cast_progress.show_percentage = false
	cast_progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("eab464")
	fill.set_corner_radius_all(4)
	cast_progress.add_theme_stylebox_override("fill",fill)
	var track := StyleBoxFlat.new()
	track.bg_color = Color("293540")
	track.set_corner_radius_all(3)
	for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:
		track.set_content_margin(side,0)
		fill.set_content_margin(side,0)
	cast_progress.add_theme_stylebox_override("background",track)
	cast_panel.add_child(cast_progress)
	cast_progress.size = Vector2(198,4)
	cast_panel.hide()
	breath_panel = box(530,101,220,56)
	breath_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	breath_label = Label.new()
	breath_label.position = Vector2(10,3)
	breath_label.size = Vector2(200,19)
	breath_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	breath_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	breath_panel.add_child(breath_label)
	breath_progress = ProgressBar.new()
	breath_progress.position = Vector2(10,25)
	breath_progress.size = Vector2(200,7)
	breath_progress.max_value = BREATH_MAX
	breath_progress.show_percentage = false
	breath_progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var breath_fill := StyleBoxFlat.new()
	breath_fill.bg_color = Color("54cde5")
	breath_fill.set_corner_radius_all(4)
	breath_progress.add_theme_stylebox_override("fill",breath_fill)
	breath_panel.add_child(breath_progress)
	var swim_help := Label.new()
	swim_help.text = "Espaço: subir  •  Ctrl: mergulhar"
	swim_help.position = Vector2(10,36)
	swim_help.size = Vector2(200,18)
	swim_help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	swim_help.add_theme_font_size_override("font_size",12)
	swim_help.mouse_filter = Control.MOUSE_FILTER_IGNORE
	breath_panel.add_child(swim_help)
	breath_panel.hide()
	notice = centered(240,563,800,"Explore a floresta. Siga a estrada do leste para outras cidades." if forest else "Siga a trilha até o portão.",18,"ffffff")
	txt(23,601,"Botão direito    Atacar / Interagir",16,"ffdd99")
	txt(23,627,"W/S  Mover    A/D  Girar\nQ/E  Lado    Shift  Andar\nR  Correr    Espaço  Pular",13)
	var help = txt(830,482,"Defesa automática     T   Chuva\nZ   Guardar / Sacar      Esc   Parar\nF4   Trocar herói\nArraste com o mouse para girar",14)
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	help.size.x = 424
	bag_items.clear()
	equipped_items.clear()
	weapons_sheathed=false
	coins = 0
	bag_sizes = [16,0,0,0,0]
	bag_page = -1
	bag_search = ""
	load_inventory()
	refresh_equipment_visuals()
	bag_status = txt(1000,580,"0/16   •   0 gold",14,GOLD)
	bag_buttons.clear()
	for i in range(5):
		var bag: Button = btn(1000+i*50,605,46,"",open_bag_slot.bind(i))
		bag.size = Vector2(46,42)
		bag_buttons.append(bag)
	refresh_bags()
	social_button = btn(1000,650,105,"Emotes",toggle_social_menu)
	social_button.tooltip_text = "Danças e ações sociais"
	btn(1110,650,135,"C  •  Equipamentos",func(): toggle_items("equip"))
	camera_follow(0.016)
	update_hud()

func release_mouse():
	hold_left = false
	hold_right = false
	dragging = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _notification(what):
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		release_mouse()
		auto_run = false

func _input(e):
	if is_instance_valid(discard_dialog) and discard_dialog.visible: return
	if menu:
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			dragging = e.pressed and Rect2(342,0,596,606).has_point(e.position) and not (is_instance_valid(body_panel) and body_panel.get_global_rect().has_point(e.position))
		if e is InputEventMouseMotion and dragging and hero:
			hero.rotation.y += e.relative.x * 0.012
		return
	if e is InputEventMouseButton:
		if pointer_over_items(e.position) and not (hold_left or hold_right): return
		if is_instance_valid(social_panel):
			if social_panel.get_global_rect().has_point(e.position) and not (hold_left or hold_right): return
			if e.pressed and not (get_viewport().gui_get_hovered_control() is Button):
				close_social_menu()
	if aim_slot>=0 and e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT] and not (hold_left or hold_right):
		if get_viewport().gui_get_hovered_control() is Button: return
		if e.button_index==MOUSE_BUTTON_LEFT: confirm_aim()
		else: stop_aim()
		get_viewport().set_input_as_handled()
		return
	if e is InputEventMouseMotion and (hold_left or hold_right):
		moved += e.relative.length()
		if Input.mouse_mode==Input.MOUSE_MODE_VISIBLE and moved>=6:
			Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
		if moved>=6 or hold_right:
			yaw -= e.relative.x*0.004
			if hold_right: face = yaw
			pitch = clampf(pitch+e.relative.y*0.004,-0.08,1.14)
	if e is InputEventMouseButton:
		if e.pressed and (get_viewport().gui_get_hovered_control() is Button or get_viewport().gui_get_hovered_control() is ProgressBar): return
		if e.pressed and e.button_index==MOUSE_BUTTON_RIGHT and not (hold_left or hold_right) and interact_pointer(e.position):
			get_viewport().set_input_as_handled()
			return
		if e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_UP: zoom = maxf(0.90,zoom-0.30)
		if e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_DOWN: zoom = minf(13,zoom+0.35)
		if e.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
			var right = e.button_index == MOUSE_BUTTON_RIGHT
			if e.pressed and not (hold_left or hold_right):
				moved = 0
				pointer_origin = e.position
				if right: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			elif e.pressed:
				moved = 10
				Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
			var click = not e.pressed and (hold_right if right else hold_left) and not (hold_left if right else hold_right) and moved<6
			if right: hold_right = e.pressed
			else: hold_left = e.pressed
			if not hold_left and not hold_right and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
				get_viewport().warp_mouse(pointer_origin)
			if click:
				if right: interact_pointer(pointer_origin)
				else: select_pointer(pointer_origin)
	if e is InputEventKey and e.pressed and not e.echo:
		if get_viewport().gui_get_focus_owner() is LineEdit and e.keycode!=KEY_ESCAPE: return
		match e.keycode:
			KEY_F: gather_resource()
			KEY_L: brew_potion()
			KEY_G: open_forge()
			KEY_K: open_supply_quest()
			KEY_H: open_merchant()
			KEY_J: interact_city_quest()
			KEY_M: show_mining_materials()
			KEY_C: toggle_items("equip")
			KEY_V: toggle_items("admin")
			KEY_Z:
				if respawn_time<=0 and action_time<=0 and casting_slot<0:
					set_weapons_sheathed(not weapons_sheathed)
					if weapons_sheathed:combat_target=null;combat_time=0.0
					get_viewport().set_input_as_handled()
			KEY_B:
				bag_page = -1
				bag_search = ""
				toggle_items("bag")
			KEY_ESCAPE:
				clear_selection()
				cancel_gather()
				stop_aim()
				_cancel_cast("Magia cancelada")
				close_social_menu()
				stop_social()
				close_items()
				release_mouse()
				auto_run = false
			KEY_NUMLOCK, KEY_R: auto_run = not auto_run
			KEY_F4:
				if not e.alt_pressed: creation()
			KEY_F8: toggle_performance()
			KEY_T:
				wet = not wet
				rain.emitting = wet
			KEY_SPACE:
				if is_instance_valid(item_window): close_items()
				cancel_gather()
				if grounded and respawn_time <= 0 and jump_windup<=0.0:
					_cancel_cast("Magia interrompida pelo salto")
					start_jump()
			KEY_1, KEY_KP_1: press_skill(0+(10 if e.shift_pressed else 0))
			KEY_2, KEY_KP_2: press_skill(1+(10 if e.shift_pressed else 0))
			KEY_3, KEY_KP_3: press_skill(2+(10 if e.shift_pressed else 0))
			KEY_4, KEY_KP_4: press_skill(3+(10 if e.shift_pressed else 0))
			KEY_5, KEY_KP_5: press_skill(4+(10 if e.shift_pressed else 0))
			KEY_6, KEY_KP_6: press_skill(5+(10 if e.shift_pressed else 0))
			KEY_7, KEY_KP_7: press_skill(6+(10 if e.shift_pressed else 0))
			KEY_8, KEY_KP_8: press_skill(7+(10 if e.shift_pressed else 0))
			KEY_9, KEY_KP_9: press_skill(8+(10 if e.shift_pressed else 0))
			KEY_0, KEY_KP_0: press_skill(9+(10 if e.shift_pressed else 0))


const EQUIP_SLOTS = ["Capacete","Colar","Ombreiras","Capa","Peitoral","Munhequeiras","Tabardo","Luvas","Cinto","Calças","Botas","Anel 1","Anel 2","Amuleto 1","Amuleto 2","Arma principal","Arma secundária","Arma à distância"]
const ARMOR_TYPES = ["Placas","Placas","Tecido","Malha","Couro","Tecido","Tecido","Couro"]
const RARITY_NAMES = ["Inferior","Comum","Incomum","Raro","Épico","Lendário","Mítico"]
const RARITY_COLORS = ["999999","ffffff","45db63","459cff","c76bff","ff9b39","ff4545"]
var bag_items: Array = []
var equipped_items: Dictionary = {}
var weapons_sheathed := false
var coins = 0
var bag_page = -1
var bag_search := ""
var bag_sizes = [16,0,0,0,0]
var trade_bag: Control
var active_trade := ""
var discard_dialog: ConfirmationDialog
var loot_source = null
var loot_hold_time := -1.0
var gather_target: Dictionary = {}
var gather_kind := ""
var gather_left := 0.0
var gather_total := 0.0
var interaction_npcs: Array[Dictionary] = []
var quest_markers: Array[Dictionary] = []
var item_window: Control
var character_window:Control
var bag_window:Control
var admin_window:Control
var player_window_layout:Dictionary={}
var bag_status: Label
var item_mode = ""
var inventory_save_path: String = ""

func item_power() -> int:
	var power = 0
	for item in equipped_items.values():
		power += int(item.get("power",0))
	return power

# Pecas de curandeiro aumentam a cura propria.
func healing_bonus() -> float:
	var bonus := 0.0
	for item in equipped_items.values(): bonus += float(item.get("healing",0.0))
	return bonus

const STACK_LIMIT := 20

func bag_slots() -> Array:
	var result: Array = []
	for i in range(bag_items.size()):
		var item: Dictionary = bag_items[i]
		var found := false
		if item.get("kind") in ["consume","material"]:
			for entry in result:
				if entry.item==item and entry.count<STACK_LIMIT:
					entry.count += 1
					found = true
					break
		if not found: result.append({"item":item,"index":i,"count":1})
	return result

func bag_used() -> int:
	return bag_slots().size()

func bag_has_space(item: Dictionary) -> bool:
	var entries := bag_slots()
	if entries.size()<bag_capacity(): return true
	if item.get("kind") in ["consume","material"]:
		for entry in entries:
			if entry.item==item and entry.count<STACK_LIMIT: return true
	return false

func bag_capacity() -> int:
	var total = 0
	for count in bag_sizes: total += count
	return total

func hero_level() -> int:
	return 1+int(xp/100)

# Quanto maior o nivel do heroi e da criatura, melhor o acabamento do item.
# Nas primeiras criaturas do mundo aberto quase tudo e simples.
func loot_rarity(big: bool,level: int,roll: float) -> int:
	if big: return 4
	var epic := clampf((level-10)*0.010,0.0,0.06)
	var rare := epic+clampf((level-3)*0.030,0.0,0.24)
	var uncommon := rare+clampf(0.08+level*0.040,0.12,0.50)
	if roll<epic: return 4
	if roll<rare: return 3
	if roll<uncommon: return 2
	return 0 if level<4 and roll>0.72 else 1

func owned_legendaries() -> Array:
	var ids: Array = []
	for item in bag_items+equipped_items.values():
		if item.has("legendary"): ids.append(item.legendary)
	return ids

func item_loot(big: bool,boss_kind := "",enemy_level := 1) -> Array:
	var drops: Array = []
	var level := maxi(hero_level(),enemy_level)
	var legendary := Legendaries.roll(boss_kind,selected_class,owned_legendaries(),level,randf())
	if not legendary.is_empty(): drops.append(legendary)
	var rarity = loot_rarity(big,level,randf())
	var slot = EQUIP_SLOTS.pick_random()
	var cls = selected_class if randf()<0.7 else randi_range(0,7)
	if slot=="Arma à distância" and cls!=3: slot = "Arma principal"
	var item = {"name":slot+" de "+CLASSES[cls],"kind":"equip","slot":slot,"class":cls,"power":(rarity+1)*2+int(level/4),"rarity":rarity,"price":(rarity+1)*5}
	if slot=="Arma principal": item["weapon_key"] = ItemCatalog.LOOT_WEAPONS[cls].pick_random()
	if slot in ["Arma principal","Luvas","Munhequeiras"]: item["parry"] = float(rarity+1)*0.5
	if slot in ["Arma secundária","Peitoral"] and cls in [0,1]: item["block"] = float(rarity+1)*0.75
	drops.append(ItemCatalog.fresh(item,true))
	for extra in [{"name":"Poção de vida","kind":"consume","power":45,"rarity":1,"price":4},{"name":"Fragmento rúnico","kind":"material","power":0,"rarity":2,"price":6}]:
		drops.append(extra)
	return drops

func item_button(parent: Control,label: String,p: Vector2,extent: Vector2,action: Callable,color="ffffff"):
	var b = Button.new()
	parent.add_child(b)
	b.position = p
	b.size = extent
	b.text = label
	b.add_theme_color_override("font_color",Color(color))
	b.pressed.connect(action)
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state in ["normal","hover","pressed","disabled"]:
		var skin := StyleBoxFlat.new()
		skin.bg_color = Color("263646") if state=="hover" else (Color("17212b") if state=="disabled" else Color("202e3c"))
		skin.border_color = Color("b59b72") if state=="hover" else Color("465362")
		skin.set_border_width_all(1)
		skin.set_corner_radius_all(9)
		b.add_theme_stylebox_override(state,skin)
	return b

# Original leather satchel icon, with a muted outline for unequipped slots.
func make_bag_icon(owned: bool) -> Texture2D:
	var leather := "#ad713d" if owned else "#333b49"
	var flap := "#e5b777" if owned else "#515a65"
	var dark := "#4b2a1c" if owned else "#1e2530"
	var buckle := "#ffe0a0" if owned else "#82909d"
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="36" height="36" viewBox="0 0 36 36"><path d="M12 9V6Q12 2 18 2Q24 2 24 6V9" fill="none" stroke="%s" stroke-width="3"/><path d="M7 10Q7 7 11 7H25Q29 7 29 10L32 29Q32 33 27 33H9Q4 33 4 29Z" fill="%s" stroke="%s" stroke-width="2"/><path d="M8 10H28L27 19Q18 24 9 19Z" fill="%s" stroke="%s" stroke-width="1.5"/><path d="M9 26H27" stroke="%s" stroke-width="1.2" stroke-dasharray="2 2"/><rect x="15" y="17" width="6" height="10" rx="1" fill="%s" stroke="%s" stroke-width="1.4"/><rect x="16.5" y="19" width="3" height="4" fill="%s"/></svg>' % [buckle,leather,dark,flap,dark,dark,buckle,dark,dark]
	var img := Image.new()
	if img.load_svg_from_string(svg) != OK: return null
	return ImageTexture.create_from_image(img)

func load_inventory():
	supply_quest_stage = 0
	city_quest_stage = 0
	city_quest_kills = 0
	inventory_save_path = SaveStore.character_path(nick,RaceDB.order[race],sex,CLASSES[selected_class])
	var cfg := SaveStore.read(inventory_save_path)
	if cfg==null:
		if selected_class==3:
			equipped_items["Arma à distância"]=ItemCatalog.enrich({"name":"Arco de aprendiz","kind":"equip","slot":"Arma à distância","class":3,"power":2,"rarity":1,"price":4,"icon_key":"bow"})
		return
	var stored = cfg.get_value("inventory","items",[])
	if stored is Array:
		for item in stored:
			if item is Dictionary and item.has("name") and item.has("kind"): bag_items.append(ItemCatalog.enrich(item))
	var gear = cfg.get_value("inventory","equipped",{})
	if gear is Dictionary:
		for slot in gear:
			if slot in EQUIP_SLOTS and gear[slot] is Dictionary: equipped_items[slot] = ItemCatalog.enrich(gear[slot])
		if gear.get("Camisa") is Dictionary:
			var old_shirt:Dictionary=ItemCatalog.enrich(gear.Camisa)
			if equipped_items.has("Peitoral"):bag_items.append(old_shirt)
			else:equipped_items["Peitoral"]=old_shirt
	coins = maxi(0,int(cfg.get_value("inventory","coins",0)))
	xp = maxi(0,int(cfg.get_value("progress","xp",0)))
	supply_quest_stage = clampi(int(cfg.get_value("progress","supply_stage",0)),0,2)
	city_quest_stage = clampi(int(cfg.get_value("progress","quest_stage",0)),0,2)
	city_quest_kills = clampi(int(cfg.get_value("progress","quest_kills",0)),0,5)
	var sizes = cfg.get_value("inventory","bags",[])
	if sizes is Array and sizes.size()==5:
		for i in range(1,5): bag_sizes[i] = 12 if int(sizes[i])>0 else 0

func save_inventory():
	if inventory_save_path.is_empty() or menu: return
	var cfg := ConfigFile.new()
	cfg.set_value("inventory","items",bag_items)
	cfg.set_value("inventory","equipped",equipped_items)
	cfg.set_value("inventory","coins",coins)
	cfg.set_value("inventory","bags",bag_sizes)
	cfg.set_value("progress","xp",xp)
	cfg.set_value("progress","quest_stage",city_quest_stage)
	cfg.set_value("progress","supply_stage",supply_quest_stage)
	cfg.set_value("progress","quest_kills",city_quest_kills)
	if SaveStore.write(inventory_save_path,cfg)!=OK: push_warning("Falha ao salvar inventário")

func refresh_bags():
	save_inventory()
	if bag_icon == null: bag_icon = make_bag_icon(true)
	if empty_bag_icon == null: empty_bag_icon = make_bag_icon(false)
	for i in range(bag_buttons.size()):
		var b := bag_buttons[i]
		if not is_instance_valid(b): continue
		b.icon = bag_icon if bag_sizes[i] > 0 else empty_bag_icon
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.add_theme_constant_override("icon_max_width",32)
		b.tooltip_text = ("Mochila principal" if i == 0 else "Bolsa %d" % (i+1)) + (" · %d espaços" % bag_sizes[i] if bag_sizes[i] > 0 else " · Bolsa não equipada")
	if is_instance_valid(bag_status): bag_status.text = "%d/%d   •   %d gold" % [bag_used(),bag_capacity(),coins]

func close_social_menu():
	if is_instance_valid(social_panel):
		social_panel.hide()
		social_panel.queue_free()
	social_panel = null

func toggle_social_menu():
	if is_instance_valid(social_panel):
		close_social_menu()
		return
	close_items()
	release_mouse()
	auto_run = false
	social_panel = box(902,228,343,300)
	var heading := Label.new()
	social_panel.add_child(heading)
	heading.position = Vector2(12,10)
	heading.text = "Danças e ações sociais"
	heading.add_theme_color_override("font_color",Color(GOLD))
	heading.add_theme_font_size_override("font_size",18)
	item_button(social_panel,"×",Vector2(300,7),Vector2(32,28),close_social_menu)
	for i in SOCIAL_ACTIONS.size():
		var action: Array = SOCIAL_ACTIONS[i]
		var b: Button = item_button(social_panel,action[0],Vector2(10+(i%2)*162,45+(i/2)*34),Vector2(157,30),start_social.bind(action[1],action[2]))
		b.add_theme_font_size_override("font_size",13)
		b.disabled = not hero.has_clip(StringName("shared/"+action[1]))
	item_button(social_panel,"Parar ação",Vector2(10,253),Vector2(322,34),func(): stop_social(); close_social_menu())

func start_social(clip: String, repeat: bool):
	close_social_menu()
	if menu or not hero or respawn_time > 0 or not grounded or action_time > 0 or combat_target != null:
		notice.text = "Ações sociais disponíveis fora de combate, no chão."
		return
	auto_run = false
	velocity = Vector3.ZERO
	release_mouse()
	var state := StringName("shared/"+clip)
	hero.play(state,0.24 if hero.female_profile else 0.15)
	if hero.current != state:
		notice.text = "Ação indisponível para este personagem."
		return
	hero.anim.get_animation(hero.anim.current_animation).loop_mode = Animation.LOOP_LINEAR if repeat else Animation.LOOP_NONE
	social_clip = state
	notice.text = "Ação social • mova-se ou pressione Esc para parar."

func stop_social():
	if social_clip == &"": return
	social_clip = &""
	if is_instance_valid(notice) and notice.text.begins_with("Ação social"): notice.text = ""
	if is_instance_valid(hero) and hero.anim and String(hero.current).begins_with("shared/"):
		hero.play(&"Idle",0.15)

func remember_window(mode:String,node:Control):
	if is_instance_valid(node):
		player_window_layout[mode]={"position":node.position,"scale":node.scale,"tab":node.get("selected_tab") if mode=="equip" else 0}
func restore_window(mode:String,node:Control):
	if player_window_layout.has(mode):
		var layout:Dictionary=player_window_layout[mode];node.position=layout.position;node.scale=layout.scale
		if mode=="equip" and int(layout.tab)>0:node.select_tab(int(layout.tab))
	if node.has_method("clamp_window"):node.clamp_window()
func close_player_window(mode:String):
	var node:Control
	match mode:
		"equip":node=character_window;character_window=null
		"bag":
			if is_trade_open():node=trade_bag;trade_bag=null
			else:node=bag_window;bag_window=null
		"admin":node=admin_window;admin_window=null
	if is_instance_valid(node):
		remember_window(mode,node);node.hide();node.queue_free()
func close_items():
	if is_instance_valid(trade_bag):
		remember_window("bag",trade_bag);trade_bag.hide();trade_bag.queue_free()
	trade_bag=null
	active_trade=""
	if loot_source!=null:
		loot_source=null;loot_hold_time=-1;action_time=0.0
		if is_instance_valid(hero):hero.play(&"Idle",0.15,1.0)
	if is_instance_valid(item_window):item_window.hide();item_window.queue_free()
	item_window=null;item_mode=""
	close_player_window("equip");close_player_window("bag");close_player_window("admin")
func player_window(mode:String)->Control:
	match mode:
		"equip":return character_window
		"bag":return trade_bag if is_trade_open() else bag_window
		"admin":return admin_window
	return null
func toggle_items(mode:String):
	if is_instance_valid(player_window(mode)):close_player_window(mode)
	else:show_items(mode)
func show_items(mode:String):
	if mode=="admin" and not admin_allowed():return
	if is_instance_valid(item_window) and not is_trade_open():close_items()
	cancel_gather();_cancel_cast("Magia cancelada");close_social_menu();stop_social();release_mouse();auto_run=false
	if is_instance_valid(player_window(mode)):close_player_window(mode)
	match mode:
		"bag":
			if is_trade_open():open_trade_bag();return
			var backpack:=Backpack.new();ui.add_child(backpack);bag_window=backpack;backpack.setup(self);restore_window(mode,backpack)
		"equip":
			var equipment:=EquipmentPanel.new();ui.add_child(equipment);character_window=equipment;equipment.setup(self);restore_window(mode,equipment)
		"admin":
			var catalog:=AdminCatalog.new();ui.add_child(catalog);admin_window=catalog;catalog.setup(self);restore_window(mode,catalog)
func refresh_player_windows():
	# Preserve the independent windows, position, size and chosen tab.
	if is_instance_valid(character_window):show_items("equip")
	if is_instance_valid(player_window("bag")):show_items("bag")
func open_bag_slot(_index:int):
	bag_page=-1;bag_search="";show_items("bag")
func select_bag(index:int):
	if index>=0 and bag_sizes[index]==0:return
	bag_page=index
	if is_trade_open():open_trade_bag()
	else:show_items("bag")
func character_spells()->Array:
	var result:Array=[]
	for spec in Skills.TABLE[selected_class]:
		result.append({"name":spec[Skills.NAME],"description":"Custo %s • Recarga %.1f s • Alcance %.1f m"%[spec[Skills.MANA],float(spec[Skills.COOLDOWN]),float(spec[Skills.RANGE])]})
	return result
func item_compatible(item:Dictionary)->bool:
	return item.get("kind")!="equip" or (int(item.get("class",-1))==selected_class and str(item.get("slot","")) in EQUIP_SLOTS)
func can_equip_index(index:int,slot:String,expected:Dictionary={})->bool:
	if index<0 or index>=bag_items.size():return false
	var item:Dictionary=bag_items[index]
	return (expected.is_empty() or item==expected) and item.get("kind")=="equip" and item_compatible(item) and item.get("slot","")==slot
func can_unequip(slot:String,expected:Dictionary={})->bool:
	return equipped_items.has(slot) and (expected.is_empty() or equipped_items[slot]==expected) and bag_has_space(equipped_items[slot])
func equip_from_bag(index:int,slot:String,expected:Dictionary={}):
	if not can_equip_index(index,slot,expected):return
	var item:Dictionary=ItemCatalog.enrich(bag_items[index])
	# Arma de duas maos libera a outra mao; a peca retirada volta a bolsa.
	var freed:="Arma secundária" if slot=="Arma principal" and item.get("two_handed",false) else ("Arma principal" if slot=="Arma secundária" and equipped_items.get("Arma principal",{}).get("two_handed",false) else "")
	if freed!="" and equipped_items.has(freed) and equipped_items.has(slot) and not bag_has_space(equipped_items[freed]):
		notice.text="Mochila cheia: a arma de duas mãos precisa das duas mãos livres"
		return
	bag_items.remove_at(index)
	if equipped_items.has(slot):bag_items.append(equipped_items[slot])
	if freed!="" and equipped_items.has(freed):
		bag_items.append(equipped_items[freed]);equipped_items.erase(freed)
	equipped_items[slot]=item
	refresh_equipment_visuals();save_inventory();refresh_player_windows()
func admin_allowed()->bool:
	# This offline prototype has no account roles. The local debug build
	# is the administrator testing environment; release builds cannot grant.
	return OS.is_debug_build()
func admin_items()->Array:
	if not admin_allowed():return []
	return ItemCatalog.test_catalog(EQUIP_SLOTS,CLASSES.size())
func admin_model_available(item:Dictionary)->bool:
	var source:String=item.get("model_source","")
	var slot:String=item.get("slot","")
	var asset:String=item.get("model_asset","")
	if source=="KayKit":return EquipmentVisuals.Stuffin.available("kaykit/"+asset)
	if source=="Stuffin3D":
		if not ItemCatalog.is_weapon(slot) and EquipmentVisuals.Stuffin.source_key(slot,item,GameState.selected_race,ItemCatalog.style(item))!=asset:return false
		return EquipmentVisuals.Stuffin.available(asset)
	if source=="Seahill":
		var key:=EquipmentVisuals.Sea.selection(GameState.selected_race,slot,item,ItemCatalog.style(item))
		return EquipmentVisuals.Sea.available(key)
	return true
func admin_grant(item:Dictionary):
	if not admin_allowed():return
	if not admin_model_available(item):notice.text="Modelo 3D ausente ou incompatível com a raça. Confira o pacote na pasta do projeto.";return
	if item.get("kind")=="bag":
		var index:=bag_sizes.find(0)
		if index>=0:bag_sizes[index]=12
		else:notice.text="Todas as bolsas já estão equipadas";return
	elif item.get("kind")=="material" and item.has("resource_key"):
		var key:String=item.resource_key;mining_materials[key]=int(mining_materials.get(key,0))+1;save_mining()
	else:
		if not bag_has_space(item):notice.text="Mochila cheia";return
		bag_items.append(item.duplicate(true))
	notice.text="Admin: "+str(item.name)+" adicionado"
	refresh_bags()
	show_items("bag")

func refresh_equipment_visuals():
	if is_instance_valid(hero) and not menu:
		EquipmentVisuals.apply(hero,equipped_items,ARMOR_TYPES[selected_class],GameState.selected_race,weapons_sheathed)

func set_weapons_sheathed(value:bool,show_message:bool=true):
	weapons_sheathed=value
	if is_instance_valid(hero):
		EquipmentVisuals.set_weapons_sheathed(hero,value)
	if show_message and is_instance_valid(notice):notice.text="Armas guardadas • Z para sacar" if value else "Armas em mãos • Z para guardar"

func unequip_item(slot:String):
	if not can_unequip(slot):
		if is_instance_valid(notice):notice.text="Mochila cheia"
		return
	bag_items.append(equipped_items[slot]);equipped_items.erase(slot)
	refresh_equipment_visuals();save_inventory();refresh_player_windows()
func use_item(index:int):
	if index<0 or index>=bag_items.size():return
	var item:Dictionary=ItemCatalog.enrich(bag_items[index])
	if item.kind=="consume":
		hp=minf(max_health(),hp+item.power);bag_items.remove_at(index);save_inventory();refresh_player_windows()
	elif item.kind=="equip":
		if not item_compatible(item):notice.text="Equipamento incompatível com sua classe";return
		equip_from_bag(index,item.slot)
func pulse(pos,c,r):
	var n = MeshInstance3D.new()
	var t = TorusMesh.new()
	t.inner_radius = 0.88
	t.outer_radius = 1
	n.mesh = t
	if not mats.has(c): mats[c] = _energy_material(Color(c))
	n.material_override = mats[c]
	add_child(n)
	n.position = pos+Vector3.UP*0.24
	n.scale = Vector3.ONE*0.1
	var tween = create_tween()
	tween.tween_property(n,"scale",Vector3(r,1,r),0.32)
	tween.tween_callback(n.queue_free)


func animate_action(clip: StringName,duration: float,speed=1.0,blend:=0.09,from := -1.0):
	var start: float = float(Timing.START.get(clip,0.0)) if from<0.0 else from
	if is_instance_valid(cast_effort) and casting_slot<0: cast_effort.stop()
	stop_social()
	close_social_menu()
	action_time = duration
	if hero.current == clip: hero.anim.seek(start)
	hero.play(clip,blend,speed,start)

## Distancia ate a borda do corpo: um colosso ocupa bem mais chao.
func distance_to_enemy(m) -> float: return maxf(0.0,hero.position.distance_to(m.node.position)-float(m.get("girth",0.0)))

func enemies_in_range(radius,area=false):
	var victims = []
	var closest = INF
	for m in mobs:
		if m.hp<=0: continue
		var d = distance_to_enemy(m)
		if d>radius: continue
		if area:
			victims.append(m)
		elif d<closest:
			victims = [m]
			closest = d
	return victims

func damage(m,amount,visual := true):
	if m.hp<=0: return
	if m.get("fear",0.0)>0: m.fear=0.0
	var dmg = amount + item_power() + int(xp/100)*4
	if fury_time>0 or spirit_time>0: dmg = int(dmg*1.35)
	if skill_state.buff("might"): dmg = int(dmg*1.25)
	stealth_time = 0.0
	m.hp -= dmg
	if is_instance_valid(m.get("visual")):
		CombatFX.flash(m.visual.find_children("*","MeshInstance3D",true,false),Color("ffe2b0"),0.75,0.22)
		CombatFX.shards(self,m.node.global_position+Vector3.UP*(1.7 if m.big else 1.05),m.node.global_position-hero.global_position,Color("ffbe7a"),12)
	m["aggro"]=true
	m["returning"]=false
	if visual: ClassVFX.impact(self,m.node.global_position+Vector3.UP*0.9,Color("e9c1a0"),"physical")
	notice.text = "Impacto    ·    %d de dano"%dmg
	if m.hp<=0:
		if combat_target==m: combat_target=null
		if selected_target==m: clear_selection()
		m["respawn_at"] = clock + (180.0 if m.big else 75.0)
		m["loot"] = item_loot(m.big,str(m.get("kind","")),int(m.get("level",1)))
		m["loot_gold"] = 35 if m.big else randi_range(4,12)
		if m.get("visual") is BossModel: BossMoves.fall(self,m)
		if is_instance_valid(m.get("visual")):
			m.visual.animation_player.active = true
			m.visual.play_clip("Death",0.08,true)
		else: m.node.rotation.x = -PI/2
		m.label.hide()
		var marker := Sprite3D.new()
		m.node.add_child(marker)
		marker.position = Vector3(0,0.6,0) if is_instance_valid(m.get("visual")) else Vector3(0,0,0.8)
		marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		marker.texture=WorldIcons.icon("pouch")
		marker.pixel_size=0.012
		m["loot_marker"] = marker
		xp += 100 if m.big else 50
		gear += 1
		if m.get("main_boss",false): boss = true
		elif not m.big: kills += 1
		notice.text = "Criatura derrotada · clique direito para recolher"
		if city_quest_stage == 1 and not m.big:
			city_quest_kills = mini(5,city_quest_kills+1)
			notice.text += " | Patrulha %d/5"%city_quest_kills
		save_inventory()
	elif is_instance_valid(m.get("visual")):
		if m.visual is BossModel: return # chefe nao perde o golpe por levar dano
		m.visual.play_clip("Hit_React",0.05,true)
		m.action_wait=minf(0.5,m.visual.animation_player.current_animation_length)

func face_enemy(m):
	var delta = m.node.position-hero.position
	if delta.length_squared() > 0.01:
		face = atan2(-delta.x,-delta.z)

func resource_name() -> String:
	return "Raiva" if selected_class==0 else ("Foco" if selected_class==3 else ("Energia" if selected_class==4 else "Mana"))

func resource_color() -> Color:
	return Color("d94e49") if selected_class==0 else (Color("d3b25d") if selected_class==3 else (Color("f2ce5c") if selected_class==4 else Color("649fe7")))

func has_bow() -> bool:
	if selected_class!=3: return false
	var item: Dictionary=equipped_items.get("Arma à distância",{})
	return not item.is_empty() and ItemIcons.key_for(item)=="bow"

func attack_range() -> float:
	return 18.0 if has_bow() else 3.35

func combat_stance() -> StringName:
	return &"RangedIdle" if has_bow() else &"CombatIdle"

func basic_attack():
	if loot_source!=null or gather_left>0: return
	if menu or melee_cd>0 or respawn_time>0 or casting_slot >= 0 or not grounded: return
	var radius := attack_range()
	var victims = enemies_in_range(radius)
	if combat_target != null:
		victims = [combat_target] if combat_target.hp > 0 and distance_to_enemy(combat_target) <= radius else []
	if victims.is_empty():
		# Sem inimigo por perto, da para golpear a agua ao alcance da arma.
		if combat_target==null and not has_bow() and _reachable_water().is_finite():
			if weapons_sheathed:set_weapons_sheathed(false,false)
			melee_cd = 0.72
			_strike(&"shared/Sword slash" if equipped_items.has("Arma principal") else ATTACKS[combo],0.70)
			return
		notice.text = "Aproxime-se para atacar."
		return
	var victim=victims[0]
	if weapons_sheathed:set_weapons_sheathed(false,false)
	face_enemy(victim)
	var ranged:=has_bow()
	melee_cd = 1.05 if ranged else 0.72
	var contact := Timing.STRIKE
	if ranged: contact = _draw_and_release(0.75)
	else:
		var blade: StringName = Gestures.SWORD_CHAIN[sword_step%Gestures.SWORD_CHAIN.size()]
		if equipped_items.has("Arma principal"): sword_step += 1
		_strike(blade if equipped_items.has("Arma principal") else ATTACKS[combo],0.70)
		combo=(combo+1)%ATTACKS.size()
	var epoch:=combat_epoch
	get_tree().create_timer(contact).timeout.connect(func():
		if menu or epoch!=combat_epoch or victim.hp<=0 or hp<=0 or distance_to_enemy(victim)>radius: return
		if ranged:
			if not has_bow(): return
			launch_physical(victim,"arrow",19)
		else:
			ClassVFX.impact(self,victim.node.global_position+Vector3.UP*0.95,Color("efd2a4"),"physical")
			hit_stop(victim,0.055)
			damage(victim,19,false)
			if selected_class==0: mp=minf(100,mp+12)
	)

# Rajada na capa vestida, em m/s. Sem capa, nao faz nada.
func _cape_gust(direction: Vector3,strength: float) -> void:
	if not is_instance_valid(hero) or not is_instance_valid(hero.model_mesh): return
	var cape := hero.model_mesh.get_node_or_null("EquippedArmor/Cape")
	if cape and direction.length_squared()>0.0001: cape.gust(direction.normalized()*strength)

# Golpe corpo a corpo: o clip corre na velocidade que leva a arma (ou o pe)
# ao alvo exatamente quando o dano e aplicado.
func _strike(clip: StringName,duration: float,contact := Timing.STRIKE) -> void:
	animate_action(clip,duration,Timing.speed_for(clip,contact))
	_swing_fx(clip,contact)

func main_weapon() -> Node3D:
	if not is_instance_valid(hero) or not is_instance_valid(hero.skeleton): return null
	var group: Node = hero.skeleton.get_node_or_null("EquippedAttachments")
	if not group: return null
	for part in group.get_children():
		if part.get_meta("slot","")=="Arma principal" and not part.get_meta("sheathed",false) and part.get_child_count()>0:
			return part.get_child(0) as Node3D
	return null

# Rastro da arma e contato com a agua, nos tempos reais do golpe.
func _swing_fx(clip: StringName,contact: float) -> void:
	var epoch := combat_epoch
	var actor = hero
	if not weapons_sheathed or clip!=&"Attack_Kick":
		var tone := Color("dfeaff")
		if equipped_items.has("Arma principal") and int(equipped_items["Arma principal"].get("rarity",1))>=4: tone = CombatFX.glow_color(equipped_items["Arma principal"])
		get_tree().create_timer(maxf(0.0,contact-0.06)).timeout.connect(func():
			if menu or hero!=actor or epoch!=combat_epoch: return
			Art.slash(self,hero,clip,tone))
	if clip!=&"Attack_Kick" and equipped_items.has("Arma principal"):
		var item: Dictionary = equipped_items["Arma principal"]
		get_tree().create_timer(maxf(0.0,contact-0.15)).timeout.connect(func():
			if menu or hero!=actor or epoch!=combat_epoch: return
			var arm := main_weapon()
			if not arm: return
			if not is_instance_valid(weapon_trail):
				weapon_trail = WeaponTrail.new()
				add_child(weapon_trail)
			var rich := int(item.get("rarity",1))>=4
			weapon_trail.swing(arm,CombatFX.glow_color(item) if rich else Color(0.62,0.68,0.76),0.30)
			if rich: CombatFX.surge(arm))
	get_tree().create_timer(contact).timeout.connect(func():
		if menu or hero!=actor or epoch!=combat_epoch: return
		_strike_water())

# Superficie da agua neste ponto, ou NAN em terra seca.
func water_at(p: Vector3) -> float:
	if forest: return forest.river.surface_at(p) if forest.river else NAN
	return -0.36 if absf(p.x-35.0-7.0*sin(p.z*0.045))<3.7 else NAN

# Lugar a frente do heroi em que a arma alcanca a agua, ou INF.
func _reachable_water() -> Vector3:
	var ahead := Vector3(0,0,-1).rotated(Vector3.UP,hero.rotation.y)
	for distance in [1.25,0.85,1.7]:
		var q: Vector3 = hero.global_position+ahead*distance
		var surface := water_at(q)
		if is_finite(surface) and absf(surface-hero.global_position.y)<1.35: return Vector3(q.x,surface,q.z)
	return Vector3.INF

func _strike_water() -> bool:
	var spot := _reachable_water()
	if not spot.is_finite(): return false
	var ahead := Vector3(0,0,-1).rotated(Vector3.UP,hero.rotation.y)
	CombatFX.splash(self,spot,1.0 if equipped_items.has("Arma principal") else 0.7,ahead*0.55)
	return true

# Corpo atingido: contorno vermelho, estilhacos, borda da tela e tranco leve.
func _hurt_fx(amount: int) -> void:
	if not is_instance_valid(hero) or not is_instance_valid(hero.model_mesh): return
	var weight := clampf(amount/30.0,0.25,1.0)
	var meshes: Array = [hero.model_mesh]
	var armor: Node = hero.model_mesh.get_node_or_null("EquippedArmor")
	if armor: meshes.append_array(armor.find_children("*","MeshInstance3D",true,false))
	CombatFX.flash(meshes,Color("ff3a22"),0.55+weight*0.5)
	CombatFX.shards(self,hero.global_position+Vector3.UP*hero.model_height*0.62,hero.global_basis.z,Color("ff6a3c"),10+int(weight*10))
	camera_shake = maxf(camera_shake,weight)
	if not is_instance_valid(ui): return
	if not is_instance_valid(hurt_veil):
		hurt_veil = ColorRect.new()
		hurt_veil.name = "HurtVeil"
		hurt_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
		hurt_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://scripts/effects/hurt_vignette.gdshader")
		hurt_veil.material = mat
		ui.add_child(hurt_veil)
		ui.move_child(hurt_veil,0)
	if hurt_tween and hurt_tween.is_valid(): hurt_tween.kill()
	hurt_tween = create_tween()
	hurt_tween.tween_method(func(value: float): if is_instance_valid(hurt_veil): hurt_veil.material.set_shader_parameter("strength",value),0.35+weight*0.45,0.0,0.55)

# Mostra a corda puxada e so entao solta. Retorna quando a flecha deve sair.
func _draw_and_release(duration: float) -> float:
	animate_action(&"RangedIdle",duration,1.0)
	var epoch:=combat_epoch
	var actor=hero
	get_tree().create_timer(Timing.DRAW).timeout.connect(func():
		if menu or hero!=actor or epoch!=combat_epoch or hp<=0 or hero.current!=&"RangedIdle": return
		animate_action(&"RangedAttack",duration-Timing.DRAW,1.0,0.03))
	return Timing.DRAW+Timing.delay(&"RangedAttack")

# Investida: percorre o caminho em vez de teleportar. Para diante de paredes
# e desniveis sem apoio; o golpe confere o alcance de novo ao chegar.
func _dash_to(victim,seconds: float) -> void:
	var actor=hero
	var epoch:=combat_epoch
	var start: Vector3=hero.position
	velocity=Vector3.ZERO
	var state:={"blocked":false}
	var advance:=func(t: float):
		if state.blocked or menu or hero!=actor or epoch!=combat_epoch or hp<=0: return
		var goal: Vector3=victim.node.position
		var away:=(start-goal)*Vector3(1,0,1)
		if away.length()<=Timing.DASH_GAP: return
		var next: Vector3=start.lerp(goal+away.normalized()*Timing.DASH_GAP,t)
		var step:=(next-hero.position)*Vector3(1,0,1)
		if step.length()<0.001: return
		if hero.is_inside_tree():
			var from: Vector3=hero.position+Vector3.UP*0.65
			var hit:=get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from,from+step+step.normalized()*0.3,2))
			if not hit.is_empty() and absf(hit.normal.y)<0.6:
				state.blocked=true
				return
		var place: Vector3=hero.position+step
		if forest: place=forest.clamp_position(place)
		var floor_y:=support_height(place,hero.position.y)
		if not is_finite(floor_y):
			state.blocked=true
			return
		hero.position=Vector3(place.x,floor_y,place.z)
	var tw:=create_tween()
	tw.tween_method(advance,0.0,1.0,seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func launch_physical(victim,key: String,amount: int,variant := "",spec: Array = []):
	var origin:=_hand_world(true)
	var dest: Vector3=victim.node.global_position+Vector3.UP*0.9
	var travel:=ClassVFX.flight_time(origin,dest)
	ClassVFX.physical_projectile(self,key,origin,dest,travel)
	if variant=="volley":
		for i in [-1,1]:
			ClassVFX.physical_projectile(self,key,origin+Vector3.RIGHT*float(i)*0.22,dest+Vector3.RIGHT*float(i)*0.16,travel)
	var epoch:=combat_epoch
	get_tree().create_timer(travel).timeout.connect(func():
		if menu or epoch!=combat_epoch or victim.hp<=0 or victim.node.global_position.distance_to(dest-Vector3.UP*0.9)>3.0: return
		ClassVFX.impact(self,victim.node.global_position+Vector3.UP*0.9,Color("ffae62") if variant=="explosive" else Color("efd2a4"),"fire" if variant=="explosive" else "physical")
		if variant=="explosive":
			ClassVFX.place(self,"shock",victim.node.global_position,0.24,0.75)
		if spec.is_empty(): damage(victim,amount,false)
		else: apply_skill_result(spec,victim))


var fury_time = 0.0
var ward_time = 0.0
var stealth_time = 0.0
var regen_time = 0.0
const Gestures := preload("res://scripts/combat/skill_gestures.gd")
const Art := preload("res://scripts/effects/spell_art.gd")
const CastEffort := preload("res://scripts/characters/cast_effort.gd")
var cast_effort: CastEffort
var cast_point := Vector3.INF
var aim_slot := -1
var aim_ring: Node3D
var last_attacker = null
var sword_step := 0
const SkillState := preload("res://scripts/combat/skill_state.gd")
var skill_state := SkillState.new(self)
const LevelUp := preload("res://scripts/effects/level_up.gd")
var shown_level := 0

## Dispara a transformacao quando a experiencia cruza um nivel.
func _watch_level() -> void:
	var level := 1+int(xp/100)
	if shown_level>0 and level>shown_level and hp>0 and respawn_time<=0:
		hp = max_health()
		if selected_class!=0: mp = 100
		LevelUp.play(self,hero,level,ui)
		notice.text = "Nível %d alcançado · vida restaurada"%level
		if grounded and not swimming and casting_slot<0 and velocity.length()<0.5: animate_action(&"Cast_Spell",1.3,0.55)
	shown_level = level

func max_health() -> float: return (120.0+int(xp/100)*20)*(1.25 if skill_state.buff("vigor") else 1.0)

## Toda cura passa aqui: cresce com a vida maxima e com itens de curandeiro.
func heal_self(amount: float,color := Color("8fe6a0"),pulse_only := false) -> float:
	if hp<=0: return 0.0
	var before: float = hp
	hp = minf(max_health(),hp+amount*max_health()/120.0*(1.0+healing_bonus()+(0.35 if skill_state.buff("grace") else 0.0)))
	var gained: float = hp-before
	if gained>=1.0 and hero:
		_float_text(hero.global_position+Vector3.UP*(hero.model_height+0.15),"+%d"%roundi(gained),color.lerp(Color.WHITE,0.25),30 if pulse_only else 44)
		if pulse_only: MagicFX.burst(self,hero.global_position,color,0.9,"nature")
	return gained

func _float_text(pos: Vector3,text: String,color: Color,size: int) -> void:
	var label := Label3D.new()
	label.name = "FloatText"
	label.text = text
	label.font_size = size
	label.pixel_size = 0.0075
	label.outline_size = 9
	label.modulate = color
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	add_child(label)
	label.global_position = pos+Vector3(randf_range(-0.18,0.18),0,0)
	var tw := label.create_tween().set_parallel(true)
	tw.tween_property(label,"position:y",label.position.y+0.75,1.0).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(label,"modulate:a",0.0,0.45).set_delay(0.55)
	tw.tween_property(label,"outline_modulate:a",0.0,0.45).set_delay(0.55)
	tw.chain().tween_callback(label.queue_free)
var spirit_time = 0.0

func magic_kind(color: String) -> String:
	var c := Color(color)
	if selected_class==6: return "shadow"
	if selected_class==7: return "nature"
	if selected_class in [1,5]: return "holy"
	if c.b>c.r*1.12: return "frost" if c.g>c.r else "arcane"
	return "fire" if c.r>c.b*1.5 else "arcane"

func skill_visual(pos: Vector3,color: String,radius: float):
	MagicFX.burst(self,pos,Color(color),radius,magic_kind(color))

func _cast_moving() -> bool:
	if auto_run or (hold_left and hold_right): return true
	for k in [KEY_W,KEY_A,KEY_S,KEY_D,KEY_Q,KEY_E]:
		if Input.is_key_pressed(k): return true
	return false

func _energy_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 1.8
	return material

func _energy_mesh(parent: Node3D, mesh: Mesh, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node

func _hand_world(left: bool) -> Vector3:
	var sk: Skeleton3D = hero.skeleton
	for bone_name in (["LeftHand","Hand.L"] if left else ["RightHand","Hand.R"]):
		var b := sk.find_bone(bone_name)
		if b >= 0: return sk.to_global(sk.get_bone_global_pose(b).origin)
	return hero.to_global(Vector3(0.22 if left else -0.22,hero.model_height*0.62,-0.28))

func _ready_effort() -> void:
	if is_instance_valid(cast_effort) and cast_effort.get_parent()==hero.skeleton: return
	cast_effort = null
	if not is_instance_valid(hero.skeleton): return
	var extra := CastEffort.new()
	extra.name = "CastEffort"
	hero.skeleton.add_child(extra)
	hero.skeleton.move_child(extra,0)
	if extra.install(hero,hero.skeleton): cast_effort = extra
	else: extra.queue_free()

func _start_cast(i: int, target):
	casting_slot = i
	cast_duration = Skills.TABLE[selected_class][i][Skills.CAST]
	cast_remaining = cast_duration
	cast_target = target
	if target != null: face_enemy(target)
	velocity = Vector3.ZERO
	var aiming: bool = Skills.TABLE[selected_class][i][Skills.DELIVERY]=="ranged"
	if cast_point.is_finite(): _face_point(cast_point)
	var manner := Gestures.charge(Skills.TABLE[selected_class][i][Skills.ICON])
	if aiming: animate_action(&"RangedIdle",cast_duration+0.08,1.0)
	else:
		# O corpo se move o tempo todo enquanto junta a energia.
		var hold: Array = Gestures.HOLD.get(manner,Gestures.HOLD.orbe)
		var clip := StringName("shared/"+hold[0])
		if hero.has_clip(clip): animate_action(clip,cast_duration+0.08,(hold[2]-hold[1])/cast_duration,0.16,hold[1])
		else: animate_action(&"MagicIdle",cast_duration+0.08,1.0)
	_ready_effort()
	if is_instance_valid(cast_effort): cast_effort.begin("mira" if aiming else manner)
	cast_fx = Node3D.new()
	add_child(cast_fx)
	var color := Color(Skills.TABLE[selected_class][i][Skills.COLOR])
	cast_orbs.clear()
	cast_sparks.clear()
	cast_halos.clear()
	for hand in 2:
		cast_orbs.append(MagicFX.flame(cast_fx,color,0.27))
	cast_fx.global_position = hero.global_position
	cast_ring = Art.Sigil.lay(self,cast_fx,hero.model_height*0.85,color,Art.style_of(self,Skills.TABLE[selected_class][i][Skills.COLOR]))
	cast_ring.material_override.set_shader_parameter("spin",0.8)
	var pull := CPUParticles3D.new()
	pull.name = "Energia"
	pull.amount = 42
	pull.lifetime = 0.75
	pull.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE_SURFACE
	pull.emission_sphere_radius = hero.model_height*0.95
	pull.gravity = Vector3.ZERO
	pull.radial_accel_min = -9.0
	pull.radial_accel_max = -6.0
	pull.orbit_velocity_min = 0.25
	pull.orbit_velocity_max = 0.45
	pull.scale_amount_min = 0.4
	pull.scale_amount_max = 1.1
	var fade := Gradient.new()
	fade.set_color(0,Color(color,0.0))
	fade.set_color(1,color.lerp(Color.WHITE,0.5))
	pull.color_ramp = fade
	var mote := QuadMesh.new()
	mote.size = Vector2(0.05,0.12)
	mote.material = CombatFX._soft(true)
	pull.mesh = mote
	cast_fx.add_child(pull)
	pull.global_position = hero.global_position+Vector3.UP*hero.model_height*0.7
	var fill := cast_progress.get_theme_stylebox("fill") as StyleBoxFlat
	fill.bg_color = color.lerp(Color.WHITE,0.25)
	cast_progress.max_value = cast_duration
	cast_progress.value = 0
	cast_panel.show()
	notice.text = ""
	_update_cast_fx()

func _update_cast_fx():
	var progress := clampf(1.0-cast_remaining/cast_duration,0,1)
	cast_progress.value = cast_duration-cast_remaining
	cast_label.text = "%s   •   %.1f s" % [Skills.TABLE[selected_class][casting_slot][Skills.NAME],cast_remaining]
	for h in 2:
		var hand := _hand_world(h==0)
		cast_orbs[h].global_position = hand+Vector3.UP*0.025
		cast_orbs[h].scale=Vector3.ONE*(0.78+progress*0.44)
	cast_ring.material_override.set_shader_parameter("reveal",clampf(progress*1.7,0.0,1.0))
	cast_ring.material_override.set_shader_parameter("strength",0.7+progress*0.45)
	if is_instance_valid(cast_effort): cast_effort.progress = progress
	# No fim da carga o chao responde.
	if cast_duration>=1.5 and progress>0.55: camera_shake = maxf(camera_shake,0.34*(progress-0.55)/0.45)

func _cancel_cast(reason := ""):
	if casting_slot < 0: return
	casting_slot = -1
	cast_point = Vector3.INF
	if is_instance_valid(cast_effort): cast_effort.stop()
	cast_target = null
	cast_remaining = 0.0
	action_time = 0.0
	if is_instance_valid(cast_panel): cast_panel.hide()
	if is_instance_valid(cast_fx): cast_fx.queue_free()
	cast_fx = null
	cast_orbs.clear()
	cast_sparks.clear()
	cast_halos.clear()
	if not reason.is_empty() and is_instance_valid(notice): notice.text = reason

func _tick_cast(dt: float):
	if casting_slot < 0: return
	if _cast_moving() or not grounded:
		_cancel_cast("Magia interrompida pelo movimento")
		return
	var spec = Skills.TABLE[selected_class][casting_slot]
	if cast_target != null and (cast_target.hp <= 0 or distance_to_enemy(cast_target)>spec[Skills.RANGE]):
		_cancel_cast("Alvo fora de alcance")
		return
	cast_remaining = maxf(0.0,cast_remaining-dt)
	if cast_remaining <= 0:
		var slot := casting_slot
		var target = cast_target
		var point := cast_point
		_cancel_cast()
		cast_point = point
		cast(slot,true,target)
		cast_point = Vector3.INF
	else:
		action_time = cast_remaining+0.08
		_update_cast_fx()

func _skill_targets(spec: Array,target = null) -> Array:
	var delivery: String = spec[Skills.DELIVERY]
	if delivery=="self": return []
	var radius: float = spec[Skills.RANGE]
	if delivery in ["area","melee_area","ranged_area"]: return enemies_in_range(radius,true)
	if not selected_npc.is_empty() and target==null: return []
	var chosen = target if target!=null else (selected_target if selected_target!=null and selected_target.hp>0 else combat_target)
	if chosen!=null and chosen.hp>0:
		return [chosen] if distance_to_enemy(chosen)<=radius else []
	return enemies_in_range(radius)

func cast(i, charged := false, target = null):
	if gather_left>0 or loot_source!=null: return
	while cd.size()<Skills.TABLE[selected_class].size(): cd.append(0.0)
	if menu or swimming or i<0 or i>=Skills.TABLE[selected_class].size() or cd[i]>0 or respawn_time>0 or casting_slot>=0: return
	var spec: Array = Skills.TABLE[selected_class][i]
	var cost: int = spec[Skills.MANA]
	if mp<cost:
		notice.text = resource_name()+" insuficiente"
		return
	var mode: String = spec[Skills.DELIVERY]
	if selected_class==3 and mode in ["ranged","ranged_area"] and not has_bow():
		notice.text="Equipe um arco primeiro"
		return
	var placed := mode in PLACED and cast_point.is_finite()
	var victims := [] if placed else _skill_targets(spec,target)
	if not mode in ["self","area"] and victims.is_empty() and not placed:
		notice.text = "Aproxime-se do alvo" if mode in ["melee","melee_area"] else "Nenhum inimigo ao alcance"
		return
	if not grounded:
		notice.text = "Apoie os pés no chão"
		return
	if spec[Skills.CAST]>0 and not charged:
		if _cast_moving():
			notice.text = "Pare para preparar esta magia"
			return
		_start_cast(i,victims[0] if not victims.is_empty() and mode not in ["area","melee_area","ranged_area"] else null)
		return
	if weapons_sheathed and mode in ["melee","melee_area","dash","ranged","ranged_area"]:set_weapons_sheathed(false,false)
	cd[i] = float(spec[Skills.COOLDOWN])
	mp -= cost
	var melee := mode in ["melee","melee_area","dash"]
	if not victims.is_empty():
		face_enemy(victims[0])
		combat_target = victims[0]
		selected_npc={}
		selected_target=victims[0]
		combat_time = 12.0
	if melee:
		var clip: StringName = &"Attack_Punch" if spec[Skills.VFX] in ["hammer","bash"] else (&"Attack_Kick" if mode=="dash" else &"Attack_Slap")
		# Com a arma na mao, o golpe e da arma; a adaga do ladino segue curta.
		if equipped_items.has("Arma principal") and selected_class!=4 and mode!="dash": clip=&"shared/Sword slash"
		clip = Gestures.release(spec[Skills.ICON],clip)
		var contact := Timing.STRIKE
		if mode=="dash":
			var travel := maxf(0.0,distance_to_enemy(victims[0])-Timing.DASH_GAP)/Timing.DASH_SPEED
			contact = maxf(contact,travel+0.04)
			_dash_to(victims[0],maxf(0.12,contact-0.04))
		_strike(clip,contact+0.40,contact)
		melee_cd=maxf(melee_cd,0.70)
		# Hit on contact, not on button press. Recheck range at impact.
		var actor = hero
		var epoch := combat_epoch
		var picked := victims.duplicate()
		get_tree().create_timer(contact).timeout.connect(func():
			if menu or hero!=actor or combat_epoch!=epoch or hp<=0: return
			for m in picked:
				if m.hp>0 and distance_to_enemy(m)<=float(3.5 if mode=="dash" else spec[Skills.RANGE])+0.15:
					hit_stop(m,0.09)
					_apply_skill_hit(spec,m)
		)
	elif mode in ["ranged","ranged_area","throw"]:
		var contact := Timing.STRIKE
		if mode=="throw": _strike(Gestures.release(spec[Skills.ICON],&"Attack_Slap"),0.7)
		else: contact = _draw_and_release(0.7)
		var epoch:=combat_epoch
		get_tree().create_timer(contact).timeout.connect(func():
			if menu or epoch!=combat_epoch or hp<=0: return
			for m in victims:
				if m.hp>0 and distance_to_enemy(m)<=float(spec[Skills.RANGE]):
					launch_physical(m,("knife" if selected_class==4 else "axe") if mode=="throw" else "arrow",int(spec[Skills.DAMAGE]),str(spec[Skills.VFX]),spec))

	else:
		var clip := Gestures.release(spec[Skills.ICON],&"MagicAttack" if charged or mode=="projectile" else &"Cast_Spell")
		animate_action(clip,0.78,Timing.MAGIC_SPEED)
		if mode in PLACED:
			var spot := cast_point if placed else victims[0].node.global_position as Vector3
			_face_point(spot)
			var who = hero
			var moment := combat_epoch
			get_tree().create_timer(Timing.delay(clip,Timing.MAGIC_SPEED)).timeout.connect(func():
				if menu or hero!=who or moment!=combat_epoch or hp<=0: return
				_cape_gust(hero.global_basis.z+Vector3.UP*0.6,3.2)
				_release_placed(spec,spot))
		elif not victims.is_empty() or mode=="area":
			# A energia sai com o braco estendido, da posicao real das maos.
			var actor = hero
			var epoch := combat_epoch
			var picked := victims.duplicate()
			get_tree().create_timer(Timing.delay(clip,Timing.MAGIC_SPEED)).timeout.connect(func():
				if menu or hero!=actor or epoch!=combat_epoch or hp<=0: return
				# Magias mais longas deslocam mais ar no instante da soltura.
				_cape_gust(hero.global_basis.z+Vector3.UP*0.25,1.6+float(spec[Skills.CAST])*0.9)
				if mode=="area": _area_burst(spec)
				for m in picked: _apply_skill_hit(spec,m))
	if mode=="self":
		_apply_self_skill(spec)
		_cape_gust(Vector3.UP+hero.global_basis.z,2.0)
		_self_art(spec)
	notice.text = spec[Skills.NAME]
	update_hud()

func _apply_skill_hit(spec: Array,m) -> void:
	if m.hp<=0: return
	var origin := (_hand_world(true)+_hand_world(false))*0.5
	if spec[Skills.DELIVERY] in ["melee","melee_area","dash"]: origin = hero.global_position
	var dest: Vector3 = m.node.global_position+Vector3.UP*0.8
	if spec[Skills.DELIVERY]=="projectile":
		var key: String=spec[Skills.VFX]
		var color:=Color(spec[Skills.COLOR])
		var travel:=ClassVFX.flight_time(origin,dest)
		ClassVFX.impact(self,origin,color,"magic")
		ClassVFX.projectile(self,"gold_bolt" if key=="holy_bolt" else "dark_bolt" if key=="drain" else key,origin,dest,color)
		var epoch:=combat_epoch
		get_tree().create_timer(travel).timeout.connect(func():
			if menu or epoch!=combat_epoch or m.hp<=0 or m.node.global_position.distance_to(dest-Vector3.UP*0.8)>3.0: return
			ClassVFX.impact(self,m.node.global_position+Vector3.UP*0.8,color,key)
			Art.blast(self,dest,color,Art.style_of(self,spec[Skills.COLOR]),1.35 if spec[Skills.CAST]>=1.5 else 0.85)
			apply_skill_result(spec,m))
		return
	if spec[Skills.DELIVERY]=="area":
		ClassVFX.impact(self,dest,Color(spec[Skills.COLOR]),"magic")
		if spec[Skills.VFX]=="lightning": ClassVFX.place(self,"lightning",dest-Vector3.UP*0.8,0.9,1.8)
		apply_skill_result(spec,m)
		return
	if spec[Skills.DELIVERY]=="control":
		var ground: Vector3 = m.node.global_position
		var kind := Art.style_of(self,spec[Skills.COLOR])
		Art.Sigil.flash(self,ground,1.7,Color(spec[Skills.COLOR]),kind,1.4)
		if spec[Skills.ICON] in ["roots","frozen","oak","void"]: Art.spikes(self,ground,1.25,Color(spec[Skills.COLOR]),kind,13,1.25,1.6,0.25,0.45)
	ClassVFX.release(self,spec[Skills.VFX],origin,dest,Color(spec[Skills.COLOR]),1.6,hero.rotation.y)
	apply_skill_result(spec,m)

const PLACED := ["zone","meteor"]

## Tecla ou clique na barra. Magia de lugar abre a mira; o segundo toque larga
## no alvo atual. As demais saem na hora.
func press_skill(i: int) -> void:
	if menu or i<0 or i>=Skills.TABLE[selected_class].size(): return
	var spec: Array = Skills.TABLE[selected_class][i]
	if aim_slot==i:
		stop_aim()
		cast(i)
		return
	stop_aim()
	if not spec[Skills.DELIVERY] in PLACED or not is_inside_tree():
		cast(i)
		return
	while cd.size()<Skills.TABLE[selected_class].size(): cd.append(0.0)
	if swimming or cd[i]>0 or respawn_time>0 or casting_slot>=0 or gather_left>0 or loot_source!=null: return
	if mp<spec[Skills.MANA]:
		notice.text = resource_name()+" insuficiente"
		return
	aim_slot = i
	aim_ring = Node3D.new()
	add_child(aim_ring)
	aim_ring.global_position = hero.global_position
	notice.text = "Escolha o lugar e clique · direito cancela"
	_move_aim()

func zone_radius(spec: Array) -> float: return 3.6 if spec[Skills.DELIVERY]=="meteor" else 4.5

func stop_aim() -> void:
	aim_slot = -1
	if is_instance_valid(aim_ring): aim_ring.queue_free()
	aim_ring = null

## Ponto do terreno (ou da agua) debaixo do cursor, dentro do alcance.
func ground_under(pointer: Vector2,reach: float) -> Vector3:
	var from := cam.project_ray_origin(pointer)
	var ray := cam.project_ray_normal(pointer)
	var p := from
	for i in 160:
		p += ray*0.4
		var h := land_height(p.x,p.z)
		var wet := water_at(p)
		if is_finite(wet): h = maxf(h,wet)
		if p.y<=h: break
	var away := (p-hero.global_position)*Vector3(1,0,1)
	p = hero.global_position+away.limit_length(reach)
	p.y = land_height(p.x,p.z)
	var level := water_at(p)
	if is_finite(level): p.y = maxf(p.y,level)
	return p

func _move_aim() -> void:
	if aim_slot<0: return
	if menu or swimming or respawn_time>0 or casting_slot>=0:
		stop_aim()
		return
	var spec: Array = Skills.TABLE[selected_class][aim_slot]
	var p := ground_under(get_viewport().get_mouse_position(),float(spec[Skills.RANGE]))
	if aim_ring.get_child_count()>0 and aim_ring.global_position.distance_to(p)<0.12: return
	aim_ring.global_position = p
	if aim_ring.get_child_count()==0: Art.Sigil.lay(self,aim_ring,zone_radius(spec),Color(spec[Skills.COLOR]),Art.style_of(self,spec[Skills.COLOR]))
	else: aim_ring.get_child(0).mesh = Art.Sigil.patch(self,p,zone_radius(spec))

func confirm_aim() -> void:
	if aim_slot<0: return
	var slot := aim_slot
	_move_aim()
	if aim_slot<0: return
	cast_at(slot,aim_ring.global_position)

## Larga a magia num lugar escolhido.
func cast_at(slot: int,point: Vector3) -> void:
	stop_aim()
	var level := water_at(point)
	if is_finite(level): point.y = maxf(point.y,level)
	cast_point = point
	cast(slot)
	if casting_slot<0: cast_point = Vector3.INF

func _face_point(p: Vector3) -> void:
	var delta := p-hero.global_position
	if Vector2(delta.x,delta.z).length()>0.1: face = atan2(-delta.x,-delta.z)

func _release_placed(spec: Array,spot: Vector3) -> void:
	var color := Color(spec[Skills.COLOR])
	var kind := Art.style_of(self,spec[Skills.COLOR])
	var radius := zone_radius(spec)
	if spec[Skills.DELIVERY]=="meteor":
		var epoch := combat_epoch
		Art.meteor(self,spot,radius,color,0.75,func():
			if menu or epoch!=combat_epoch: return
			for m in mobs:
				if m.hp>0 and ((m.node.global_position-spot)*Vector3(1,0,1)).length()<=radius+float(m.get("girth",0.0)): apply_skill_result(spec,m))
		return
	Art.Sigil.flash(self,spot,radius*1.1,color,kind,0.8)
	skill_state.add_zone(spot,{"radius":radius,"left":float(spec[Skills.DURATION]),"damage":int(spec[Skills.DAMAGE]),"status":spec[Skills.STATUS],"color":color,"style":kind,"burning":spec[Skills.VFX]=="ground"})

## Explosao em volta do corpo, uma vez por magia.
func _area_burst(spec: Array) -> void:
	var color := Color(spec[Skills.COLOR])
	var kind := Art.style_of(self,spec[Skills.COLOR])
	Art.nova(self,hero.global_position,float(spec[Skills.RANGE]),color,kind,spec[Skills.VFX]!="lightning" and kind!=Art.Sigil.HOLY)
	Art.Water.react(self,hero.global_position,kind,float(spec[Skills.RANGE]))
	quake(hero.global_position,0.55,10.0)

## Magias sobre si mesmo: cada tipo tem a sua cena.
func _self_art(spec: Array) -> void:
	var color := Color(spec[Skills.COLOR])
	var kind := Art.style_of(self,spec[Skills.COLOR])
	match spec[Skills.STATUS]:
		"heal","hot","healhot","mana": Art.heal(self,hero,color,kind,spec[Skills.CAST]>0 or spec[Skills.STATUS]=="healhot")
		"might","vigor","grace","fury","spirit": Art.blessing(self,hero,color,kind,Spells._render_icon(spec[Skills.ICON],spec[Skills.COLOR]))
		"absorb","ward": Art.Sigil.flash(self,hero.global_position,hero.model_height,color,kind,1.0)
		"sanctuary": Art.Sigil.flash(self,hero.global_position,4.6,color,kind,0.9)
		_: ClassVFX.release(self,spec[Skills.VFX],_hand_world(true),hero.position+Vector3.UP*0.8,color,2.0,hero.rotation.y)

## A terra treme: mais forte perto, nada longe.
func quake(at: Vector3,power: float,reach: float) -> void:
	if not is_instance_valid(hero): return
	camera_shake = maxf(camera_shake,power*clampf(1.0-hero.global_position.distance_to(at)/reach,0.0,1.0))

## Peso do golpe: corpo e alvo seguram um instante no impacto.
func hit_stop(m,seconds := 0.07) -> void:
	var held: Array = []
	if is_instance_valid(hero) and hero.anim: held.append(hero.anim)
	if is_instance_valid(m.get("visual")) and is_instance_valid(m.visual.animation_player): held.append(m.visual.animation_player)
	for a in held:
		if a.has_meta("segura") : continue
		a.set_meta("segura",a.speed_scale)
		a.speed_scale = a.speed_scale*0.06
		get_tree().create_timer(seconds).timeout.connect(func():
			if is_instance_valid(a) and a.has_meta("segura"):
				if a.speed_scale<=float(a.get_meta("segura"))*0.07: a.speed_scale = a.get_meta("segura")
				a.remove_meta("segura"))
	camera_shake = maxf(camera_shake,0.45)

func apply_skill_result(spec: Array,m) -> void:
	var blow := int(spec[Skills.DAMAGE])
	if spec[Skills.STATUS]=="execute" and float(m.hp)<enemy_max_hp(m)*float(spec[Skills.DURATION])/100.0: blow *= 2
	if blow>0: damage(m,blow,false)
	if m.hp<=0: return
	var duration: float = float(spec[Skills.DURATION])
	match spec[Skills.STATUS]:
		"stun":
			m.stun = maxf(float(m.stun),duration)
			m["control_name"] = "Atordoado pela Luz" if spec[Skills.VFX]=="hammer" else "Golpe na nuca" if spec[Skills.VFX]=="sap" else "Congelado" if spec[Skills.ICON]=="frozen" else "Atordoado pelo impacto" if spec[Skills.DELIVERY]=="dash" else "Atordoado"
			if is_instance_valid(m.get("visual")): m.visual.play_clip("Hit_React",0.06,true)
		"fear":
			m["fear"] = duration
			m.stun = 0.0
			combat_target = null
			combat_time = 0.0
		"root": m["root"] = duration
		"slow": m["slow"] = duration
		"poison","bleed","burn":
			m[spec[Skills.STATUS]] = duration
			m["poison_tick"] = 1.0
		"drain": heal_self(duration,Color("e07ab8"))

## Salto de recuo: sai do alcance sem atravessar parede nem morador.
func _leap_back(metres: float) -> void:
	var from: Vector3 = hero.position
	var back := Vector3(sin(face),0,cos(face))
	var actor = hero
	var state := {"done":0.0}
	var tw := create_tween()
	tw.tween_method(func(t: float):
		if menu or hero!=actor or hp<=0: return
		var gap: float = (t-float(state.done))*metres
		state.done = t
		var next: Vector3 = slide_on_walls(hero.position,push_from_bodies(hero.position+back*gap,0.016))
		if forest: next = forest.clamp_position(next)
		next.y = support_height(next,hero.position.y+0.4)+sin(t*PI)*0.55
		hero.position = next
	,0.0,1.0,0.34).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	combat_target = null

func _apply_self_skill(spec: Array) -> void:
	var duration: float = float(spec[Skills.DURATION])
	match spec[Skills.STATUS]:
		"fury":
			fury_time = duration
			skill_state.add_buff("fury",duration,Color(spec[Skills.COLOR]),Art.Sigil.RAGE,spec[Skills.NAME])
		"heal": heal_self(duration,Color(spec[Skills.COLOR]))
		"hot": skill_state.add_hot(spec[Skills.NAME],duration,Skills.hot_seconds(spec),Color(spec[Skills.COLOR]))
		"healhot":
			heal_self(duration,Color(spec[Skills.COLOR]))
			skill_state.add_hot(spec[Skills.NAME],duration*0.15,Skills.hot_seconds(spec),Color(spec[Skills.COLOR]))
		"absorb":
			skill_state.add_absorb(duration*max_health()/120.0,10.0,Color(spec[Skills.COLOR]),spec[Skills.VFX],spec[Skills.NAME])
			# Um escudo por vez: os outros esperam um pouco.
			for n in cd.size():
				var other: Array = Skills.TABLE[selected_class][n]
				if other[Skills.STATUS] in ["absorb","ward"] and other!=spec: cd[n] = maxf(cd[n],8.0)
		"might","vigor","grace": skill_state.add_buff(spec[Skills.STATUS],duration,Color(spec[Skills.COLOR]),Art.style_of(self,spec[Skills.COLOR]),spec[Skills.NAME])
		"sanctuary": skill_state.add_zone(hero.global_position,{"radius":4.0,"left":duration,"damage":0,"heal":float(spec[Skills.DAMAGE]),"status":"","color":Color(spec[Skills.COLOR]),"style":Art.style_of(self,spec[Skills.COLOR]),"burning":true})
		"haste": skill_state.haste = duration
		"mana": mp = minf(100,mp+duration)
		"pact":
			hp = maxf(1.0,hp-18.0*max_health()/120.0)
			mp = minf(100,mp+duration)
		"leapback": _leap_back(duration)
		"teleport":
			var dest = hero.position+Vector3(0,0,-9).rotated(Vector3.UP,face)
			if forest: dest = forest.clamp_position(dest)
			else:
				dest.x = clampf(dest.x,-90,90)
				dest.z = clampf(dest.z,-90,90)
			dest.y = land_height(dest.x,dest.z)
			hero.position = dest
			vy = 0.0
			grounded = true
		"stealth":
			stealth_time = duration
			combat_target = null
			combat_time = 0.0
		"ward":
			ward_time = duration
			skill_state.add_ward(duration,Color(spec[Skills.COLOR]),spec[Skills.VFX],spec[Skills.NAME])
		"regen": regen_time = duration
		"spirit":
			spirit_time = duration
			skill_state.add_buff("spirit",duration,Color(spec[Skills.COLOR]),Art.style_of(self,spec[Skills.COLOR]),spec[Skills.NAME])

func toggle_performance() -> void:
	if is_instance_valid(performance_label):
		performance_label.queue_free()
		performance_label = null
		return
	performance_label = centered(435,12,410,"",15,"ffffff")
	performance_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	performance_label.add_theme_color_override("font_shadow_color",Color.BLACK)
	performance_label.add_theme_constant_override("shadow_offset_x",1)
	performance_label.add_theme_constant_override("shadow_offset_y",1)
	performance_elapsed = 0.0
	performance_peak = 0.0

func _tick_performance(dt: float) -> void:
	if not is_instance_valid(performance_label): return
	performance_elapsed += dt
	performance_peak = maxf(performance_peak,dt*1000.0)
	if performance_elapsed>=0.5:
		performance_label.text = "%d FPS   |   pico %.1f ms (F8)" % [Engine.get_frames_per_second(),performance_peak]
		performance_elapsed = 0.0
		performance_peak = 0.0

func _tick_hud(dt: float) -> void:
	hud_elapsed += dt
	if hud_elapsed>=0.05:
		hud_elapsed = fmod(hud_elapsed,0.05)
		update_hud()

func _process(dt):
	clock += dt
	if menu or not hero: return
	_tick_performance(dt)
	if forest and forest.river: forest.river.tick(dt,hero.position)
	if scenery: scenery.tick(dt,hero.global_position)
	if port: port.tick(dt,hero.global_position)
	_tick_homes(dt)
	refresh_mining_deposits()
	for resident in residents: Routine.tick(self,resident,minf(dt,0.05))
	if is_instance_valid(item_window) and item_mode!="bag" and (_cast_moving() and not (get_viewport().gui_get_focus_owner() is LineEdit)):
		close_items()
	if is_trade_open() and not trade_near(): close_items()
	if loot_source!=null and (loot_source.hp>0 or hero.global_position.distance_to(loot_source.node.global_position)>3.5): close_items()
	tick_gather(dt)
	if loot_source!=null and loot_hold_time>=0 and hero.current==&"shared/Bend and pick up" and hero.anim.current_animation_position>=loot_hold_time:
		hero.anim.seek(loot_hold_time,true)
		hero.anim.speed_scale=0
		loot_hold_time=-1
	update_quest_markers()
	clouds = move_toward(clouds,1.0 if wet else 0.0,dt*0.5)
	if rain.emitting: rain.position = hero.position+Vector3.UP*10
	if not is_equal_approx(last_clouds,clouds):
		last_clouds = clouds
		sun.light_energy = (1.30 if scenery else 0.66)*(1.0-clouds*0.74)
		var env = get_viewport().world_3d.environment
		env.fog_density = (0.0022 if scenery else 0.006)+clouds*0.030
		env.fog_light_color = Color("adceda").lerp(Color("536078"),clouds)
		env.ambient_light_energy = (0.62 if scenery else 0.44)-clouds*0.17
	for i in cd.size(): cd[i]=maxf(0,cd[i]-dt)
	skill_state.tick(dt)
	_watch_level()
	fury_time = maxf(0,fury_time-dt)
	ward_time = maxf(0,ward_time-dt)
	stealth_time = maxf(0,stealth_time-dt)
	spirit_time = maxf(0,spirit_time-dt)
	if regen_time>0 and not underwater: hp = minf(max_health(),hp+dt*9)
	regen_time = maxf(0,regen_time-dt)
	melee_cd = maxf(0,melee_cd-dt)
	action_time = maxf(0,action_time-dt)
	_tick_cast(dt)
	if is_instance_valid(cast_effort) and cast_effort.active: cast_effort.advance(dt)
	_move_aim()
	if respawn_time>0:
		respawn_time -= dt
		if respawn_time<=0:
			hero.position = spawn_point
			if selected_class==0: mp=0
			clear_selection()
			vy = 0
			grounded = true
			_reset_swimming()
			velocity = Vector3.ZERO
			hp = max_health()
			notice.text = "Você retornou ao santuário"
			for m in mobs: m.node.position = m.home
			hero.play(&"Idle",0.1)
			camera_follow(dt)
		_tick_hud(dt)
		return
	combat_time = maxf(0.0,combat_time-dt)
	if combat_target != null and (combat_target.hp <= 0 or combat_time <= 0): combat_target = null
	update_selection_ring()
	if Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
		var cursor := world_cursor(get_viewport().get_mouse_position())
		if cursor != last_game_cursor:
			Input.set_default_cursor_shape(cursor)
			last_game_cursor = cursor
	if not is_instance_valid(item_window) and not is_instance_valid(character_window) and not is_instance_valid(bag_window) and not is_instance_valid(admin_window) and gather_left<=0 and combat_target != null and distance_to_enemy(combat_target) <= attack_range() and action_time <= 0 and melee_cd <= 0:
		basic_attack()
	move_hero(minf(dt,0.05))
	_update_breath(dt)
	camera_follow(dt)
	enemies(dt)
	_tick_hud(dt)

func start_jump() -> void:
	leaping = hero.uses_shared_gait and hero.has_clip(&"Leap") and velocity.length()>3.0
	jump_windup = RUN_JUMP_WINDUP if leaping else JUMP_WINDUP
	if leaping: stop_social()
	# O primeiro quadro do clip ja e a flexao: chega nele antes de empurrar.
	elif hero.uses_shared_gait: animate_action(&"Jump",JUMP_WINDUP+0.30,0.35,JUMP_WINDUP)
	else: animate_action(&"Jump",0.78,1.25)

func _tick_jump(dt: float) -> void:
	if swimming or respawn_time>0: leaping = false
	if jump_windup<=0.0: return
	if not grounded or swimming or respawn_time>0:
		jump_windup = 0.0
		return
	jump_windup -= dt
	if jump_windup>0.0: return
	jump_windup = 0.0
	grounded = false
	vy = JUMP_SPEED
	if leaping:
		action_time = 0.0
		hero.play(&"Leap",0.14,1.0)
	elif hero.uses_shared_gait:
		action_time = 0.28
		hero.anim.speed_scale = 1.25

const BODY_RADIUS := 0.34
const NPC_RADIUS := 0.30
## Corpos ocupam lugar: o heroi contorna NPCs e inimigos em vez de atravessar.
func push_from_bodies(p: Vector3,dt: float) -> Vector3:
	var around: Array = []
	for m in mobs:
		if m.hp>0 and is_instance_valid(m.node): around.append([m.node.global_position,(1.05 if m.big else 0.38)+float(m.get("girth",0.0))])
	for r in residents:
		if is_instance_valid(r.node): around.append([r.node.global_position,NPC_RADIUS])
	for body in around:
		var away: Vector3 = (p-body[0])*Vector3(1,0,1)
		var reach: float = BODY_RADIUS+float(body[1])
		if away.length_squared()>=reach*reach or absf(p.y-body[0].y)>1.7: continue
		# Quem ja estava sobreposto sai aos poucos, sem salto.
		var was: Vector3 = (hero.position-body[0])*Vector3(1,0,1)
		var goal: float = reach if was.length()>=reach-0.02 else minf(reach,was.length()+dt*3.0)
		if away.length()>=goal: continue
		var out: Vector3 = away.normalized() if away.length()>0.01 else Vector3(sin(face),0,cos(face))
		p += out*(goal-away.length())
	return p

## O corpo tem largura: encosta, desliza na parede e nao cruza quinas.
func slide_on_walls(from: Vector3,to: Vector3) -> Vector3:
	var space := get_world_3d().direct_space_state
	var moved := (to-from)*Vector3(1,0,1)
	if moved.length()<0.0005: return to
	for height in [0.65,1.25]:
		var lift: Vector3 = Vector3.UP*(from.y+height)
		var start: Vector3 = from*Vector3(1,0,1)+lift
		for attempt in 2:
			var finish: Vector3 = to*Vector3(1,0,1)+lift
			if start.distance_to(finish)<0.0005: break
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(start,finish+(finish-start).normalized()*BODY_RADIUS,2))
			if hit.is_empty() or absf(hit.normal.y)>=0.6: break
			to = _clear_of(to,hit,finish)
		for k in 8:
			var ray: Vector3 = Vector3(sin(k*PI/4.0),0,cos(k*PI/4.0))*BODY_RADIUS
			var finish: Vector3 = to*Vector3(1,0,1)+lift
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(finish,finish+ray,2))
			if not hit.is_empty() and absf(hit.normal.y)<0.6: to = _clear_of(to,hit,finish)
	var eye: Vector3 = from+Vector3.UP*0.65
	var wall := space.intersect_ray(PhysicsRayQueryParameters3D.create(eye,Vector3(to.x,eye.y,to.z),2))
	if not wall.is_empty() and absf(wall.normal.y)<0.6: return Vector3(from.x,to.y,from.z)
	return to

func _clear_of(p: Vector3,hit: Dictionary,at: Vector3) -> Vector3:
	var n: Vector3 = (hit.normal*Vector3(1,0,1)).normalized()
	return p+n*maxf(0.0,BODY_RADIUS-(at-hit.position).dot(n))

func move_hero(dt):
	_tick_jump(dt)
	var typing := get_viewport().gui_get_focus_owner() is LineEdit or (is_instance_valid(discard_dialog) and discard_dialog.visible)
	var side = 0 if typing else int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A))
	var forward = 0 if typing else int(Input.is_key_pressed(KEY_W))-int(Input.is_key_pressed(KEY_S))
	var turn_input = side if not hold_right else 0
	if forward!=0: auto_run=false
	if auto_run or (hold_left and hold_right): forward=1
	if hold_right:
		face = yaw
	if not hold_right:
		face -= side*dt*2.65
		if not hold_left: yaw -= side*dt*2.65
		side=0
	if not typing: side += int(Input.is_key_pressed(KEY_E))-int(Input.is_key_pressed(KEY_Q))
	if not hold_left and not hold_right and forward: yaw=lerp_angle(yaw,face,1-exp(-dt*5))
	var v=Vector3(side,0,-forward).normalized().rotated(Vector3.UP,face)
	var speed = 2.55 if Input.is_key_pressed(KEY_SHIFT) else (3.32 if forward<0 else 5.7)
	if hero.uses_fox and not hero.uses_shared_gait and speed > 3.5: speed = 3.8
	if hero.uses_fox and not hero.uses_shared_gait and side != 0 and forward == 0: speed = minf(speed, 2.8)
	if swimming: speed = 2.45
	elif hero.heavy_gait: speed *= hero.HEAVY_MOVE_MULTIPLIER
	if skill_state.haste>0 and not swimming: speed *= 1.5
	velocity=velocity.lerp(v*speed,1.0-exp(-dt*(25.0 if grounded else 17.0)))
	if velocity.length()<0.022: velocity=Vector3.ZERO
	var p = hero.position+velocity*dt
	if forest:
		# Mar aberto: a corrente segura e devolve o nadador para a costa.
		var open_sea: float = p.x-(Port.Shape.LIMIT-34.0)
		if swimming and open_sea>0.0:
			p.x -= dt*lerpf(0.6,3.4,clampf(open_sea/26.0,0.0,1.0))
			if notice and sea_warning<=0.0:
				sea_warning = 6.0
				notice.text = "A corrente do mar aberto é forte demais. Volte para a costa."
		sea_warning = maxf(0.0,sea_warning-dt)
		p = forest.clamp_position(p)
	else:
		p.x = clampf(p.x,-90,90)
		p.z = clampf(p.z,-90,90)
	for b in blocks:
		var diff = Vector3(p.x,0,p.z)-b
		if diff.length()<1.14: p+=diff.normalized()*(1.14-diff.length())
	p = push_from_bodies(p,dt)
	if is_inside_tree(): p = slide_on_walls(hero.position,p)
	# Resolve the support surface only after horizontal collisions. Small
	# changes in height are ordinary walking, not separate falling events.
	var floor_y := support_height(p,hero.position.y)
	if not is_finite(floor_y):
		p = hero.position
		floor_y = support_height(p,p.y)
		if not is_finite(floor_y): floor_y = p.y
	var surface: float = water_at(p)
	var can_swim := forest and is_finite(surface) and floor_y < surface-0.72
	if can_swim and (swimming or hero.position.y+minf(vy,0.0)*dt <= surface-0.22):
		_swim_step(p,floor_y,surface,v,dt,Input.is_key_pressed(KEY_SPACE),Input.is_key_pressed(KEY_CTRL))
		return
	if swimming:
		swimming = false
		underwater = false
		dive_depth = 0.0
		grounded = true
		vy = 0.0
		hero.position.y = maxf(hero.position.y,floor_y)
	var was_grounded := grounded
	var horizontal_step := Vector2(p.x-hero.position.x,p.z-hero.position.z).length()
	var snap_distance := maxf(GROUND_SNAP,horizontal_step*1.4)
	if grounded and vy <= 0.0 and hero.position.y-floor_y <= snap_distance:
		p.y = floor_y
		vy = 0.0
	else:
		vy -= dt*18.0
		p.y = hero.position.y+vy*dt
		if p.y <= floor_y and vy <= 0.0:
			p.y = floor_y
			vy = 0.0
			grounded = true
		else:
			grounded = false
	var landed := grounded and not was_grounded
	# Agua rasa: cada passada e cada pouso levantam agua.
	if grounded and is_finite(surface) and surface>floor_y+0.05:
		wade_distance += horizontal_step
		if landed: CombatFX.splash(self,Vector3(p.x,surface,p.z),1.0)
		elif wade_distance>0.95:
			wade_distance = 0.0
			CombatFX.splash(self,Vector3(p.x,surface,p.z),0.30)
	var dist_step=((p-hero.position)*Vector3(1,0,1)).length()
	hero.position = p
	if casting_slot >= 0 and cast_target != null:
		face_enemy(cast_target)
	elif casting_slot >= 0 and cast_point.is_finite():
		_face_point(cast_point)
	elif casting_slot < 0 and combat_target != null and velocity.length() < 0.1 and turn_input == 0 and not hold_right:
		face_enemy(combat_target)
	var body_face: float = face
	if hero.uses_reference_gait and side != 0 and forward >= 0:
		body_face = face - atan2(float(side),float(forward))
	hero.rotation.y = lerp_angle(hero.rotation.y,body_face,1-exp(-dt*14))
	if hero.uses_reference_gait:
		hero.set_look_twist(wrapf(face-hero.rotation.y,-PI,PI))
	if hero.uses_shared_gait and landed:
		var was_leaping := leaping
		leaping = false
		# Quem segue correndo absorve o pouso na propria passada, em vez de
		# deslizar agachado; parado, usa a absorcao completa.
		if (forward!=0 or side!=0) and velocity.length()>1.5 and casting_slot<0:
			action_time = 0.0
			var ground_clip := hero.fitted_gait(locomotion_clip(velocity.length()/hero.HEAVY_MOVE_MULTIPLIER if hero.heavy_gait else velocity.length(),side,forward),velocity.length())
			var phase: float = hero.LEAP_LANDING if was_leaping else 0.0
			hero.play(ground_clip,0.16,clampf(velocity.length()/hero.ref_speed(ground_clip),0.65,hero.max_gait_rate()),phase*hero.anim.get_animation(hero._names[ground_clip]).length)
			return
		animate_action(&"Land",0.32,1.5)
		return
	# Sair andando interrompe a absorcao do pouso.
	if hero.current==&"Land" and action_time>0 and (forward!=0 or side!=0): action_time = 0.0
	if loot_source!=null: return
	if action_time<=0:
		if hero.uses_shared_gait and not grounded and hero.has_clip(&"Fall"):
			hero.play(&"Leap" if leaping else &"Fall",0.12)
			return
		var speed_now = dist_step/maxf(0.0001,dt)
		if social_clip != &"":
			if not grounded or combat_target != null or turn_input != 0 or side != 0 or forward != 0 or speed_now >= 0.1 or not hero.anim.is_playing() or hero.current != social_clip:
				stop_social()
			else:
				return
		if speed_now<0.1:
			if hero.uses_reference_gait and turn_input != 0:
				var turn_clip := turn_in_place_clip(turn_input)
				hero.play(turn_clip,0.15,1.0 if hero.uses_shared_gait else 0.65)
			else:
				hero.play(combat_stance() if combat_target != null and combat_time > 0 and grounded else &"Idle",0.17)
		else:
			var clip := locomotion_clip(speed_now/hero.HEAVY_MOVE_MULTIPLIER if hero.heavy_gait else speed_now,side,forward)
			if hero.uses_shared_gait: clip = hero.fitted_gait(clip,speed_now)
			var rate = clampf(speed_now/hero.ref_speed(clip),0.45 if hero.uses_fox and not hero.uses_shared_gait else 0.65,2.4 if hero.uses_fox and not hero.uses_shared_gait else hero.max_gait_rate())
			hero.play(clip,0.18,rate)

func _reset_swimming() -> void:
	swimming = false
	underwater = false
	dive_depth = 0.0
	breath = BREATH_MAX
	if is_instance_valid(breath_panel): breath_panel.hide()

func _swim_step(p: Vector3, floor_y: float, surface: float, direction: Vector3, dt: float, ascend: bool, dive: bool) -> void:
	if not swimming:
		swimming = true
		# Quanto mais alta a queda, maior o mergulho.
		CombatFX.splash(self,Vector3(p.x,surface,p.z),clampf(0.8+absf(minf(vy,0.0))*0.13,0.8,1.6))
		dive_depth = 0.0
		stop_social()
		_cancel_cast()
		action_time = 0.0
		combat_target = null
		combat_time = 0.0
	grounded = false
	vy = 0.0
	var head_offset := hero.head_height
	var head_bone := hero.skeleton.find_bone("Head")
	if head_bone>=0:
		head_offset = hero.skeleton.to_global(hero.skeleton.get_bone_global_pose(head_bone).origin).y-hero.global_position.y
	head_offset = clampf(head_offset,0.20,hero.model_height)
	var max_depth := maxf(0.0,surface-floor_y-head_offset-0.12)
	if dive: dive_depth += dt*1.35
	elif ascend: dive_depth -= dt*1.8
	dive_depth = clampf(dive_depth,0.0,max_depth)
	var target_y := maxf(floor_y+0.15,surface-head_offset+0.13-dive_depth)
	p.y = move_toward(hero.position.y,target_y,dt*3.2)
	hero.position = p
	underwater = p.y+head_offset < surface-0.16
	var moving := direction.length_squared()>0.01
	if not underwater:
		swim_ripple -= dt*(2.2 if moving else 0.8)
		if swim_ripple<=0.0:
			swim_ripple = 1.0
			CombatFX.ripple(self,Vector3(p.x,surface,p.z),1.1 if moving else 0.8,1.3,0.7)
	if moving: hero.rotation.y = lerp_angle(hero.rotation.y,atan2(-direction.x,-direction.z),1.0-exp(-dt*8.0))
	else: hero.rotation.y = lerp_angle(hero.rotation.y,face,1.0-exp(-dt*8.0))
	hero.set_look_twist(0.0)
	var clip: StringName = &"shared/Swim forward" if moving else &"shared/Tread water"
	if hero.has_clip(clip): hero.play(clip,0.2,0.90)
	else: hero.play(&"Idle",0.2)

func _update_breath(dt: float) -> void:
	if underwater:
		breath = maxf(0.0,breath-dt)
		if breath<=0.0: hp = maxf(0.0,hp-15.0*dt)
	else:
		breath = minf(BREATH_MAX,breath+dt*8.0)
	if is_instance_valid(breath_panel):
		breath_panel.visible = swimming or breath<BREATH_MAX
		breath_progress.value = breath
		breath_label.text = "Sem fôlego!" if breath<=0.0 else "Fôlego  •  %d s"%ceili(breath)

func support_height(p: Vector3, reference_y: float) -> float:
	if forest: return forest.floor_at(p,reference_y,get_world_3d().direct_space_state)
	var floor_y := land_height(p.x,p.z)
	var river := absf(p.x-35.0-7.0*sin(p.z*0.045))
	if river<3.8: floor_y = maxf(floor_y,-0.36)
	if river<8.5:
		for bridge_z in [-48,12,68]:
			if absf(p.z-bridge_z)<2.0: floor_y = 0.24
	return floor_y

func turn_in_place_clip(direction: int) -> StringName:
	if hero.uses_shared_gait:
		return &"TurnRight" if direction > 0 else &"TurnLeft"
	return &"StrafeRight" if direction > 0 else &"StrafeLeft"

# All compatible characters use the Corvino forward gait, even when body yaw
# follows a lateral/diagonal direction.
func locomotion_clip(speed_now: float, side: int, forward: int) -> StringName:
	if hero.uses_reference_gait and forward < 0:
		return &"Backpedal"
	if hero.uses_fox and not hero.uses_shared_gait and side != 0:
		return &"Run" if forward > 0 else &"Walk"
	return &"Run" if speed_now > 3.5 else &"Walk"

func camera_follow(dt):
	var p = hero.position
	var center = p+Vector3.UP*clampf(hero.head_height*0.75,0.95,1.65)
	var back = Vector3(0,sin(pitch),cos(pitch)).rotated(Vector3.UP,yaw)
	var dist = zoom
	for b in blocks:
		var delta = Vector3(b.x,center.y,b.z)-center
		var along = delta.dot(back.normalized()*Vector3(1,0,1))/maxf(0.1,cos(pitch))
		if along>1 and (delta-back*along*Vector3(1,0,1)).length()<1:
			dist = minf(dist,maxf(1.2,along-1))
	if forest:
		var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(center,center+back*dist,6))
		if not hit.is_empty(): dist = minf(dist,maxf(0.6,center.distance_to(hit.position)-0.25))
	camera_arm=lerpf(camera_arm,dist,1-exp(-dt*(12.0 if dist<camera_arm else 4.8)))
	cam.position = center+back*camera_arm
	if camera_shake>0.001:
		camera_shake = maxf(0.0,camera_shake-dt*3.6)
		cam.position += (cam.basis.x*sin(clock*71.0)+cam.basis.y*sin(clock*93.0+1.3))*camera_shake*camera_shake*0.055
	cam.look_at(center)

# Percentagens iniciais por classe (parry, block). Equipamentos podem acrescentar atributos.
const BASE_DEFENSE = [[10.0,12.0],[8.0,16.0],[3.0,0.0],[6.0,0.0],[12.0,0.0],[3.0,0.0],[4.0,0.0],[6.0,0.0]]
const BLOCK_REDUCTION := 0.40

func defense_stats() -> Vector2:
	var base: Array = BASE_DEFENSE[selected_class]
	var stats := Vector2(base[0],base[1])
	for item in equipped_items.values():
		stats.x += float(item.get("parry",0.0))
		stats.y += float(item.get("block",0.0))
	return Vector2(clampf(stats.x,0.0,100.0),clampf(stats.y,0.0,100.0-stats.x))

func defense_result(roll: float) -> StringName:
	var stats := defense_stats()
	if roll < stats.x: return &"Parry"
	if roll < stats.x + stats.y: return &"Block"
	return &"Hit"

func receive_enemy_attack(amount: int, roll: float = -1.0) -> void:
	if loot_source!=null: close_items()
	if selected_class==0: mp=minf(100,mp+5)
	cancel_gather("Coleta interrompida pelo combate")
	stop_social()
	close_social_menu()
	# Active magical wards remain independent of the passive physical defense.
	if ward_time > 0:
		notice.text = "Ataque absorvido pela proteção"
		skill_state.struck()
		pulse(hero.position,ICE,1.25)
		return
	if skill_state.absorb>0.0:
		amount = skill_state.soak(amount,last_attacker)
		pulse(hero.position,ICE,1.0)
		if amount<=0:
			notice.text = "Dano absorvido pela barreira"
			return
	var result := defense_result(randf()*100.0 if roll < 0.0 else roll)
	match result:
		&"Parry":
			notice.text = "Parry · ataque desviado"
			pulse(hero.position,GOLD,1.25)
			if action_time<=0: animate_action(&"Parry",0.45,1.3)
		&"Block":
			var reduced := maxi(1,roundi(amount*(1.0-BLOCK_REDUCTION)))
			hp -= reduced
			notice.text = "Block · %d de dano evitado" % (amount-reduced)
			pulse(hero.position,ICE,1.25)
			if action_time<=0: animate_action(&"Block",0.45,1.3)
		_:
			hp -= amount
			_hurt_fx(amount)
			_cape_gust(hero.global_basis.z,1.2)
			if action_time<=0: animate_action(&"Hit_React",0.42,1.35)

func enemy_attack(m, reach: float):
	var magical: bool=m.get("kind","") in ["skeleton-mage","imp"]
	var epoch:=combat_epoch
	var amount:=int(m.get("attack_damage",22 if m.get("kind","")=="iron-colossus" else 16)) if m.big else 7+maxi(0,int(m.get("level",1))-1)
	if is_instance_valid(m.get("visual")):
		m.visual.play_clip("Cast_Spell" if magical else "Attack_Punch",0.08,true)
		m.action_wait=1.05 if magical else 0.7
		if m.visual is BossModel: m.action_wait = m.visual.animation_player.current_animation_length
	if magical:
		var glow_node:=MagicFX.glow(m.node,Color("b278e7"),0.45)
		glow_node.position=Vector3(0,1.0,0.4)
		Art.Sigil.flash(self,m.node.global_position,1.2,Color("be79ee") if m.get("kind","")=="skeleton-mage" else Color("ff8750"),Art.Sigil.SHADOW if m.get("kind","")=="skeleton-mage" else Art.Sigil.FIRE,0.9)
		get_tree().create_timer(0.65).timeout.connect(func(): if is_instance_valid(glow_node): glow_node.queue_free())
	var windup: float = m.visual.strike_time("Attack_Punch") if m.get("visual") is BossModel else (0.58 if magical else 0.28)
	get_tree().create_timer(windup).timeout.connect(func():
		if menu or epoch!=combat_epoch or m.hp<=0 or hp<=0 or m.stun>0 or m.get("fear",0.0)>0 or m.get("returning",false) or hero.position.distance_to(m.node.position)>reach+0.45: return
		if magical:
			var origin: Vector3=m.node.global_position+Vector3.UP*1.1
			var dest:=hero.global_position+Vector3.UP*0.9
			var color:=Color("be79ee") if m.get("kind","")=="skeleton-mage" else Color("ff8750")
			ClassVFX.projectile(self,"dark_bolt" if m.get("kind","")=="skeleton-mage" else "fireball",origin,dest,color)
			get_tree().create_timer(ClassVFX.flight_time(origin,dest)).timeout.connect(func():
				if menu or epoch!=combat_epoch or hp<=0 or hero.global_position.distance_to(dest-Vector3.UP*0.9)>2.5: return
				ClassVFX.impact(self,hero.global_position+Vector3.UP*0.9,color,"magic")
				Art.blast(self,dest,color,Art.Sigil.SHADOW if m.get("kind","")=="skeleton-mage" else Art.Sigil.FIRE,0.8)
				receive_enemy_attack(amount))
		else:
			ClassVFX.impact(self,hero.global_position+Vector3.UP*0.9,Color("ffd2a2"),"physical")
			if m.get("visual") is BossModel: BossMoves.stomp(self,hero.global_position,m,1.25)
			last_attacker = m
			receive_enemy_attack(amount)
			last_attacker = null)

func enemies(dt):
	var p = hero.position
	var fighting = false
	for m in mobs:
		if m.hp<=0:
			if clock >= float(m.get("respawn_at",INF)) and hero.position.distance_to(m.home)>8.0:
				reset_enemy(m)
			else: continue
		m.action_wait=maxf(0,float(m.get("action_wait",0.0))-dt)
		var a = m.node
		var diff = (p-a.position)*Vector3(1,0,1)
		var d = diff.length()
		if is_instance_valid(m.get("visual")): m.visual.animation_player.active = d < (95.0 if m.visual is BossModel else 58.0)
		if m.get("visual") is BossModel: BossMoves.presence(self,m,d)
		m.label.text = str(m.get("display_name","Sentinela"))+("  ★  " if m.big else "  ")+str(m.hp)
		m.label.visible = d<(46.0 if m.get("visual") is BossModel else 17.0) and not cam.is_position_behind(a.position) and cam.position.distance_to(a.position)>3.1
		for status in ["fear","root","slow","poison","bleed","burn"]:
			m[status] = maxf(0.0,float(m.get(status,0.0))-dt)
		if m.poison>0 or m.bleed>0 or m.burn>0:
			m["poison_tick"] = float(m.get("poison_tick",1.0))-dt
			if m.poison_tick<=0.0:
				m.poison_tick += 1.0
				damage(m,8,false)
				if m.hp<=0: continue
		if m.fear>0:
			m.label.text += "    MEDO %.1f s"%m.fear
			m.label.modulate = Color("bc89ed")
			fighting = true
			var away: Vector3 = -diff.normalized() if d>0.05 else Vector3.RIGHT
			var retreat: Vector3 = a.position+away*dt*2.6
			if forest: retreat=forest.clamp_position(retreat)
			if retreat.distance_to(m.home)<18.0 and (not forest or not forest.river or not is_finite(forest.river.surface_at(retreat))):
				retreat.y = land_height(retreat.x,retreat.z) if forest else a.position.y
				a.position=retreat
				a.rotation.y=atan2(away.x,away.z)
			if is_instance_valid(m.get("visual")): m.visual.play_clip("Walk")
			continue
		if m.stun>0:
			m.stun = maxf(0,m.stun-dt)
			m.label.text += "    %s %.1f s"%[m.get("control_name","Atordoado"),m.stun]
			m.label.modulate = Color(ICE)
			fighting = true
			continue
		m.label.modulate = Color("ffd8b1")
		var home_distance: float=Vector2(a.position.x-m.home.x,a.position.z-m.home.z).length()
		var leash:=30.0 if m.big else 19.0
		var player_home: float=Vector2(p.x-m.home.x,p.z-m.home.z).length()
		if home_distance>leash or (m.get("aggro",false) and (player_home>leash+4.0 or d>leash or swimming or stealth_time>0)):
			m["returning"]=true
			m["aggro"]=false
		if m.get("returning",false):
			if home_distance<0.8:
				m["returning"]=false
				m.hp=enemy_max_hp(m)
				m["routine_left"]=0.0
				if is_instance_valid(m.get("visual")): m.visual.play_clip("Idle")
			else:
				var stepped:=Routine.step(self,a,m.home,4.6,minf(dt,0.05),m.home,leash+2.0)
				if is_instance_valid(m.get("visual")): m.visual.play_clip("Run" if stepped else "Idle")
				if not stepped:
					m["blocked_return"]=float(m.get("blocked_return",0.0))+dt
					if m.blocked_return>4.0 and d>18.0:
						a.position=m.home
						m["blocked_return"]=0.0
				else: m["blocked_return"]=0.0
			continue
		if not swimming and stealth_time<=0 and player_home<leash+4.0 and (d<6.25+2.0*float(m.get("girth",0.0)) or m.get("aggro",false) or (d<15 and m.hp<enemy_max_hp(m))):
			m["aggro"]=true
			fighting = true
			a.rotation.y = atan2(diff.x,diff.z)
			if BossMoves.known(str(m.get("kind",""))) and BossMoves.tick(self,m,dt): continue
			var enemy_range:=11.0 if m.get("kind","") in ["skeleton-mage","imp"] else (2.8 if m.big else 1.65)
			if m.get("visual") is BossModel: enemy_range = maxf(2.8,0.95*a.scale.y)
			if d>enemy_range:
				if m.root>0:
					m.label.text += "    ENRAIZADO"
					if is_instance_valid(m.get("visual")): m.visual.play_clip("Idle")
					continue
				if m.action_wait>0.0: continue
				var pace:=2.0 if m.slow>0 else (4.4 if m.big else 5.0)
				if BossMoves.held(m):
					# Acorrentado: nao persegue, mas continua usando os golpes de longe.
					m.visual.play_clip("CombatIdle")
					continue
				var stepped:=Routine.step(self,a,p,pace,minf(dt,0.05),m.home,leash)
				if is_instance_valid(m.get("visual")):
					m.visual.play_clip(("Walk" if m.slow>0 else "Run") if stepped else "CombatIdle")

			else:
				m.wait -= dt
				if m.wait<=0:
					m.wait=2.4 if enemy_range>2 else 1.55
					enemy_attack(m,enemy_range)
				elif is_instance_valid(m.get("visual")) and m.action_wait<=0: m.visual.play_clip("CombatIdle")
		elif m.action_wait<=0:
			if BossMoves.held(m): m.visual.play_clip("Idle")
			else: Routine.tick(self,m,minf(dt,0.05),true)
	if hp<=0:
		combat_epoch += 1
		_cancel_cast()
		auto_run = false
		animate_action(&"Death",1.8)
		respawn_time = 1.9
		notice.text = "Retornando ao santuário…"
	elif not fighting and not underwater:
		hp = minf(max_health(),hp+dt*8)
	if selected_class==0:
		if not fighting and combat_target==null: mp=maxf(0,mp-dt*3)
	else: mp=minf(100,mp+dt*(10.0 if selected_class==4 else 7.0 if selected_class==3 else 5.0))

func clear_selection():
	selected_target=null
	selected_npc={}
	combat_target=null
	portrait_target=null
	if is_instance_valid(selection_ring): selection_ring.hide()
	if is_instance_valid(target_frame): target_frame.hide()

func select_mob(m: Dictionary,attack: bool):
	if m.hp<=0 or not is_instance_valid(m.node): return
	if selected_target!=m:
		_cancel_cast()
		combat_target=null
	if is_instance_valid(item_window) and item_mode!="bag": close_items()
	cancel_gather()
	stop_social()
	selected_npc={}
	selected_target=m
	if attack:
		if weapons_sheathed:set_weapons_sheathed(false,false)
		combat_target=m
		combat_time=12.0
		face_enemy(m)
	update_target_hud()
	update_selection_ring()
	if attack:
		if distance_to_enemy(m)<=attack_range(): basic_attack()
		else: notice.text="Alvo selecionado · aproxime-se"

func select_npc(entry: Dictionary):
	if not is_instance_valid(entry.get("node")): return
	if selected_npc.get("node")!=entry.node:
		_cancel_cast()
		if is_instance_valid(item_window) and item_mode!="bag": close_items()
	selected_target=null
	combat_target=null
	selected_npc=entry
	update_target_hud()
	update_selection_ring()

func npc_title(entry: Dictionary) -> String:
	var role: String=entry.get("kind",entry.get("role","villager"))
	return {"forge":"Ferreiro de Âmbar","merchant":"Mercador de Âmbar","guard":"Capitão de Âmbar","villager":"Morador","farmer":"Coletor","scout":"Patrulheiro","elf-ranger":"Guarda","miller":"Moleiro"}.get(role,role.capitalize())

func selection_actor() -> Node3D:
	if not selected_npc.is_empty() and is_instance_valid(selected_npc.get("node")): return selected_npc.node
	if selected_target!=null and selected_target.hp>0 and is_instance_valid(selected_target.get("node")): return selected_target.node
	return null

func update_selection_ring():
	var actor:=selection_actor()
	if not is_instance_valid(actor) or not actor.is_visible_in_tree() or menu:
		if is_instance_valid(selection_ring): selection_ring.hide()
		return
	if not is_instance_valid(selection_ring):
		selection_ring=MeshInstance3D.new()
		var mesh:=TorusMesh.new()
		mesh.inner_radius=0.65
		mesh.outer_radius=0.70
		selection_ring.mesh=mesh
		selection_ring.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		selection_material=StandardMaterial3D.new()
		selection_material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		selection_ring.material_override=selection_material
		add_child(selection_ring)
	selection_material.albedo_color=Color("65e5a1") if not selected_npc.is_empty() else Color("ef7766")
	selection_ring.global_position=actor.global_position+Vector3.UP*0.055
	selection_ring.scale=Vector3(maxf(1.0,actor.scale.x),0.35,maxf(1.0,actor.scale.z))
	selection_ring.show()

func update_target_hud():
	if not is_instance_valid(target_frame): return
	var friendly:=not selected_npc.is_empty()
	if not friendly and selected_target==null and combat_target!=null and combat_target.hp>0: selected_target=combat_target
	var target=selected_npc if friendly else selected_target
	var actor:=selection_actor()
	if not is_instance_valid(actor):
		clear_selection()
		return
	target_frame.show()
	target_frame.life.visible=not friendly
	if friendly:
		target_frame.heading.text=npc_title(selected_npc)
		target_frame.subtitle.text="NPC · Amigável"
	else:
		target_frame.heading.text=str(target.get("display_name","Sentinela"))
		target_frame.subtitle.text="Nv. %d%s"%[int(target.get("level",1))," · Elite" if target.big else ""]
		target_frame.update_bar(target_frame.life,target.hp,enemy_max_hp(target),"Vida",Color("e56b66"))
	if portrait_target!=actor:
		portrait_target=actor
		var head:=actor.to_global(Vector3(0,1.78,0))
		var distance:=0.95*actor.scale.y
		var visual=target.get("visual")
		if not is_instance_valid(visual):
			for child in actor.get_children():
				if child is NPCVisual:
					visual=child
					break
		if is_instance_valid(visual):
			var sk: Skeleton3D=visual.skeleton
			var bone:=sk.find_bone("Head")
			if bone>=0: head=sk.to_global(sk.get_bone_global_pose(bone).origin)+Vector3.UP*0.10
		target_frame.capture(actor,head,distance,Vector3.BACK)

func update_hud():
	var maximum = max_health()
	player_frame.update_bar(life,hp,maximum,"Vida",Color("49c795"))
	player_frame.update_bar(mana,mp,100,resource_name(),resource_color())
	info.text = nick
	title.text = "%s · Nv. %d"%[CLASSES[selected_class],1+int(xp/100)]
	update_target_hud()
	quest.text = "Sentinelas     %d / 4\nCavaleiro dos Espinhos     %d / 1\nRunas equipadas     %d"%[kills,int(boss),gear]
	if boss and kills==4: notice.text = "Vitória! O Vale de Âmbar está livre.   •   F4   Novo herói"
	spell_bar.refresh(cd,mp,skill_state.running())

func _ready():
	get_window().title = "Mythoria | Vale de Âmbar"
	glove()
	add_child(cam)
	cam.current = true
	add_child(ui)
	studio_setup()
	world()
	load_mining()
	file.load("user://avatar.cfg")
	nick = file.get_value("heroi","nome",nick)
	race = maxi(0,RaceDB.order.find(file.get_value("heroi","race_id","dragonide")))
	sex = "F" if file.get_value("heroi","sex","M")=="F" else "M"
	dye = 1
	creation()




func pointer_over_items(pointer: Vector2) -> bool:
	for popup in [item_window,trade_bag,character_window,bag_window,admin_window]:
		if is_instance_valid(popup) and popup.visible and popup.get_global_rect().has_point(pointer):return true
	return false

func face_point(point: Vector3):
	var delta := point-hero.global_position
	if Vector2(delta.x,delta.z).length()>0.02:
		face=atan2(-delta.x,-delta.z)
		hero.rotation.y=face

func register_npc(station: Node3D,npc: Node3D,kind: String,marker_height: float):
	interaction_npcs.append({"station":station,"node":npc,"kind":kind})
	for child in npc.get_children():
		if child is NPCVisual:
			register_resident(npc,child,kind,0.0,true)
			break
	if marker_height>0:
		var marker := Label3D.new()
		marker.position.y=marker_height
		marker.font_size=96
		marker.pixel_size=0.005
		marker.outline_size=12
		marker.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		npc.add_child(marker)
		quest_markers.append({"marker":marker,"kind":kind})

func update_quest_markers():
	for entry in quest_markers:
		var marker: Label3D=entry.marker
		if not is_instance_valid(marker): continue
		var guard: bool=entry.kind=="guard"
		var stage: int=city_quest_stage if guard else supply_quest_stage
		var ready: bool=city_quest_kills>=5 if guard else int(mining_materials.get("copper_bar",0))>=3
		marker.visible=stage<2
		marker.text="?" if stage==1 and ready else "!"
		marker.modulate=Color("f9d35d") if stage==0 or ready else Color("919ba4")

func pointer_distance(pointer: Vector2,center: Vector3,radius: float) -> float:
	var origin := cam.project_ray_origin(pointer)
	var ray := cam.project_ray_normal(pointer)
	var along := (center-origin).dot(ray)
	if along<=0 or (origin+ray*along).distance_to(center)>radius: return INF
	# Do not interact through building walls.
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(origin,origin+ray*maxf(0,along-radius),2))
	if not hit.is_empty(): return INF
	return along

func actor_pointer_distance(pointer: Vector2,actor: Node3D) -> float:
	var scale_y:=maxf(0.75,actor.scale.y)
	var torso:=pointer_distance(pointer,actor.global_position+Vector3.UP*scale_y*0.9,0.76*scale_y)
	var head:=pointer_distance(pointer,actor.global_position+Vector3.UP*scale_y*1.55,0.45*scale_y)
	return minf(torso,head)

func pointer_action(pointer: Vector2) -> Dictionary:
	if menu or not is_instance_valid(hero): return {}
	var best := INF
	var result: Dictionary={}
	for entry in interaction_npcs:
		var n: Node3D=entry.node
		if not is_instance_valid(n) or not n.is_visible_in_tree(): continue
		var d:=actor_pointer_distance(pointer,n)
		if d<best:
			best=d
			result={"kind":"npc","entry":entry}
	for entry in residents:
		if entry.get("service",false): continue
		var n: Node3D=entry.node
		if not is_instance_valid(n) or not n.is_visible_in_tree(): continue
		var d:=actor_pointer_distance(pointer,n)
		if d<best:
			best=d
			result={"kind":"resident","entry":entry}
	for herb in herb_nodes:
		if clock<float(herb.ready_at) or hero.global_position.distance_to(herb.node.global_position)>45.0: continue
		var d := pointer_distance(pointer,herb.node.global_position+Vector3.UP*0.75,0.8)
		if d<best:
			best=d
			result={"kind":"herb","entry":herb}
	if is_instance_valid(mining_gallery):
		for deposit in mining_gallery.deposits:
			if int(deposit.remaining)<=0 or hero.global_position.distance_to(deposit.node.global_position)>2.8: continue
			var d := pointer_distance(pointer,deposit.node.global_position,0.65)
			if d<best:
				best=d
				result={"kind":"mine","entry":deposit}
	for m in mobs:
		if not is_instance_valid(m.node) or not m.node.is_visible_in_tree(): continue
		if m.hp>0:
			var d:=actor_pointer_distance(pointer,m.node)
			if d<best:
				best=d
				result={"kind":"attack","entry":m}
		elif m.has("loot") and (not m.loot.is_empty() or m.loot_gold>0):
			var d:=pointer_distance(pointer,m.node.global_position+Vector3.UP*0.35,1.1 if not m.big else 2.0)
			if d<best:
				best=d
				result={"kind":"loot","entry":m}
	return result

func world_cursor(pointer: Vector2) -> int:
	if pointer_over_items(pointer): return Input.CURSOR_ARROW
	var target := pointer_action(pointer)
	match target.get("kind",""):
		"npc","loot": return Input.CURSOR_CAN_DROP
		"herb": return Input.CURSOR_HELP
		"mine": return Input.CURSOR_MOVE
		"attack": return Input.CURSOR_CROSS
		"resident": return Input.CURSOR_POINTING_HAND
	return Input.CURSOR_ARROW

func select_pointer(pointer: Vector2) -> bool:
	var picked:=pointer_action(pointer)
	match picked.get("kind",""):
		"attack": select_mob(picked.entry,false)
		"npc","resident": select_npc(picked.entry)
		"": clear_selection()
		_: return false
	return true

func interact_pointer(pointer: Vector2) -> bool:
	var target := pointer_action(pointer)
	match target.get("kind",""):
		"attack": select_mob(target.entry,true)
		"npc":
			select_npc(target.entry)
			if hero.global_position.distance_to(target.entry.station.global_position)<=4.0:
				open_npc_dialog(target.entry)
			else: notice.text="Aproxime-se para conversar"
		"resident": select_npc(target.entry)
		"loot": open_corpse_loot(target.entry)
		"herb","mine": start_gather(target.kind,target.entry)
		_: return false
	return true

func quest_symbol(stage: int,ready: bool) -> String:
	return "!" if stage==0 else ("?" if stage==1 and ready else ("!" if stage==1 else "✓"))

func open_npc_dialog(entry: Dictionary):
	cancel_gather()
	_cancel_cast()
	close_items()
	release_mouse()
	combat_target=null
	auto_run=false
	velocity=Vector3.ZERO
	item_mode="dialog"
	item_window=box(395,180,490,294)
	var heading := Label.new()
	var kind: String=entry.kind
	heading.text={"forge":"Ferreiro de Âmbar","merchant":"Mercador de Âmbar","guard":"Capitão de Âmbar"}[kind]
	heading.position=Vector2(22,15)
	heading.add_theme_font_size_override("font_size",24)
	item_window.add_child(heading)
	item_button(item_window,"×",Vector2(440,10),Vector2(34,33),close_items)
	var greeting := Label.new()
	greeting.text="O que posso fazer por você?"
	greeting.position=Vector2(22,56)
	item_window.add_child(greeting)
	match kind:
		"forge":
			forge_station=entry.station
			item_button(item_window,"Ferraria · Comprar e vender armas",Vector2(20,98),Vector2(450,46),func(): open_trade("forge"))
			item_button(item_window,"Fabricar e fundir",Vector2(20,150),Vector2(450,46),open_forge)
			item_button(item_window,quest_symbol(supply_quest_stage,int(mining_materials.get("copper_bar",0))>=3)+"  Suprimentos para Âmbar",Vector2(20,202),Vector2(450,46),open_supply_quest,GOLD)
		"merchant":
			merchant_station=entry.station
			item_button(item_window,"Comprar e vender",Vector2(20,98),Vector2(450,46),open_merchant)
			item_button(item_window,"Alquimia · Preparar poção",Vector2(20,150),Vector2(450,46),brew_potion)
		"guard":
			item_button(item_window,quest_symbol(city_quest_stage,city_quest_kills>=5)+"  Patrulha de Âmbar",Vector2(20,98),Vector2(450,46),interact_city_quest,GOLD)

func inventory_right_click(index: int,material: String):
	if is_trade_open():
		if material.is_empty(): merchant_sell(index)
		else: sell_material(material)
	elif material.is_empty(): use_item(index)

func sell_material(key: String):
	if not is_trade_open() or not trade_near() or int(mining_materials.get(key,0))<=0: return
	mining_materials[key]-=1
	coins+=3 if key.ends_with("_bar") else 1
	save_mining()
	refresh_bags()
	open_trade(active_trade)

func inventory_drop(index: int,material: String,pointer: Vector2):
	if not is_instance_valid(player_window("bag")):return
	if is_trade_open() and item_window.get_global_rect().has_point(pointer):
		inventory_right_click(index,material)
		return
	if pointer_over_items(pointer): return
	if material.is_empty() and (index<0 or index>=bag_items.size()): return
	if not material.is_empty() and int(mining_materials.get(material,0))<=0: return
	var expected: Dictionary={} if not material.is_empty() else bag_items[index].duplicate(true)
	if is_instance_valid(discard_dialog): return
	var dialog := ConfirmationDialog.new()
	discard_dialog=dialog
	dialog.title="Descartar item"
	dialog.dialog_text="Descartar 1 × "+(Backpack.RESOURCES.get(material,material) if not material.is_empty() else str(expected.name))+"?"
	dialog.ok_button_text="Descartar"
	dialog.cancel_button_text="Cancelar"
	ui.add_child(dialog)
	dialog.confirmed.connect(func():
		if material.is_empty():
			if index<bag_items.size() and bag_items[index]==expected: bag_items.remove_at(index)
		elif int(mining_materials.get(material,0))>0:
			mining_materials[material]-=1
			save_mining()
		refresh_bags()
		if is_trade_open(): open_trade(active_trade)
		elif is_instance_valid(bag_window):show_items("bag")
		dialog.queue_free())
	dialog.canceled.connect(dialog.queue_free)
	dialog.popup_centered(Vector2i(320,120))


func mob_at(pointer: Vector2):
	if menu or not is_instance_valid(cam):
		return null
	var origin := cam.project_ray_origin(pointer)
	var ray := cam.project_ray_normal(pointer)
	var best = null
	var nearest := INF
	for m in mobs:
		if m.hp <= 0 or not is_instance_valid(m.node): continue
		var center: Vector3 = m.node.global_position + Vector3.UP * (m.node.scale.y*0.95 if m.big else 0.9)
		var along := (center-origin).dot(ray)
		if along <= 0.0 or along >= nearest: continue
		if (origin+ray*along).distance_to(center) < (m.node.scale.y*0.85 if m.big else 0.85):
			best = m
			nearest = along
	return best

# Manual corpse loot. Uncollected items remain on the creature.
func corpse_at(pointer: Vector2):
	if menu or not is_instance_valid(cam): return null
	var origin := cam.project_ray_origin(pointer)
	var ray := cam.project_ray_normal(pointer)
	var best = null
	var nearest := INF
	for m in mobs:
		if m.hp > 0 or not m.has("loot") or not is_instance_valid(m.node): continue
		if m.loot.is_empty() and m.loot_gold <= 0: continue
		var center: Vector3 = m.node.global_position + Vector3(0,0.35,0)
		var along := (center-origin).dot(ray)
		if along > 0 and along < nearest and (origin+ray*along).distance_to(center) < (2.5 if m.big else 1.4):
			best = m
			nearest = along
	return best

func open_corpse_loot(m):
	if m.hp>0 or hero.position.distance_to(m.node.position)>3.5:
		notice.text = "Aproxime-se para recolher os espólios"
		return
	if m.loot.is_empty() and m.loot_gold<=0: return
	var same: bool = loot_source==m
	if not same:
		close_items()
		cancel_gather()
		_cancel_cast()
		stop_social()
		release_mouse()
		combat_target=null
		auto_run=false
		velocity=Vector3.ZERO
		face_point(m.node.global_position)
		hero.play(&"shared/Bend and pick up",0.0,1.0)
		if hero.current==&"shared/Bend and pick up":
			loot_hold_time=hero.loot_reach_phase()
		loot_source=m
	elif is_instance_valid(item_window):
		item_window.hide()
		item_window.queue_free()
	item_mode="loot"
	item_window=box(420,190,320,238)
	var header := Label.new()
	header.text="Espólios"
	header.position=Vector2(18,13)
	header.add_theme_font_size_override("font_size",22)
	item_window.add_child(header)
	item_button(item_window,"×",Vector2(270,8),Vector2(36,34),close_items)
	var scroll := ScrollContainer.new()
	scroll.position=Vector2(18,57)
	scroll.size=Vector2(284,110)
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	item_window.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns=4
	grid.add_theme_constant_override("h_separation",8)
	grid.add_theme_constant_override("v_separation",8)
	scroll.add_child(grid)
	for i in range(m.loot.size()):
		var item: Dictionary=m.loot[i]
		var b := Button.new()
		b.custom_minimum_size=Vector2(58,48)
		b.icon=ItemIcons.for_item(item,self)
		b.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
		b.add_theme_constant_override("icon_max_width",39)
		b.tooltip_text=item.name+" · "+RARITY_NAMES[item.rarity]
		var tile := StyleBoxFlat.new()
		tile.bg_color=Color("1f2d3b")
		tile.border_color=Color(RARITY_COLORS[item.rarity]).darkened(0.24)
		tile.set_border_width_all(1)
		tile.set_corner_radius_all(8)
		b.add_theme_stylebox_override("normal",tile)
		var hover := tile.duplicate() as StyleBoxFlat
		hover.bg_color=Color("344555")
		b.add_theme_stylebox_override("hover",hover)
		b.mouse_default_cursor_shape=Control.CURSOR_CAN_DROP
		b.button_mask=MOUSE_BUTTON_MASK_LEFT|MOUSE_BUTTON_MASK_RIGHT
		b.pressed.connect(take_corpse_item.bind(m,i))
		grid.add_child(b)
	if m.loot_gold>0:
		var b := Button.new()
		b.custom_minimum_size=Vector2(58,48)
		b.icon=ItemIcons.icon("gold")
		b.text=str(m.loot_gold)
		b.tooltip_text="%d gold"%m.loot_gold
		b.add_theme_constant_override("icon_max_width",22)
		b.button_mask=MOUSE_BUTTON_MASK_LEFT|MOUSE_BUTTON_MASK_RIGHT
		b.pressed.connect(take_corpse_gold.bind(m))
		grid.add_child(b)
	item_button(item_window,"Recolher tudo",Vector2(18,185),Vector2(284,36),take_corpse_all.bind(m))

func take_corpse_item(m,index: int):
	if index >= m.loot.size(): return
	if not bag_has_space(m.loot[index]):
		notice.text = "Bolsa cheia · item preservado"
		return
	bag_items.append(m.loot.pop_at(index))
	finish_corpse_loot(m)

func take_corpse_gold(m):
	coins += m.loot_gold
	m.loot_gold = 0
	finish_corpse_loot(m)

func take_corpse_all(m):
	for i in range(m.loot.size()-1,-1,-1):
		if bag_has_space(m.loot[i]): bag_items.append(m.loot.pop_at(i))
	coins += m.loot_gold
	m.loot_gold = 0
	finish_corpse_loot(m)

func enemy_max_hp(m) -> int:
	return int(m.get("max_hp",240 if m.big else 60+12*maxi(0,int(m.get("level",1))-1)))

func reset_enemy(m):
	if is_instance_valid(m.get("loot_marker")):
		m.loot_marker.queue_free()
	for key in ["loot","loot_gold","loot_marker","respawn_at","fear","root","slow","poison","bleed","burn","poison_tick","control_name","aggro","returning","routine","routine_goal","routine_left","blocked_return","phase","special","move"]:
		m.erase(key)
	m.hp = enemy_max_hp(m)
	m.node.position = m.home
	m.node.rotation.x = 0.0
	m.node.show()
	m.label.hide()
	m.wait = 0.65
	m.stun = 0.0
	m.action_wait=0.0
	if is_instance_valid(m.get("visual")):
		m.visual.animation_player.active = true
		m.visual.play_clip("Idle",0.0,true)

func finish_corpse_loot(m):
	refresh_bags()
	if m.loot.is_empty() and m.loot_gold == 0:
		if is_instance_valid(m.get("loot_marker")): m.loot_marker.queue_free()
		m.node.hide()
		close_items()
		notice.text = "Espólios recolhidos"
	else:
		open_corpse_loot(m)

# Articulated procedural humanoid silhouette, without external assets.
func build_sentinel(a: Node3D):
	var skin := "746d65"
	var armor := "41464e"
	var trim := "82715a"
	var cloth := "49353b"
	oval(a,0,1.02,0,0.65,0.42,0.43,cloth)
	oval(a,0,1.35,0,0.91,0.68,0.49,armor)
	oval(a,0,1.12,0.22,0.64,0.16,0.10,trim)
	oval(a,0,1.78,0.03,0.43,0.53,0.40,skin)
	oval(a,0,1.95,-0.035,0.48,0.29,0.45,armor)
	oval(a,0,1.73,0.20,0.23,0.12,0.13,skin)
	for side in [-1,1]:
		oval(a,side*0.105,1.82,0.218,0.08,0.045,0.035,"ff743e")
		var shoulder = pivot(a,Vector3(side*0.48,1.53,0))
		shoulder.rotation.z = side*0.16
		oval(shoulder,0,0,0,0.43,0.33,0.46,armor)
		oval(shoulder,0,-0.23,0,0.25,0.44,0.27,skin)
		var elbow = pivot(shoulder,Vector3(0,-0.43,0))
		oval(elbow,0,-0.16,0.02,0.24,0.35,0.26,armor)
		oval(elbow,0,-0.37,0.03,0.23,0.22,0.22,skin)
		var hip = pivot(a,Vector3(side*0.22,0.95,0))
		oval(hip,0,-0.22,0,0.33,0.49,0.34,cloth)
		var knee = pivot(hip,Vector3(0,-0.43,0))
		oval(knee,0,0,0.08,0.31,0.25,0.28,armor)
		oval(knee,0,-0.22,0,0.27,0.44,0.30,armor)
		oval(knee,0,-0.43,0.12,0.32,0.18,0.47,armor)
		part(a,Vector3(side*0.24,1.39,0.255),Vector3(0.09,0.36,0.045),trim).rotation.z = side*0.35
		var horn = part(a,Vector3(side*0.22,2.05,-0.02),Vector3(0.15,0.39,0.16),trim,1)
		horn.rotation.z = -side*0.45
		if side == 1:
			part(elbow,Vector3(0,-0.40,0.17),Vector3(0.10,0.12,0.30),trim)
			part(elbow,Vector3(0,-0.40,0.40),Vector3(0.22,0.08,0.08),armor)
			part(elbow,Vector3(0,-0.40,0.75),Vector3(0.10,0.06,0.65),trim)

func _new_npc(parent: Node3D,kind: String) -> NPCVisual:
	if BossModel.exists(kind):
		var giant := BossModel.new()
		parent.add_child(giant)
		if giant.setup(kind): return giant
		giant.free()
		return null
	var source := {"orc":"races/Orc_Male.glb","orc-female":"races/Orc_Female.glb","barbarian":"races/Orc_Male.glb","imp":"monsters/Imp.glb","puglin":"monsters/Puglin.glb","elf-ranger":"races/Elf_Male.glb","elf-female":"races/Elf_Female.glb"}
	var alias := {"hooded-rogue":"hooded-ranger","skeleton-minion":"skeleton-warrior","skeleton-rogue":"skeleton-warrior"}
	var path := "res://assets/npcs/"+str(alias.get(kind,kind))+"/model.glb"
	if kind=="thorn-knight": path="res://assets/new_world/boss_b.glb"
	elif kind=="iron-colossus": path="res://assets/new_world/boss_a.glb"
	if source.has(kind) and FileAccess.file_exists(ExpansionAssets.ROOT+source[kind]):
		path=ExpansionAssets.ROOT+source[kind]
	if not FileAccess.file_exists(path): return null
	var visual := NPCVisual.new()
	parent.add_child(visual)
	if not visual.setup(path):
		visual.free()
		return null
	return visual

