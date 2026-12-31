extends Node3D
## Cidade murada de pedra ao norte da Vila de Cedro: portao, mercado, casas
## habitaveis e castelo com salao. Coordenadas locais; portao ao sul (+Z).
const Masonry:=preload("res://scripts/maps/city/masonry.gd")
const House:=preload("res://scripts/maps/city/house.gd")
const Assets:=preload("res://scripts/maps/expansion_assets.gd")
const Magic:=preload("res://scripts/effects/magic_fx.gd")
const CENTER:=Vector2(350,84)
const LEVEL:=20.6
const RADIUS:=47.0
const ROAD:=[Vector2(365,184),Vector2(365,160),Vector2(358,146),Vector2(350,132),Vector2(350,112),Vector2(350,92)]
## x, z, giro (porta olha para a rua)
const HOUSES:=[[-13.5,29.0,PI*0.5],[13.5,29.0,-PI*0.5],[-19.5,13.5,PI*0.5],[19.5,13.5,-PI*0.5],[-20.0,-0.5,PI*0.5],[20.0,-0.5,-PI*0.5],[-29.0,27.0,PI*0.5],[29.0,27.0,-PI*0.5],[-34.5,8.0,PI*0.5],[34.5,8.0,-PI*0.5],[-34.0,-8.0,PI*0.5],[34.0,-8.0,-PI*0.5]]
var game

static func ring()->Array:
	var out:Array=[]
	for i in 12:
		var a:=TAU*(i+0.5)/12.0;out.append(Vector3(sin(a)*RADIUS,0,cos(a)*RADIUS*0.96))
	return out

func setup(owner_game:Node3D)->void:
	name="CidadeDePedra";game=owner_game;game.add_child(self)
	position=Vector3(CENTER.x,LEVEL,CENTER.y)
	_walls();_castle();_market()
	for i in HOUSES.size():
		var h:Array=HOUSES[i];var made:=House.build(self,i);made.root.position=Vector3(h[0],0,h[1]);made.root.rotation.y=h[2]
		game.register_home(made.inside)
		_smoke(made.root,made.smoke)

func _walls()->void:
	var m:=Masonry.new();var r:=ring()
	for i in r.size():
		var a:Vector3=r[i];var b:Vector3=r[(i+1)%r.size()]
		if i==r.size()-1:
			var g:=Vector3(0,0,(a.z+b.z)*0.5)
			m.rampart(a,g+Vector3(-4.6,0,0),6.6);m.rampart(g+Vector3(4.6,0,0),b,6.6);_gate(m,g)
		else:m.rampart(a,b,6.6)
	for i in r.size():m.tower(r[i],2.7,9.6,4.6 if i%2 else 0.0)
	m.finish(self,"Muralhas",{})

func _gate(m:Masonry,g:Vector3)->void:
	for s in [-1.0,1.0]:m.tower(g+Vector3(s*5.4,0,0.6),2.6,11.5,5.0)
	m.box("stone",g+Vector3(0,7.3,0),Vector3(7.0,3.4,3.4),true)
	for s in [-1.0,1.0]:m.box("stone",g+Vector3(s*2.75,2.8,0),Vector3(1.1,5.7,3.4),true)
	m.arch(g+Vector3(0,3.3,1.72),4.4,0.35,13,0.55);m.arch(g+Vector3(0,3.3,-1.72),4.4,0.35,13,0.55)
	for i in 14:
		var a0:=PI*i/14.0;var a1:=PI*(i+1)/14.0
		m.quad("stone",g+Vector3(cos(a0)*2.2,3.3+sin(a0)*2.2,1.7),g+Vector3(cos(a0)*2.2,3.3+sin(a0)*2.2,-1.7),g+Vector3(cos(a1)*2.2,3.3+sin(a1)*2.2,-1.7),g+Vector3(cos(a1)*2.2,3.3+sin(a1)*2.2,1.7),Vector2(0,i*0.5),Vector2(3.4,0.5),0.6)
	for x in 7:m.box("iron",g+Vector3(-1.8+x*0.6,5.0,0.4),Vector3(0.10,1.7,0.10))
	for y in [4.6,5.2]:m.box("iron",g+Vector3(0,y,0.4),Vector3(4.2,0.10,0.08))
	for i in 5:m.box("stone",g+Vector3(-2.8+i*1.4,9.4,1.5),Vector3(0.8,0.9,0.4))
	for s in [-1.0,1.0]:_banner(m,g+Vector3(s*5.4,8.2,3.32),1.3,3.8)

