extends Node3D
## Chao vivo da floresta: calcada nas estradas, plantas, seixos, borboletas e
## folhas. Monta blocos em volta do heroi e solta os distantes, um por quadro.
const Shapes:=preload("res://scripts/maps/ground_shapes.gd")
const FOLIAGE:=preload("res://scripts/maps/foliage.gdshader")
const STONE:=preload("res://scripts/maps/stone.gdshader")
const BUTTERFLY:=preload("res://scripts/maps/butterfly.gdshader")
const CHUNK:=16.0
const LOD:=19.0
const RANGE:=3
const KEEP:=4
const PETALS:=[Color("f4f1ff"),Color("ffd24a"),Color("e4589a"),Color("7d8cf5"),Color("ff8a4c")]
const WINGS:=[Color("ff9a2e"),Color("4aa8ff"),Color("ffe25a"),Color("e46bd0"),Color("7ee08a")]
var height:Callable
var water:Callable
var chunks:Dictionary={}
var kinds:Array[Dictionary]=[]
var stone_cells:Dictionary={}
var road_cells:Dictionary={}
var flyers:Array[Dictionary]=[]
var swarm:MultiMeshInstance3D
var leaves:CPUParticles3D
var pollen:CPUParticles3D
var clock:=0.0
var quality:=1.0

func setup(parent:Node3D,height_at:Callable,water_depth:Callable,routes:Array)->void:
	name="Scenery";parent.add_child(self)
	height=height_at;water=water_depth
	for route in routes:_pave(route[0],route[1])
	_kind([Shapes.tuft(0,26,0.34,0.30,0.017),Shapes.tuft(1,22,0.46,0.27,0.018)],_green("33501a","a9c04a",0.11),6.5,"grass",[Shapes.tuft(0,9,0.36,0.32,0.046,true),Shapes.tuft(1,8,0.46,0.30,0.048,true)])
	_kind([Shapes.tuft(2,18,0.62,0.22,0.020)],_green("3a4d1c","c9c05c",0.17),0.55,"tall")
	_kind([Shapes.fern(0),Shapes.fern(1)],_green("2a4d20","84b24a",0.05),0.20,"shade")
	_kind([Shapes.flower(0,5,0.34),Shapes.flower(1,7,0.28)],_green("24421a","6f9c3c",0.09),0.75,"flower")
	_kind([Shapes.mushroom()],_plain("c2563a","efe2c4"),0.05,"shade")
	_kind([Shapes.cobble(20,true),Shapes.cobble(21,true)],_rock(),0.34,"pebble")
	_fly();_air()

func _green(low:String,high:String,sway:float)->ShaderMaterial:
	var mat:=ShaderMaterial.new();mat.shader=FOLIAGE
	mat.set_shader_parameter("low",Color(low));mat.set_shader_parameter("high",Color(high));mat.set_shader_parameter("sway",sway)
	return mat
func _plain(low:String,high:String)->ShaderMaterial:return _green(low,high,0.0)
func _rock()->ShaderMaterial:
	var mat:=ShaderMaterial.new();mat.shader=STONE
	for path in ["res://env models/rocks/texture/rock 2 base.jpg","res://terrain mat/ground text/path-packed_albedo_height.png"]:
		if ResourceLoader.exists(path):mat.set_shader_parameter("rock",load(path));break
	return mat
func _kind(meshes:Array,mat:Material,density:float,rule:String,far:Array=[])->void:
	for mesh in meshes+far:mesh.surface_set_material(0,mat)
	kinds.append({"meshes":meshes,"density":density/meshes.size(),"rule":rule,"far":far})

