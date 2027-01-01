extends Node3D
## Escudo magico em volta do corpo: casca, pecas que orbitam e faixa de energia.
## Acende quando segura um golpe e se parte quando acaba.
const Sigil:=preload("res://scripts/effects/sigil.gd")
const CombatFX:=preload("res://scripts/effects/combat_fx.gd")
const LOOK:={
	"shield_ice":[Sigil.ICE,"cristais"],"shield_fire":[Sigil.FIRE,"chamas"],"shield_arcane":[Sigil.ARCANE,"runas"],"shield_celestial":[Sigil.HOLY,"asas"],
	"shield_holy":[Sigil.HOLY,"broqueis"],"shield_rage":[Sigil.RAGE,"chamas"],"shield_demon":[Sigil.SHADOW,"espinhos"],"shield_bark":[Sigil.NATURE,"folhas"],"shield_beast":[Sigil.NATURE,"chamas"],"shield_shadow":[Sigil.SHADOW,"chamas"]}
var shell:ShaderMaterial
var mats:Array[ShaderMaterial]=[]
var orbit:Node3D
var ring:MeshInstance3D
var tint:=Color.WHITE
var tall:=1.8
var age:=0.0
var closing:=false

func setup(game,key:String,color:Color,height:float)->void:
	name="EscudoMagico";tall=height;tint=color;var look:Array=LOOK.get(key,[Sigil.ARCANE,"runas"]);var style:int=look[0]
	var ball:=SphereMesh.new();ball.radius=0.5;ball.height=1.0;ball.radial_segments=36;ball.rings=18;var node:=_mesh(ball,self);node.scale=Vector3(tall*0.92,tall*1.24,tall*0.92);node.position.y=tall*0.53
	shell=ShaderMaterial.new();shell.shader=preload("res://scripts/effects/ward_shell.gdshader");shell.set_shader_parameter("tint",color);shell.set_shader_parameter("style",style);node.material_override=shell
	ring=_mesh(QuadMesh.new(),self);(ring.mesh as QuadMesh).size=Vector2.ONE*tall*1.35;ring.rotation.x=-PI/2;ring.position.y=0.09;ring.material_override=Sigil.material(color,style);mats.append(ring.material_override)
	orbit=Node3D.new();add_child(orbit)
	match look[1]:
		"chamas":_band(color,tall*0.50,tall*1.05,0)
		"asas":_wings(color)
		"cristais":_ring_of(_plate(0.17,0.44,0.035),5,tall*0.50,_stone(color,2),0.55)
		"broqueis":_ring_of(_kite(),4,tall*0.50,_gold(color),0.55);_band(color,tall*0.44,tall*0.4,2)
		"espinhos":_ring_of(_plate(0.10,0.62,0.07),7,tall*0.46,_stone(color,5),0.48);_band(color,tall*0.46,tall*0.55,0)
		"folhas":_ring_of(_plate(0.15,0.52,0.05),6,tall*0.46,_stone(color,4),0.45)
		_:
			for i in 3:
				var hoop:=_mesh(QuadMesh.new(),orbit);(hoop.mesh as QuadMesh).size=Vector2.ONE*tall*(1.15-i*0.08);hoop.position.y=tall*0.53;hoop.rotation=Vector3(-PI/2+[0.0,1.05,-1.05][i],0,0);hoop.material_override=_hoop(color);mats.append(hoop.material_override)
	scale=Vector3.ONE*0.2
	var tw:=create_tween();tw.tween_property(self,"scale",Vector3.ONE,0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT);_glow(1.0,0.7)
	var lamp:=OmniLight3D.new();lamp.light_color=color;lamp.light_energy=0.7;lamp.omni_range=4.0;lamp.position.y=tall*0.6;add_child(lamp);game.add_child(self)

func _mesh(mesh:Mesh,parent:Node3D)->MeshInstance3D:
	var n:=MeshInstance3D.new();n.mesh=mesh;n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;parent.add_child(n);return n
func _stone(color:Color,style:int)->ShaderMaterial:
	var m:=ShaderMaterial.new();m.shader=preload("res://scripts/effects/spike.gdshader");m.set_shader_parameter("tint",color);m.set_shader_parameter("style",style);m.set_shader_parameter("rise",9.0);return m
func _gold(color:Color)->StandardMaterial3D:
	var m:=StandardMaterial3D.new();m.albedo_color=Color.WHITE;m.vertex_color_use_as_albedo=true;m.metallic=0.85;m.roughness=0.28;m.emission_enabled=true;m.emission=color;m.emission_energy_multiplier=0.16;return m
func _hoop(color:Color)->ShaderMaterial:
	var m:=ShaderMaterial.new();m.shader=preload("res://scripts/effects/ward_hoop.gdshader");m.set_shader_parameter("tint",color);return m

## Lasca facetada, com a ponta para cima.
static func _plate(wide:float,high:float,deep:float)->ArrayMesh:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);st.set_smooth_group(-1);var top:=Vector3(0,high,0);var low:=Vector3(0,0,0);var mid:=[Vector3(-wide*0.5,high*0.42,0),Vector3(0,high*0.36,deep),Vector3(wide*0.5,high*0.42,0),Vector3(0,high*0.36,-deep)]
	for i in 4:
		var a:Vector3=mid[i];var b:Vector3=mid[(i+1)%4]
		for v in [top,b,a,low,a,b]:st.set_uv(Vector2(i*0.25,v.y));st.add_vertex(v)
	st.generate_normals();return st.commit()