func _banner(m:Masonry,p:Vector3,w:float,h:float)->void:
	m.box("wood",p+Vector3(0,0.05,0),Vector3(w+0.4,0.10,0.10))
	m.quad("cloth",p+Vector3(-w*0.5,-h,0.02),p+Vector3(w*0.5,-h,0.02),p+Vector3(w*0.5,0,0.02),p+Vector3(-w*0.5,0,0.02),Vector2.ZERO,Vector2(0.2,1))
	m.tri("cloth",p+Vector3(-w*0.5,-h,0.02),p+Vector3(0,-h-0.6,0.02),p+Vector3(w*0.5,-h,0.02))
	for a in 8:m.box("plaster",p+Vector3(sin(TAU*a/8.0),cos(TAU*a/8.0),0)*0.26+Vector3(0,-h*0.42,0.04),Vector3(0.07,0.34,0.02),false,Basis(Vector3.FORWARD,TAU*a/8.0))

func _castle()->void:
	var m:=Masonry.new();var T:=4.2
	# Terraco com escadaria larga.
	m.box("stone",Vector3(0,T*0.5-0.5,-25.5),Vector3(42,T+1.0,20),true);m.box("pave",Vector3(0,T+0.02,-25.5),Vector3(42.4,0.12,20.4))
	for i in 18:m.box("pave",Vector3(0,T*(i+0.5)/18.0-0.4,-8.6-i*0.39),Vector3(8.0,T/18.0+0.8,0.42))
	var run:=7.0;var ang:=atan2(T,run)
	m.solids.append([Transform3D(Basis(Vector3.RIGHT,ang),Vector3(0,T*0.5-0.13,-12.0)),Vector3(8.0,0.25,sqrt(T*T+run*run)+0.3)])
	for s in [-1.0,1.0]:
		m.box("stone",Vector3(s*4.4,T*0.5,-12.2),Vector3(0.8,T+1.2,7.4),true)
		for x in 9:m.box("stone",Vector3(s*(5.6+x*1.85),T+0.55,-15.7),Vector3(1.0,1.0,0.5),true)
		m.tower(Vector3(s*20.0,0,-16.5),2.4,11.0,4.6);m.tower(Vector3(s*20.0,0,-34.5),2.4,12.5,4.6)
	# Salao: 22 x 13, paredes grossas, portas altas e vitrais.
	var c:=Vector3(0,T+0.08,-27.0);var W:=22.0;var D:=13.0;var H:=9.0
	var tall:=[[2.2,1.3,2.4,4.6],[5.4,1.3,2.4,4.6],[W*0.5-1.6,3.2,0.0,4.4],[W-6.7,1.3,2.4,4.6],[W-3.5,1.3,2.4,4.6]]
	var plan:=[[Transform3D(Basis.IDENTITY,c+Vector3(-W*0.5,0,D*0.5)),W,tall],[Transform3D(Basis(Vector3.UP,PI),c+Vector3(W*0.5,0,-D*0.5)),W,[tall[0],tall[1],tall[3],tall[4]]],[Transform3D(Basis(Vector3.UP,PI*0.5),c+Vector3(W*0.5,0,D*0.5)),D,[[3.0,1.3,2.4,4.6],[D-4.3,1.3,2.4,4.6]]],[Transform3D(Basis(Vector3.UP,-PI*0.5),c+Vector3(-W*0.5,0,-D*0.5)),D,[[3.0,1.3,2.4,4.6],[D-4.3,1.3,2.4,4.6]]]]
	for s in plan:
		m.at=s[0];m.wall("stone",s[1],0,H,-0.35,0.7,s[2])
		for o in s[2]:
			var x:float=o[0]+o[1]*0.5
			if o[2]>0.1:
				m.box("glass",Vector3(x,o[2]+o[3]*0.5,-0.35),Vector3(o[1],o[3],0.05));m.box("stone",Vector3(x,o[2]+o[3]*0.5,-0.2),Vector3(0.12,o[3],0.2));m.box("stone",Vector3(x,o[2]-0.1,0.05),Vector3(o[1]+0.5,0.22,0.4));m.arch(Vector3(x,o[2]+o[3]-0.45,0.02),o[1],0.22,7,0.26)
			else:m.arch(Vector3(x,o[3]-1.35,0.06),o[1],0.5,11,0.5)
		var n:=int(s[1]/3.6)
		for i in n+1:
			var bx:float=clampf(i*s[1]/n,0.4,s[1]-0.4)
			if s[2].any(func(o):return bx>o[0]-0.5 and bx<o[0]+o[1]+0.5):continue
			m.box("stone",Vector3(bx,3.2,0.35),Vector3(0.8,6.4,0.8));m.box("stone",Vector3(bx,6.8,0.2),Vector3(0.6,1.2,0.5))
		m.box("stone",Vector3(s[1]*0.5,H+0.1,0.05),Vector3(s[1]+0.5,0.35,1.0))
		for i in int(s[1]/1.5):m.box("stone",Vector3((i+0.5)*1.5,H+0.7,0.2),Vector3(0.85,0.9,0.45))
	m.at=Transform3D(Basis.IDENTITY,c);m.gable_roof(W-1.2,D-1.4,H+0.2,4.2,0.2,"slate")
	for s in [-1.0,1.0]:
		var gx:float=s*(W*0.5-0.7)
		if s>0:m.tri("stone",Vector3(gx,H,D*0.5-0.6),Vector3(gx,H,-D*0.5+0.6),Vector3(gx,H+4.4,0))
		else:m.tri("stone",Vector3(gx,H,-D*0.5+0.6),Vector3(gx,H,D*0.5-0.6),Vector3(gx,H+4.4,0))
	# Torre de menagem atras.
	m.tower(Vector3(-7.5,-T,-D*0.5-3.9),3.3,23.0,6.4);m.tower(Vector3(7.5,-T,-D*0.5-3.4),2.9,20.0,5.6);m.tower(Vector3(0,-T,-D*0.5-4.7),3.9,27.5,7.4)
	# Interior: tapete, colunas, mesas e trono.
	m.box("floor",Vector3(0,0.02,0),Vector3(W-1.4,0.05,D-1.4));m.box("cloth",Vector3(0,0.06,0.6),Vector3(2.4,0.02,D-2.6))
	for x in [-6.5,-3.2,3.2,6.5]:
		for z in [-3.6,3.0]:
			m.box("stone",Vector3(x,H*0.5,z),Vector3(0.75,H,0.75),true);m.box("stone",Vector3(x,0.25,z),Vector3(1.1,0.5,1.1));m.box("stone",Vector3(x,H-0.5,z),Vector3(1.15,0.5,1.15))
	for x in 7:m.box("wood",Vector3(-9.0+x*3.0,H-0.1,0),Vector3(0.35,0.45,D-1.2))
	m.box("pave",Vector3(0,0.20,-4.6),Vector3(6.4,0.36,2.6),true)
	m.box("wood",Vector3(0,0.85,-4.9),Vector3(1.5,0.3,1.1),true);m.box("wood",Vector3(0,1.9,-5.35),Vector3(1.6,2.7,0.2));m.box("cloth",Vector3(0,1.7,-5.22),Vector3(1.1,1.6,0.06))
	for s in [-1.0,1.0]:m.box("wood",Vector3(s*0.72,1.3,-4.9),Vector3(0.18,0.6,1.1));_banner(m,Vector3(s*4.9,7.6,-D*0.5+0.75),1.4,3.4)
	m.at=Transform3D.IDENTITY
	for s in [-1.0,1.0]:_banner(m,c+Vector3(s*3.1,7.9,D*0.5+0.8),1.3,3.8)
	m.finish(self,"Castelo",{"slate":Color(0.55,0.72,1.05)})
	var hall:=Node3D.new();hall.name="Salao";add_child(hall);hall.position=c;game.register_home(hall)
	for s in [-1.0,1.0]:
		for z in [-1.2,1.4]:House._prop(hall,"Table_Large",Vector3(s*8.6,0.05,z),0.9,PI*0.5,true)
		for z in [-1.8,-0.6,0.8,2.0]:House._prop(hall,"Chair_1",Vector3(s*7.6,0.05,z),1.05,s*PI*0.5)
		House._prop(hall,"Chandelier",Vector3(s*4.8,5.2,-0.3),1.5);House._prop(hall,"CandleStick_Stand",Vector3(s*2.2,0.4,-4.2),1.7);House._prop(hall,"WeaponStand",Vector3(s*10.0,0.05,4.6),1.5,-s*PI*0.5)
		for z in [-3.4,3.2]:
			var l:=OmniLight3D.new();l.position=Vector3(s*4.8,4.6,z);l.light_color=Color("ffb469");l.light_energy=2.4;l.omni_range=11.0;hall.add_child(l)
	for b in hall.find_children("*","StaticBody3D",true,false):b.collision_layer=2