## Pedras em fiadas desencontradas ao longo da estrada; a borda se desfaz na terra.
func _pave(route:PackedVector2Array,width:float)->void:
	if route.size()<2:return
	var rng:=RandomNumberGenerator.new();rng.seed=int(route[0].x*31+route[-1].y*17)
	var step:=0.43;var travelled:=0.0;var row:=0
	for i in route.size()-1:
		var a:=route[i];var b:=route[i+1];var length:=a.distance_to(b)
		if length<0.01:continue
		var ahead:=(b-a)/length;var before:=(a-route[i-1]).normalized() if i>0 else ahead;var after:=(route[i+2]-b).normalized() if i+2<route.size() else ahead
		while travelled<length:
			var t:=travelled/length
			var dir:=(before.lerp(ahead,0.5+t) if t<0.5 else ahead.lerp(after,t-0.5)).normalized()
			var side:=Vector2(-dir.y,dir.x);var center:=a.lerp(b,t);var n:=int(width/0.46)
			_mark(center,width*0.5+0.35)
			for k in n:
				var u:=(k+0.5+(0.5 if row%2 else 0.0))/n*2.0-1.0
				var edge:=absf(u)
				if edge>1.05 or (edge>0.88 and rng.randf()<(edge-0.80)*1.8):continue
				var p:=center+side*u*width*0.5+Vector2(rng.randf_range(-0.05,0.05),rng.randf_range(-0.05,0.05))
				var cell:=Vector2i((p/CHUNK).floor())
				if not stone_cells.has(cell):stone_cells[cell]=[]
				stone_cells[cell].append([p,atan2(dir.x,dir.y)+rng.randf_range(-0.10,0.10)+(PI if rng.randf()<0.5 else 0.0),rng.randf_range(0.88,1.06)*(1.0-0.16*edge),rng.randi()%5,rng.randf(),rng.randf()])
				# Pedrinhas nos encontros: fecham o vao e escondem a terra.
				for extra in 2:
					var gap:=p+dir*step*(0.5 if extra else 0.0)+side*(0.23 if extra==0 else rng.randf_range(-0.12,0.12))
					stone_cells[cell].append([gap,rng.randf()*TAU,rng.randf_range(0.46,0.60)*(1.0-0.12*edge),rng.randi()%5,rng.randf()*0.7,rng.randf(),-0.035])
			travelled+=step;row+=1
		travelled-=length

func _mark(p:Vector2,radius:float)->void:
	var r:=ceili(radius)
	for x in range(-r,r+1):
		for y in range(-r,r+1):
			var c:=Vector2i(roundi(p.x)+x,roundi(p.y)+y);var d:=Vector2(c).distance_to(p)
			if d<=radius+0.5:road_cells[c]=minf(float(road_cells.get(c,99.0)),d/radius)
## Area construida: nada nasce dentro dela.
func block(center:Vector2,size:Vector2,yaw:=0.0)->void:
	var r:=ceili(size.length()*0.5)
	for x in range(-r,r+1):
		for y in range(-r,r+1):
			var c:=Vector2i(roundi(center.x)+x,roundi(center.y)+y);var q:=(Vector2(c)-center).rotated(yaw)
			if absf(q.x)<=size.x*0.5+0.4 and absf(q.y)<=size.y*0.5+0.4:road_cells[c]=0.0
func on_road(p:Vector2)->bool:return float(road_cells.get(Vector2i(p.round()),99.0))<0.95

func tick(dt:float,hero:Vector3)->void:
	clock+=dt
	RenderingServer.global_shader_parameter_set(&"scenery_hero",Vector4(hero.x,hero.y,hero.z,0))
	var home:=Vector2i((Vector2(hero.x,hero.z)/CHUNK).floor())
	var best:=Vector2i.ZERO;var distance:=INF
	for x in range(-RANGE,RANGE+1):
		for z in range(-RANGE,RANGE+1):
			var c:=home+Vector2i(x,z);var d:=Vector2(x,z).length()
			if d<=RANGE+0.3 and not chunks.has(c) and d<distance:best=c;distance=d
	if distance<INF:chunks[best]=_build(best)
	for c in chunks.keys():
		if Vector2(c-home).length()>KEEP+0.5:
			chunks[c].queue_free();chunks.erase(c)
	_move_flyers(dt,hero)
	if leaves:leaves.position=hero+Vector3(0,6.5,0);pollen.position=hero+Vector3(0,1.6,0)

func _build(cell:Vector2i)->Node3D:
	var node:=Node3D.new();add_child(node)
	var rng:=RandomNumberGenerator.new();rng.seed=hash(cell)
	var origin:=Vector2(cell)*CHUNK
	node.position=Vector3(origin.x,0,origin.y)
	for kind in kinds:
		for m in kind.meshes.size():
			var mesh:Mesh=kind.meshes[m]
			var list:Array=[];var custom:Array=[]
			for i in int(CHUNK*CHUNK*float(kind.density)*quality):
				var p:=origin+Vector2(rng.randf(),rng.randf())*CHUNK
				var roll:=rng.randf();var turn:=rng.randf()*TAU;var size:=rng.randf_range(0.75,1.25);var pick:=rng.randi()
				if not _allowed(p,str(kind.rule),roll):continue
				var y:float=height.call(p.x,p.y)
				if not is_finite(y):continue
				var up:=_normal(p,y)
				if up.y<0.80:continue
				if kind.rule=="pebble":size*=lerpf(0.16,0.55,roll*roll);y-=0.02
				var basis:=Basis(Quaternion(Vector3.UP,up.lerp(Vector3.UP,0.35).normalized()))*Basis(Vector3.UP,turn)
				list.append(Transform3D(basis.scaled(Vector3.ONE*size),Vector3(p.x-origin.x,y-0.02,p.y-origin.y)))
				# Canteiros: a cor da flor muda devagar pelo mapa.
				var tone:Color=PETALS[int(absf(sin(p.x*0.09)+cos(p.y*0.07)+roll*0.35)*2.3)%PETALS.size()]
				custom.append(Color(roll if kind.rule!="pebble" else float(pick%100)/100.0,tone.r,tone.g,tone.b))
			if kind.far.is_empty():_place(node,mesh,list,custom,false)
			else:
				_place(node,mesh,list,custom,false,0.0,LOD)
				_place(node,kind.far[m],list,custom,false,LOD,0.0)
	var stones:Array=[[],[],[],[],[]];var tones:Array=[[],[],[],[],[]]
	for s in stone_cells.get(cell,[]):
		var y:float=height.call(s[0].x,s[0].y)
		if not is_finite(y) or float(water.call(s[0]))>0.0:continue
		var up:=_normal(s[0],y)
		if up.y<0.74:continue
		stones[s[3]].append(Transform3D((Basis(Quaternion(Vector3.UP,up))*Basis(Vector3.UP,s[1])).scaled(Vector3(0.66,0.85,0.62)*s[2]),Vector3(s[0].x-origin.x,y-0.012+(float(s[6]) if s.size()>6 else 0.0),s[0].y-origin.y)))
		tones[s[3]].append(Color(s[4],s[5],0,0))
	for i in 5:_place(node,_cobbles()[i],stones[i],tones[i],false)
	return node