## Broquel pequeno: borda grossa, miolo abaulado e cruz em relevo.
static func _kite()->ArrayMesh:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);st.set_smooth_group(-1);var edge:Array=[]
	for p in [[-0.17,0.44],[0.0,0.50],[0.17,0.44],[0.18,0.24],[0.10,0.08],[0.0,0.0],[-0.10,0.08],[-0.18,0.24]]:edge.append(Vector2(p[0],p[1]))
	var c:=Vector2(0,0.28);var layers:=[[1.0,-0.02],[1.0,0.02],[0.82,0.035],[0.80,0.015],[0.0,0.06]]
	for l in layers.size()-1:
		for i in edge.size():
			var a:Vector2=edge[i];var b:Vector2=edge[(i+1)%edge.size()];var p0:Vector2=c+(a-c)*layers[l][0];var p1:Vector2=c+(b-c)*layers[l][0];var q0:Vector2=c+(a-c)*layers[l+1][0];var q1:Vector2=c+(b-c)*layers[l+1][0]
			for v in [Vector3(p0.x,p0.y,layers[l][1]),Vector3(p1.x,p1.y,layers[l][1]),Vector3(q1.x,q1.y,layers[l+1][1]),Vector3(p0.x,p0.y,layers[l][1]),Vector3(q1.x,q1.y,layers[l+1][1]),Vector3(q0.x,q0.y,layers[l+1][1])]:st.set_color(Color("1d3f8f") if l==3 else Color("e2ab3e"));st.set_uv(Vector2(v.x,v.y));st.add_vertex(v)
	for bar in [Rect2(-0.02,0.10,0.04,0.34),Rect2(-0.11,0.29,0.22,0.04)]:
		for v in [Vector2(0,0),Vector2(0,1),Vector2(1,1),Vector2(0,0),Vector2(1,1),Vector2(1,0)]:var q:Vector2=bar.position+v*bar.size;st.set_color(Color("ffe6a0"));st.set_uv(q);st.add_vertex(Vector3(q.x,q.y,0.066))
	st.generate_normals();return st.commit()

func _ring_of(mesh:Mesh,many:int,radius:float,mat:Material,level:float)->void:
	if mat is StandardMaterial3D:mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	for i in many:
		var n:=_mesh(mesh,orbit);var a:=TAU*i/many;n.position=Vector3(sin(a)*radius,tall*level-0.2+0.06*sin(i*2.1),cos(a)*radius);n.rotation=Vector3(0.10,a,0.0);n.scale=Vector3.ONE*tall*0.62;n.material_override=mat
		if mat is ShaderMaterial:n.set_meta("bob",i)

func _band(color:Color,radius:float,high:float,look:int)->void:
	var n:=_mesh(band_mesh(radius,radius*1.12,high),orbit);n.position.y=0.02;var m:=ShaderMaterial.new();m.shader=preload("res://scripts/effects/ward_band.gdshader");m.set_shader_parameter("tint",color);m.set_shader_parameter("look",look);n.material_override=m;mats.append(m)

static func band_mesh(low:float,top:float,high:float,parts:=40)->ArrayMesh:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in parts+1:
		var a:=TAU*i/parts
		for j in 2:st.set_uv(Vector2(float(i)/parts,1.0-j));st.set_normal(Vector3(sin(a),0,cos(a)));st.add_vertex(Vector3(sin(a)*(top if j else low),high*j,cos(a)*(top if j else low)))
	for i in parts:
		for k in [0,2,1,1,2,3]:st.add_index(i*2+k)
	return st.commit()

## Duas asas de luz que abracam o corpo.
func _wings(color:Color)->void:
	for side in [-1.0,1.0]:
		var n:=_mesh(QuadMesh.new(),self);(n.mesh as QuadMesh).size=Vector2(tall*1.15,tall*1.45);n.position=Vector3(side*tall*0.60,tall*0.86,tall*0.34);n.rotation.y=side*0.28;n.scale.x=side;var m:=ShaderMaterial.new();m.shader=preload("res://scripts/effects/ward_wing.gdshader");m.set_shader_parameter("tint",color);m.set_shader_parameter("phase",side);n.material_override=m;mats.append(m)
	var halo:=_mesh(QuadMesh.new(),self);(halo.mesh as QuadMesh).size=Vector2.ONE*tall*0.36;halo.position.y=tall*1.10;halo.rotation.x=-PI/2+0.16;halo.material_override=_hoop(color);mats.append(halo.material_override)

func _glow(from:float,seconds:float)->void:create_tween().tween_method(func(v:float):shell.set_shader_parameter("hit",v),from,0.0,seconds)
func struck()->void:_glow(0.8,0.35)

func follow(hero:Node3D,dt:float)->void:
	if closing:return
	age+=dt;global_position=hero.global_position;rotation.y=hero.rotation.y
	if is_instance_valid(orbit):
		orbit.rotation.y=age*0.9-rotation.y
		for n in orbit.get_children():
			if n.has_meta("bob"):n.position.y+=sin(age*1.8+float(n.get_meta("bob"))*1.3)*dt*0.05

## broken: partido por dano; senao, o tempo acabou e ele se apaga.
func close(broken:bool)->void:
	if closing:return
	closing=true
	if broken:CombatFX.shards(get_parent(),global_position+Vector3.UP*tall*0.55,Vector3.UP,tint,26)
	shell.set_shader_parameter("hit",0.9 if broken else 0.2);var tw:=create_tween().set_parallel(true);tw.tween_property(self,"scale",Vector3.ONE*(1.35 if broken else 0.9),0.28)
	tw.tween_method(func(v:float):
		shell.set_shader_parameter("strength",v)
		for m in mats:m.set_shader_parameter("strength",v)
	,1.0,0.0,0.28)
	if is_instance_valid(orbit):
		for n in orbit.get_children():tw.tween_property(n,"scale",Vector3.ONE*0.01,0.26)
	tw.chain().tween_callback(queue_free)