func _market()->void:
	var m:=Masonry.new()
	# Chafariz no centro da praca.
	var f:=Vector3(0,0,8);var n:=16
	for i in n:
		var a:=TAU*i/n;m.box("stone",f+Vector3(sin(a)*2.5,0.42,cos(a)*2.5),Vector3(1.05,0.85,0.42),i%2==0,Basis(Vector3.UP,a));m.box("pave",f+Vector3(sin(a)*2.5,0.90,cos(a)*2.5),Vector3(1.12,0.14,0.60),false,Basis(Vector3.UP,a))
	m.box("stone",f+Vector3(0,0.9,0),Vector3(0.9,1.8,0.9),true)
	for i in 12:
		var a:=TAU*i/12.0;m.box("pave",f+Vector3(sin(a)*0.95,1.85,cos(a)*0.95),Vector3(0.55,0.28,0.45),false,Basis(Vector3.UP,a))
	m.tower(f+Vector3(0,1.8,0),0.24,1.6,0.7,8)
	m.solids.resize(m.solids.size()-2)
	m.finish(self,"Chafariz")
	var pool:=MeshInstance3D.new();var disc:=CylinderMesh.new();disc.top_radius=2.35;disc.bottom_radius=2.35;disc.height=0.02;pool.mesh=disc;pool.position=f+Vector3(0,0.70,0)
	var wet:=StandardMaterial3D.new();wet.albedo_color=Color(0.10,0.42,0.50,0.85);wet.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;wet.roughness=0.08;pool.material_override=wet;add_child(pool)
	var jet:=CPUParticles3D.new();jet.amount=70;jet.lifetime=0.9;jet.position=f+Vector3(0,3.6,0);jet.direction=Vector3.UP;jet.spread=22;jet.initial_velocity_min=1.6;jet.initial_velocity_max=2.6;jet.gravity=Vector3.DOWN*8.5
	var q:=QuadMesh.new();q.size=Vector2(0.05,0.16);var jm:=StandardMaterial3D.new();jm.albedo_color=Color(0.85,0.95,1.0,0.7);jm.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;jm.billboard_mode=BaseMaterial3D.BILLBOARD_PARTICLES;jm.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;q.material=jm;jet.mesh=q;add_child(jet)
	for s in [["Stall_Empty",-8.2,12.5,2.8,PI*0.5],["Stall_Cart_Empty",8.0,12.5,2.3,-PI*0.5],["Stall_Empty",-8.2,4.0,2.8,PI*0.5],["Stall_Empty",8.4,4.2,2.8,-PI*0.5]]:Assets.spawn(self,"props",s[0]+".gltf",Vector3(s[1],0.02,s[2]),s[3],s[4],true)
	for s in [["Barrel",-9.2,15.2,0.95],["Crate_Wooden",-10.2,1.5,0.8],["Barrel_Apples",9.4,15.0,0.95],["FarmCrate_Apple",7.2,2.0,0.45],["Crate_Wooden",9.6,7.4,0.8],["FarmCrate_Carrot",-7.4,6.2,0.45],["Bench",-3.8,13.2,0.55],["Bench",3.8,13.2,0.55]]:Assets.spawn(self,"props",s[0]+".gltf",Vector3(s[1],0.02,s[2]),s[3],s[1]*0.3)
	for s in [["villager",-5.5,9.0,"Moradora"],["farmer",5.6,6.0,"Feirante"],["elf-ranger",-3.2,38.5,"Guarda do portão"],["scout",3.2,38.5,"Guarda do portão"],["miller",7.0,14.6,"Padeiro"],["elena",-2.6,2.2,"Viajante"]]:
		var npc:=Node3D.new();add_child(npc);npc.position=Vector3(s[1],0.02,s[2])
		var visual=game._new_npc(npc,s[0])
		if visual:game.register_resident(npc,visual,s[0],3.0)
		else:npc.queue_free()