static var cobble_meshes:Array=[]
func _cobbles()->Array:
	if cobble_meshes.is_empty():
		var mat:=_rock()
		for i in 5:
			var mesh:=Shapes.cobble(i);mesh.surface_set_material(0,mat);cobble_meshes.append(mesh)
	return cobble_meshes

func _place(node:Node3D,mesh:Mesh,list:Array,custom:Array,shadow:bool,from:=0.0,to:=0.0)->void:
	if list.is_empty():return
	var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.use_custom_data=true;mm.mesh=mesh;mm.instance_count=list.size()
	for i in list.size():mm.set_instance_transform(i,list[i]);mm.set_instance_custom_data(i,custom[i])
	var n:=MultiMeshInstance3D.new();n.multimesh=mm;n.visibility_range_begin=from;n.visibility_range_end=to
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(n)

func _normal(p:Vector2,y:float)->Vector3:
	var a:float=height.call(p.x+0.4,p.y);var b:float=height.call(p.x,p.y+0.4)
	if not is_finite(a) or not is_finite(b):return Vector3.UP
	return Vector3(y-a,0.4,y-b).normalized()

func _allowed(p:Vector2,rule:String,roll:float)->bool:
	if float(water.call(p))>0.0:return false
	var road:=float(road_cells.get(Vector2i(p.round()),99.0))
	# Manchas largas alternam clareira, mato e flores.
	var patch:=sin(p.x*0.13+1.7)*cos(p.y*0.11)+0.5*sin(p.x*0.31-p.y*0.27)
	match rule:
		"grass":return road>1.0 and roll<0.70+patch*0.40
		"tall":return road>1.2 and patch>0.05 and roll<0.8
		"flower":return road>1.0 and patch>-0.25 and roll<0.30+maxf(0.0,patch)*0.55
		"shade":return road>1.2 and patch<0.15 and roll<0.65
		"pebble":return road>0.75 and (road<1.7 or roll<0.32)
	return true

func _fly()->void:
	var quad:=PlaneMesh.new();quad.size=Vector2(0.17,0.15);quad.subdivide_width=1
	var mat:=ShaderMaterial.new();mat.shader=BUTTERFLY;quad.material=mat
	var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.use_custom_data=true;mm.mesh=quad;mm.instance_count=16
	swarm=MultiMeshInstance3D.new();swarm.name="Butterflies";swarm.multimesh=mm;swarm.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	swarm.custom_aabb=AABB(Vector3(-2000,-200,-2000),Vector3(4000,600,4000));add_child(swarm)
	for i in 16:
		var c:Color=WINGS[i%WINGS.size()];mm.set_instance_custom_data(i,Color(c.r,c.g,c.b,randf()))
		flyers.append({"at":Vector3.INF,"goal":Vector3.ZERO,"left":0.0,"speed":randf_range(0.8,1.7),"phase":randf()*TAU})

func _move_flyers(dt:float,hero:Vector3)->void:
	for i in flyers.size():
		var f:=flyers[i]
		if not f.at.is_finite() or f.at.distance_to(hero)>24.0:
			var a:=randf()*TAU;var q:=hero+Vector3(cos(a),0,sin(a))*randf_range(4.0,15.0);var y:float=height.call(q.x,q.z)
			f.at=Vector3(q.x,(y if is_finite(y) else hero.y)+randf_range(0.5,1.6),q.z);f.left=0.0
		f.left-=dt
		if f.left<=0.0:
			var a:=randf()*TAU;var q:Vector3=f.at+Vector3(cos(a),0,sin(a))*randf_range(1.0,4.0);var y:float=height.call(q.x,q.z)
			f.goal=Vector3(q.x,(y if is_finite(y) else hero.y)+randf_range(0.35,1.9),q.z);f.left=randf_range(1.2,3.2)
		var before:Vector3=f.at
		f.at=f.at.move_toward(f.goal,dt*float(f.speed))+Vector3.UP*sin(clock*6.0+float(f.phase))*dt*0.55
		var way:Vector3=(f.at-before)*Vector3(1,0,1)
		var yaw:=atan2(way.x,way.z) if way.length_squared()>0.0000001 else 0.0
		f["yaw"]=lerp_angle(float(f.get("yaw",yaw)),yaw,1.0-exp(-dt*5.0))
		swarm.multimesh.set_instance_transform(i,Transform3D(Basis(Vector3.UP,float(f.yaw)+PI)*Basis(Vector3.RIGHT,0.25),f.at))

func _air()->void:
	var leaf:=QuadMesh.new();leaf.size=Vector2(0.075,0.05)
	var lm:=StandardMaterial3D.new();lm.cull_mode=BaseMaterial3D.CULL_DISABLED;lm.vertex_color_use_as_albedo=true;lm.roughness=1.0;leaf.material=lm
	leaves=_drift(leaf,34,7.0,Vector3(15,2.5,15),Vector3(0.5,-0.55,0.25));leaves.angular_velocity_min=-160;leaves.angular_velocity_max=190
	leaves.particle_flag_rotate_y=true
	var ramp:=Gradient.new();ramp.set_color(0,Color("c9a23a"));ramp.set_color(1,Color("7d9440"));ramp.add_point(0.5,Color("d9742e"));leaves.color_initial_ramp=ramp
	var dot:=QuadMesh.new();dot.size=Vector2.ONE*0.028
	var pm:=StandardMaterial3D.new();pm.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;pm.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;pm.billboard_mode=BaseMaterial3D.BILLBOARD_PARTICLES;pm.vertex_color_use_as_albedo=true
	var soft:=GradientTexture2D.new();soft.fill=GradientTexture2D.FILL_RADIAL;soft.fill_from=Vector2(0.5,0.5);soft.fill_to=Vector2(1,0.5);soft.width=32;soft.height=32
	var sg:=Gradient.new();sg.set_color(0,Color.WHITE);sg.set_color(1,Color(1,1,1,0));soft.gradient=sg;pm.albedo_texture=soft;dot.material=pm
	pollen=_drift(dot,60,6.0,Vector3(11,2.2,11),Vector3(0.10,0.05,0.06))
	var glow:=Gradient.new();glow.set_color(0,Color(1.0,0.93,0.66,0.0));glow.set_color(1,Color(1.0,0.93,0.66,0.0));glow.add_point(0.5,Color(1.0,0.95,0.72,0.75));pollen.color_ramp=glow

func _drift(mesh:Mesh,amount:int,life:float,box:Vector3,wind:Vector3)->CPUParticles3D:
	var p:=CPUParticles3D.new();p.amount=amount;p.lifetime=life;p.preprocess=life;p.local_coords=false;p.mesh=mesh
	p.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX;p.emission_box_extents=box;p.gravity=Vector3.ZERO
	p.direction=wind.normalized();p.spread=32.0;p.initial_velocity_min=wind.length()*0.6;p.initial_velocity_max=wind.length()*1.4
	p.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(p)
	return p

## Luz da floresta: sol dourado, sombra fria, pouca nevoa e cor mais viva.
static func atmosphere(env:Environment,sun:DirectionalLight3D)->void:
	env.tonemap_mode=Environment.TONE_MAPPER_AGX
	env.tonemap_exposure=1.12
	env.adjustment_enabled=true;env.adjustment_contrast=1.08;env.adjustment_saturation=1.22
	env.glow_enabled=true;env.glow_intensity=0.35;env.glow_bloom=0.04;env.glow_hdr_threshold=1.05
	env.ssao_enabled=true;env.ssao_radius=0.9;env.ssao_intensity=1.8
	env.fog_sun_scatter=0.18;env.fog_aerial_perspective=0.35
	var sky:=env.sky.sky_material as ProceduralSkyMaterial
	if sky:
		sky.sky_top_color=Color("2f74c9");sky.sky_horizon_color=Color("cfe3ee");sky.ground_horizon_color=Color("b9c8bd");sky.sky_curve=0.10
	sun.light_color=Color("ffe2ad");sun.rotation_degrees=Vector3(-39,-48,0)
	sun.shadow_blur=1.3;sun.shadow_normal_bias=1.4;sun.directional_shadow_max_distance=80