func _smoke(parent:Node3D,p:Vector3)->void:
	var s:=CPUParticles3D.new();s.amount=14;s.lifetime=5.0;s.preprocess=5.0;s.position=p;s.direction=Vector3(0.25,1,0);s.spread=10;s.gravity=Vector3(0.12,0.05,0);s.initial_velocity_min=0.5;s.initial_velocity_max=0.9
	s.scale_amount_min=0.8;s.scale_amount_max=1.6;var grow:=Curve.new();grow.max_value=3.0;grow.add_point(Vector2(0,0.5));grow.add_point(Vector2(1,3.0));s.scale_amount_curve=grow
	var g:=Gradient.new();g.set_color(0,Color(0.75,0.73,0.70,0.30));g.set_color(1,Color(0.85,0.86,0.88,0.0));s.color_ramp=g
	var q:=QuadMesh.new();q.size=Vector2.ONE*0.7;var m:=StandardMaterial3D.new();var probe:=Node3D.new();Magic.glow(probe,Color.WHITE,0.1);probe.free()
	m.albedo_texture=Magic.glow_texture;m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;m.billboard_mode=BaseMaterial3D.BILLBOARD_PARTICLES;m.vertex_color_use_as_albedo=true;m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;q.material=m;s.mesh=q;s.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;s.visibility_range_end=90.0;parent.add_child(s)
