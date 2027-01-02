extends Node3D
## Porto de Veyra: casas de duas margens, Mercado de Peixe, Salao do Conselho,
## Cais das Tres Lanternas, Farol da Guilda, navios, recifes e gaivotas.
const Masonry:=preload("res://scripts/maps/city/masonry.gd")
const House:=preload("res://scripts/maps/city/house.gd")
const Assets:=preload("res://scripts/maps/expansion_assets.gd")
const Shape:=preload("res://scripts/maps/coast/coast_shape.gd")
const Ship:=preload("res://scripts/maps/coast/ship.gd")
const Magic:=preload("res://scripts/effects/magic_fx.gd")
const L:=Shape.LEVEL
const DECK:=10.75
## x, z, giro: portas para o cais (leste) ou para a rua
const HOUSES:=[[823.0,92.5,PI*0.5],[823.0,106.0,PI*0.5],[823.0,158.0,PI*0.5],[823.0,171.5,PI*0.5],[802.0,104.0,PI*0.5],[802.0,118.0,PI*0.5],[802.0,148.0,PI*0.5],[802.0,162.0,PI*0.5],[800.0,24.0,PI*0.5],[812.0,46.0,0.0]]
const HALL:=Vector2(806,84)
const PLASTERS:=[Color("fff4e0"),Color("ffdcb0"),Color("f8c49a"),Color("fbe9c8"),Color("f4d0b4")]
## inicio, fim, largura
const PIERS:=[[Vector2(846,104),Vector2(884,104),4.0],[Vector2(884,104),Vector2(884,118),3.4],[Vector2(846,132),Vector2(896,132),5.0],[Vector2(896,124),Vector2(896,140),4.0],[Vector2(846,162),Vector2(878,162),4.0],[Vector2(878,162),Vector2(878,150),3.0]]
const ROUTES:=[[[Vector2(752,144),Vector2(772,141),Vector2(792,136),Vector2(812,132),Vector2(834,132)],5.0],[[Vector2(836.5,84),Vector2(836.5,180)],18.0],[[Vector2(812,92),Vector2(812,170)],3.4],[[Vector2(806,94),Vector2(812,98)],3.0],[[Vector2(790,136),Vector2(788,100),Vector2(786,60),Vector2(792,40),Vector2(806,34)],2.8]]
var game
var boats:Array[Dictionary]=[]
var sailing:Array[Dictionary]=[]
var gulls:Array[Dictionary]=[]
var beam_light:Node3D
var clock:=0.0

func setup(owner_game:Node3D)->void:
	name="PortoDeVeyra";game=owner_game;game.add_child(self)
	_quay();_piers();_market();_hall();_lighthouse();_rocks();_reef();_palms();_fleet();_gulls();_people()
	for i in HOUSES.size():
		var h:Array=HOUSES[i];var y:float=game.land_height(h[0],h[1]);var made:=House.build(self,i+2);made.root.position=Vector3(h[0],y,h[1]);made.root.rotation.y=h[2];game.register_home(made.inside)
		for n in made.root.get_children():if n is MeshInstance3D and n.name=="plaster":n.material_override=Masonry.material("plaster",PLASTERS[i%PLASTERS.size()]*Color(1.12,1.10,1.06))

func _quay()->void:
	var m:=Masonry.new();m.ground=3.0;var x:=Shape.QUAY
	var z:=Shape.HARBOR.x
	while z<Shape.HARBOR.y:
		var n:=minf(14.0,Shape.HARBOR.y-z);m.box("stone",Vector3(x+0.7,6.9,z+n*0.5),Vector3(1.5,8.5,n),true);m.box("pave",Vector3(x+0.55,L+0.10,z+n*0.5),Vector3(2.0,0.28,n));z+=n
	for i in 17:
		var bz:=78.0+i*6.6
		if PIERS.any(func(p):return absf(p[0].y-bz)<3.4 and p[0].x<847.0):continue
		m.box("iron",Vector3(x+0.5,L+0.50,bz),Vector3(0.34,0.55,0.34),true);m.box("iron",Vector3(x+0.5,L+0.80,bz),Vector3(0.52,0.14,0.52))
		m.box("wood",Vector3(x+1.52,8.9,bz+1.6),Vector3(0.16,4.0,0.30))
	# Escadas de pedra que entram na agua.
	for s in [96.0,146.0,176.0]:
		for i in 12:m.box("pave",Vector3(x+1.9,L-0.35-i*0.30,s+i*0.42),Vector3(1.4,0.55,0.50),true)
	m.finish(self,"Cais",{},260.0)

func _pier(m:Masonry,a:Vector2,b:Vector2,w:float)->void:
	var d:=b-a;var n:=d.length();var along:=d/n;var keep:=m.at
	m.at=Transform3D(Basis(Vector3(along.x,0,along.y),Vector3.UP,Vector3(-along.y,0,along.x)),Vector3(a.x,DECK,a.y))
	m.box("floor",Vector3(n*0.5,-0.08,0),Vector3(n,0.16,w),true)
	for s in [-1.0,1.0]:m.box("wood",Vector3(n*0.5,-0.26,s*(w*0.5-0.15)),Vector3(n,0.24,0.22))
	var k:=int(n/4.0)
	for i in k+1:
		for s in [-1.0,1.0]:
			var x:=i*n/k;var tall:=1.05 if i%2==0 else 0.35
			m.box("wood",Vector3(x,-3.4+tall*0.5,s*(w*0.5+0.06)),Vector3(0.34,6.8+tall,0.34));m.box("wood",Vector3(x,tall+0.05,s*(w*0.5+0.06)),Vector3(0.42,0.10,0.42))
			if i<k and i%2==0 and i+2<=k: # corda frouxa entre os postes altos
				var last:=Vector3(x,tall-0.15,s*(w*0.5+0.06))
				for j in range(1,7):
					var t:=j/6.0;var q:=Vector3(x+2.0*n/k*t,tall-0.15-0.34*sin(PI*t),s*(w*0.5+0.06));m.beam(last,q,0.05,0.05);last=q
		m.beam(Vector3(i*n/k,-0.5,-w*0.5),Vector3(i*n/k,-2.6,w*0.5),0.16,0.16)
	m.at=keep

func _piers()->void:
	var m:=Masonry.new();m.ground=3.0
	for p in PIERS:_pier(m,p[0],p[1],p[2])
	# As tres lanternas na ponta do cais principal.
	for i in 3:
		var p:=Vector3(896.0,DECK,126.0+i*6.0)+Vector3(1.6,0,0);m.box("wood",p+Vector3.UP*2.1,Vector3(0.28,4.2,0.28),true);m.beam(p+Vector3.UP*4.0,p+Vector3(-0.9,4.3,0),0.14,0.14);m.box("iron",p+Vector3(-0.85,3.98,0),Vector3(0.44,0.10,0.44));m.box("glass",p+Vector3(-0.85,3.62,0),Vector3(0.36,0.60,0.36));m.box("iron",p+Vector3(-0.85,3.27,0),Vector3(0.44,0.10,0.44))
		var l:=OmniLight3D.new();l.position=p+Vector3(-0.85,3.6,0);l.light_color=Color("ffbe73");l.light_energy=1.6;l.omni_range=9.0;l.distance_fade_enabled=true;l.distance_fade_begin=40.0;add_child(l)
	# Guindaste de carga e telheiro do estaleiro com casco em obra.
	var c:=Vector3(842.0,L,152.0);m.box("wood",c+Vector3.UP*3.4,Vector3(0.6,6.8,0.6),true);m.beam(c+Vector3.UP*4.6,c+Vector3(6.2,8.0,0),0.34,0.34);m.beam(c+Vector3.UP*6.6,c+Vector3(5.0,7.5,0),0.14,0.14);m.beam(c+Vector3(6.1,7.9,0),c+Vector3(6.1,2.6,0),0.05,0.05,"iron");m.box("wood",c+Vector3(6.1,2.1,0),Vector3(1.1,0.9,1.1))
	for i in 10:var a:=TAU*i/10.0;m.beam(c+Vector3(-0.5,2.0,0),c+Vector3(-0.5,2.0+sin(a)*1.3,cos(a)*1.3),0.10,0.10);m.beam(c+Vector3(-0.5,2.0+sin(a)*1.3,cos(a)*1.3),c+Vector3(-0.5,2.0+sin(a+0.63)*1.3,cos(a+0.63)*1.3),0.12,0.16)
	m.finish(self,"Pieres",{"floor":Color(1.05,0.98,0.90)},260.0)

func _awning(st:SurfaceTool,p:Vector3,w:float,d:float,yaw:float)->void:
	var b:=Basis(Vector3.UP,yaw);Ship.sheet(st,p+b*Vector3(-w*0.5,2.95,-d*0.5),p+b*Vector3(w*0.5,2.95,-d*0.5),p+b*Vector3(w*0.5,2.25,d*0.62),p+b*Vector3(-w*0.5,2.25,d*0.62),Vector3.DOWN,0.22,8)

func _market()->void:
	var m:=Masonry.new();var cloths:Array=[];var colors:=[[Color("e9dcc0"),Color("c2452f")],[Color("e9dcc0"),Color("1f7f86")],[Color("f0e4c8"),Color("d08a2c")]]
	for i in 3:var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);cloths.append(st)
	var stalls:=[[829.5,121.0,PI*0.5],[829.5,126.0,PI*0.5],[829.5,138.5,PI*0.5],[829.5,143.5,PI*0.5],[843.0,116.0,-PI*0.5],[843.0,121.5,-PI*0.5],[843.0,143.0,-PI*0.5],[815.5,124.5,0.0],[815.5,140.0,PI]]
	for i in stalls.size():
		var s:Array=stalls[i];var p:=Vector3(s[0],L,s[1]);var b:=Basis(Vector3.UP,s[2]);m.at=Transform3D(b,p)
		for x in [-1.9,1.9]:m.box("wood",Vector3(x,1.45,-1.1),Vector3(0.14,2.9,0.14));m.box("wood",Vector3(x,1.12,1.15),Vector3(0.14,2.25,0.14))
		m.box("wood",Vector3(0,0.45,0.55),Vector3(3.5,0.9,0.9),true);m.box("floor",Vector3(0,0.94,0.58),Vector3(3.8,0.08,1.15));m.box("wood",Vector3(0,1.25,-1.05),Vector3(3.7,0.07,0.4));m.box("wood",Vector3(0,1.85,-1.05),Vector3(3.7,0.07,0.4))
		for k in 5: # caixas com gelo, peixe e frutos do mar
			var q:=Vector3(-1.5+k*0.75,1.05,0.62);m.box("wood",q,Vector3(0.66,0.16,0.78))
			for f in 4:m.box("plaster" if (i+k)%3 else "tile",q+Vector3(-0.2+f*0.13,0.12,0.04*(f%2)),Vector3(0.09,0.09,0.52),false,Basis(Vector3.UP,0.12*(f-1.5)))
		_awning(cloths[i%3],p,4.5,2.6,s[2])
	m.at=Transform3D.IDENTITY;m.finish(self,"Mercado",{"plaster":Color(0.72,0.95,1.15),"tile":Color(1.5,0.85,0.75)},150.0)
	for i in 3:var n:=MeshInstance3D.new();n.mesh=cloths[i].commit();n.material_override=Ship.cloth(colors[i][0],colors[i][1],7.0);n.visibility_range_end=200.0;add_child(n)
	# Boias de vidro em redes e coral a venda.
	var ball:=SphereMesh.new();ball.radius=0.20;ball.height=0.40;ball.radial_segments=16;ball.rings=8;var glass:=StandardMaterial3D.new();glass.albedo_color=Color(0.12,0.62,0.60,0.80);glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;glass.roughness=0.05;glass.metallic_specular=0.9;glass.rim_enabled=true;glass.emission_enabled=true;glass.emission=Color(0.02,0.16,0.15);ball.material=glass
	var spots:Array=[];for s in stalls:
		for x in [-1.9,1.9,1.55]:spots.append(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*(1.0 if x<1.6 else 0.7)),Vector3(s[0],L+1.75,s[1])+Basis(Vector3.UP,s[2])*Vector3(x,0,1.28)))
	_many(ball,spots,90.0)
	for s in [["Barrel",832.6,118.2,0.95],["Barrel",833.3,146.4,0.95],["Crate_Wooden",841.5,112.0,0.85],["Crate_Wooden",842.4,111.0,0.85],["Crate_Wooden",842.0,111.4,0.85],["FarmCrate_Apple",831.9,123.5,0.45],["Rope_1",843.8,108.5,0.22],["Rope_2",843.5,149.0,0.22],["Barrel",862.0,103.0,0.9],["Crate_Wooden",870.0,133.6,0.8],["Barrel",871.3,133.8,0.9],["Crate_Wooden",888.0,130.6,0.8],["Chain_Coil",880.5,133.5,0.12],["Bench",836.0,97.0,0.55],["Bench",836.0,165.0,0.55],["Barrel_Holder",818.0,120.0,1.1],["Stall_Cart_Empty",820.5,137.5,2.2]]:
		Assets.spawn(self,"props",s[0]+".gltf",Vector3(s[1],(DECK if s[1]>847.0 else L)+0.02,s[2]),s[3],s[1]*0.7,s[0] in ["Barrel","Crate_Wooden"])

func _many(mesh:Mesh,spots:Array,range_end:float,mat:Material=null)->void:
	var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=mesh;mm.instance_count=spots.size();for i in spots.size():mm.set_instance_transform(i,spots[i])
	var n:=MultiMeshInstance3D.new();n.multimesh=mm;n.visibility_range_end=range_end;n.material_override=mat;add_child(n)

func _hall()->void:
	# Salao do Conselho: arcada aberta, sala com mesa redonda e torre do sino.
	var m:=Masonry.new();var W:=22.0;var D:=13.0;var H:=5.4;var c:=Vector3(HALL.x,L,HALL.y);m.ground=L
	m.at=Transform3D(Basis.IDENTITY,c);m.box("pave",Vector3(0,0.05,1.6),Vector3(W+2.0,0.50,D+5.4),true);m.box("stone",Vector3(0,-1.0,1.6),Vector3(W+1.6,1.8,D+5.0),true);m.box("floor",Vector3(0,0.32,0),Vector3(W-0.8,0.06,D-0.8))
	for i in 3:m.box("pave",Vector3(0,0.10-i*0.16,D*0.5+4.5+i*0.45),Vector3(8.0,0.34,0.9),true)
	var wins:=[[2.2,1.3,1.2,2.4],[6.0,1.3,1.2,2.4],[W*0.5-1.2,2.4,0.0,3.2],[W-7.3,1.3,1.2,2.4],[W-3.5,1.3,1.2,2.4]]
	for s in [[Transform3D(Basis.IDENTITY,c+Vector3(-W*0.5,0.3,D*0.5)),W,wins],[Transform3D(Basis(Vector3.UP,PI),c+Vector3(W*0.5,0.3,-D*0.5)),W,[wins[0],wins[1],wins[3],wins[4]]],[Transform3D(Basis(Vector3.UP,PI*0.5),c+Vector3(W*0.5,0.3,D*0.5)),D,[[3.0,1.3,1.2,2.4],[D-4.3,1.3,1.2,2.4]]],[Transform3D(Basis(Vector3.UP,-PI*0.5),c+Vector3(-W*0.5,0.3,-D*0.5)),D,[[3.0,1.3,1.2,2.4],[D-4.3,1.3,1.2,2.4]]]]:
		m.at=s[0];m.wall("plaster",s[1],0,H,-0.20,0.40,s[2]);m.wall("inner",s[1],0,H,-0.44,0.06,s[2],false);m.box("stone",Vector3(s[1]*0.5,0.5,0.03),Vector3(s[1]+0.2,1.0,0.16)) if s[2].size()!=5 else m.box("stone",Vector3(s[1]*0.24,0.5,0.03),Vector3(s[1]*0.42,1.0,0.16))
		for o in s[2]:
			var x:float=o[0]+o[1]*0.5;m.arch(Vector3(x,o[2]+o[3]-0.35,0.04),o[1],0.30,9,0.30)
			if o[2]>0.1:m.box("glass",Vector3(x,o[2]+o[3]*0.5,-0.2),Vector3(o[1],o[3],0.05));m.box("stone",Vector3(x,o[2]-0.1,0.06),Vector3(o[1]+0.5,0.2,0.4))
	m.at=Transform3D(Basis.IDENTITY,c)
	for i in 8:
		var x:=-W*0.5+0.6+i*(W-1.2)/7.0;m.box("stone",Vector3(x,1.75,D*0.5+3.6),Vector3(0.55,3.0,0.55),true);m.box("stone",Vector3(x,0.45,D*0.5+3.6),Vector3(0.85,0.4,0.85));m.box("stone",Vector3(x,3.3,D*0.5+3.6),Vector3(0.85,0.3,0.85))
		if i<7:m.arch(Vector3(x+(W-1.2)/14.0,3.45,D*0.5+3.6),(W-1.2)/7.0-0.85,0.50,9,0.30)
	m.box("plaster",Vector3(0,5.25,D*0.5+3.6),Vector3(W,0.9,0.5),true);m.box("wood",Vector3(0,5.0,D*0.5+1.7),Vector3(W,0.16,3.6),true)
	m.at=Transform3D(Basis(Vector3.RIGHT,0.16),c+Vector3(0,6.05,D*0.5+1.9))
	for r in 11:
		for k in int(W/0.30):m.box("tile",Vector3(-W*0.5+0.15+k*0.30,0.03+r*0.003,-1.9+r*0.38),Vector3(0.27,0.07,0.44),false,Basis(Vector3.RIGHT,0.08))
	m.at=Transform3D(Basis.IDENTITY,c);m.gable_roof(W,D,H+0.3,3.4,0.5)
	for s in [-1.0,1.0]:
		var gx:float=s*(W*0.5-0.1)
		if s>0:m.tri("plaster",Vector3(gx,H+0.3,D*0.5),Vector3(gx,H+0.3,-D*0.5),Vector3(gx,H+3.7,0))
		else:m.tri("plaster",Vector3(gx,H+0.3,-D*0.5),Vector3(gx,H+0.3,D*0.5),Vector3(gx,H+3.7,0))
	# Torre do sino.
	var t:=Vector3(-W*0.5-2.6,0,-1.0);m.box("plaster",t+Vector3.UP*6.5,Vector3(5.0,13.0,5.0),true);m.box("stone",t+Vector3.UP*0.8,Vector3(5.3,1.6,5.3));m.box("stone",t+Vector3.UP*9.6,Vector3(5.3,0.3,5.3));m.box("stone",t+Vector3.UP*13.1,Vector3(5.6,0.35,5.6))
	for x in [-2.1,2.1]:
		for z in [-2.1,2.1]:m.box("plaster",t+Vector3(x,14.9,z),Vector3(0.8,3.3,0.8))
	for a in 4:var tb:=Basis(Vector3.UP,a*PI*0.5);var keep:=m.at;m.at=m.at*Transform3D(tb,t);m.arch(Vector3(0,15.0,2.1),3.4,0.7,9,0.35);m.box("glass",Vector3(0,7.2,2.53),Vector3(0.9,1.8,0.05));m.box("stone",Vector3(0,6.2,2.58),Vector3(1.4,0.2,0.3));m.at=keep
	m.box("stone",t+Vector3.UP*16.9,Vector3(5.4,0.4,5.4));m.box("iron",t+Vector3.UP*14.9,Vector3(1.0,1.2,1.0))
	for k in 8:
		var w:=5.6*(1.0-k/8.0);m.box("tile",t+Vector3.UP*(17.25+k*0.34),Vector3(w,0.36,w))
	# Mesa do conselho, bancos e tapetes.
	for i in 12:var a:=TAU*i/12.0;m.box("wood",Vector3(sin(a)*1.9,1.05,cos(a)*1.9-1.0),Vector3(1.05,0.12,1.0),false,Basis(Vector3.UP,a))
	m.box("wood",Vector3(0,1.05,-1.0),Vector3(3.0,0.12,3.0),true);m.box("wood",Vector3(0,0.65,-1.0),Vector3(0.8,0.8,0.8))
	for i in 8:var a:=TAU*i/8.0;m.box("wood",Vector3(sin(a)*3.6,0.62,cos(a)*3.6-1.0),Vector3(1.3,0.14,0.45),false,Basis(Vector3.UP,a));m.box("wood",Vector3(sin(a)*3.6,0.45,cos(a)*3.6-1.0),Vector3(0.9,0.3,0.3),false,Basis(Vector3.UP,a))
	m.finish(self,"SalaoDoConselho",{"plaster":Color(1.16,1.10,1.0)},320.0)
	var hall:=Node3D.new();hall.name="Interior";add_child(hall);hall.position=c+Vector3.UP*0.35;game.register_home(hall)
	House._prop(hall,"Chandelier",Vector3(0,3.5,-1.0),1.4);for s in [-1.0,1.0]:House._prop(hall,"Bookcase_2",Vector3(s*8.5,0,-5.6),2.4,0.0,true);House._prop(hall,"Shelf_Arch",Vector3(s*5.0,0,-5.7),2.0,0.0);House._prop(hall,"CandleStick_Stand",Vector3(s*4.6,0,2.6),1.6)
	var l:=OmniLight3D.new();l.position=Vector3(0,3.4,-1);l.light_color=Color("ffc183");l.light_energy=2.6;l.omni_range=13;hall.add_child(l)
	for b in hall.find_children("*","StaticBody3D",true,false):b.collision_layer=2

func _lighthouse()->void:
	var q:=Shape.LIGHTHOUSE;var y:float=game.land_height(q.x,q.y)-0.4;var m:=Masonry.new();m.ground=y;m.at=Transform3D(Basis.IDENTITY,Vector3(q.x,y,q.y))
	m.tower(Vector3.ZERO,3.0,17.0,0.0,20)
	var n:=20
	for i in n: # sacada com guarda-corpo, lanterna envidracada e cupula
		var a:=TAU*i/n;var b:=Basis(Vector3.UP,a);m.box("wood",b*Vector3(0,17.15,3.6),Vector3(1.25,0.16,1.2),i%4==0,b);m.box("iron",b*Vector3(0,17.75,4.05),Vector3(0.07,1.0,0.07));m.box("iron",b*Vector3(0,18.25,4.05),Vector3(1.30,0.08,0.08),false,b)
		if i%2==0:m.box("iron",b*Vector3(0,19.0,1.9),Vector3(0.12,3.4,0.12));m.box("glass",b*Basis(Vector3.UP,TAU/n)*Vector3(0,19.0,1.85),Vector3(1.05,3.0,0.05),false,b*Basis(Vector3.UP,TAU/n))
	for k in 7:
		for i in n:
			var a:=TAU*i/n;var a2:=TAU*(i+1)/n;var r0:=2.7*(1.0-pow(k/7.0,1.6));var r1:=2.7*(1.0-pow((k+1)/7.0,1.6))+0.02
			m.quad("slate",Vector3(sin(a)*r0,20.7+k*0.36,cos(a)*r0),Vector3(sin(a2)*r0,20.7+k*0.36,cos(a2)*r0),Vector3(sin(a2)*r1,20.7+(k+1)*0.36,cos(a2)*r1),Vector3(sin(a)*r1,20.7+(k+1)*0.36,cos(a)*r1),Vector2(i,k)*0.1,Vector2.ZERO,0.5)
	m.beam(Vector3(0,23.1,0),Vector3(0,24.6,0),0.08,0.08,"iron")
	for s in 2: # porta
		m.box("wood",Vector3(-0.35+s*0.7,1.45,3.28),Vector3(0.68,2.3,0.12))
	m.arch(Vector3(0,2.5,3.3),1.5,0.4,9,0.30)
	m.at=Transform3D.IDENTITY;var land:=q+Vector2(-11.5,6.0);_pier(m,land+Vector2(4,-2),land+Vector2(-10,5),3.0)
	m.finish(self,"FarolDaGuilda",{"stone":Color(1.32,1.28,1.20),"slate":Color(0.95,0.45,0.35)})
	var light:=OmniLight3D.new();light.position=Vector3(q.x,y+19.0,q.y);light.light_color=Color("ffcf7a");light.light_energy=3.5;light.omni_range=26.0;add_child(light)
	# Facho que gira: dois cones finos e aditivos.
	beam_light=Node3D.new();beam_light.position=Vector3(q.x,y+19.0,q.y);add_child(beam_light);var cone:=CylinderMesh.new();cone.top_radius=0.35;cone.bottom_radius=3.2;cone.height=70.0;cone.cap_top=false;cone.cap_bottom=false;cone.radial_segments=18
	var glow:=StandardMaterial3D.new();glow.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;glow.disable_fog=true;glow.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;glow.blend_mode=BaseMaterial3D.BLEND_MODE_ADD;glow.cull_mode=BaseMaterial3D.CULL_DISABLED;var g:=GradientTexture2D.new();var ramp:=Gradient.new();ramp.set_color(0,Color(0.085,0.065,0.032));ramp.set_color(1,Color(0,0,0));g.gradient=ramp;g.fill_to=Vector2(0,0.5);glow.albedo_texture=g;cone.material=glow
	for s in [-1.0,1.0]:var n2:=MeshInstance3D.new();n2.mesh=cone;n2.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;n2.rotation.z=s*PI*0.5;n2.position.x=s*36.5;beam_light.add_child(n2)

func _rocks()->void:
	var rng:=RandomNumberGenerator.new();rng.seed=77
	for isle in Shape.ISLES:
		for i in int(isle[1]*0.9):
			var a:=rng.randf()*TAU;var r:float=isle[1]*rng.randf_range(0.70,1.10);var p:Vector2=isle[0]+Vector2(cos(a),sin(a))*r
			if isle[0]==Shape.LIGHTHOUSE and p.x<isle[0].x-4.0 and p.y>isle[0].y-2.0:continue
			Assets.spawn(self,"nature","Rock_Medium_%d.gltf"%rng.randi_range(1,3),Vector3(p.x,maxf(game.land_height(p.x,p.y),Shape.SEA-1.6)-0.5,p.y),rng.randf_range(1.6,4.2),rng.randf()*TAU)
		for i in int(isle[1]*0.5):
			var a:=rng.randf()*TAU;var p:Vector2=isle[0]+Vector2(cos(a),sin(a))*isle[1]*rng.randf_range(0.25,0.62)
			Assets.spawn(self,"nature",["Bush_Common_Flowers.gltf","Bush_Common.gltf","CommonTree_2.gltf"][i%3],Vector3(p.x,game.land_height(p.x,p.y)-0.1,p.y),[1.5,1.3,6.0][i%3],rng.randf()*TAU)
	# Arcos naturais ao lado das ilhas maiores.
	for arc in [[Vector2(938,160),11.0,0.5],[Vector2(968,216),9.0,-0.7]]:
		for i in 11:
			var a:=PI*i/10.0;var w:float=arc[1];var p:Vector2=Vector2(cos(a)*w*0.75,0).rotated(arc[2])+arc[0]
			Assets.spawn(self,"nature","Rock_Medium_%d.gltf"%(1+i%3),Vector3(p.x,Shape.SEA-2.5+sin(a)*w*1.15,p.y),w*(0.62 if i in [0,1,9,10] else 0.42),i*1.7)
	for i in 26:
		var z:=rng.randf_range(6.0,250.0);if z>Shape.HARBOR.x-4.0 and z<Shape.HARBOR.y+6.0:continue
		var x:=Shape.shore(z)+rng.randf_range(-3.0,9.0);Assets.spawn(self,"nature","Rock_Medium_%d.gltf"%rng.randi_range(1,3),Vector3(x,game.land_height(x,z)-0.4,z),rng.randf_range(0.8,2.6),rng.randf()*TAU)
	for i in 30:
		var p:=Vector2(rng.randf_range(772,834),rng.randf_range(4,250))
		if p.y>Shape.HARBOR.x-6.0 and p.y<Shape.HARBOR.y-2.0:continue
		if absf(p.x-788.0)<6.0 or HOUSES.any(func(h):return Vector2(h[0],h[1]).distance_to(p)<9.5):continue
		Assets.spawn(self,"nature","CommonTree_%d.gltf"%rng.randi_range(1,5),Vector3(p.x,game.land_height(p.x,p.y)-0.1,p.y),rng.randf_range(4.5,8.0),rng.randf()*TAU)

func _reef()->void:
	# Corais: ramos, leques e cerebros coloridos no raso transparente.
	var rng:=RandomNumberGenerator.new();rng.seed=5;var branch:=SurfaceTool.new();branch.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 9:
		var a:=TAU*i/9.0+0.3*(i%2);var base:=Vector3.ZERO;var dir:=Vector3(cos(a)*0.5,1,sin(a)*0.5).normalized()
		for k in 4:
			var tip:=base+dir*(0.30-k*0.03);var r0:=0.060-k*0.012;var r1:=0.048-k*0.012
			for s in 5:
				var u:=TAU*s/5.0;var v:=TAU*(s+1)/5.0;var side:=dir.cross(Vector3.RIGHT).normalized();var up:=side.cross(dir)
				var p:=[base+(side*cos(u)+up*sin(u))*r0,base+(side*cos(v)+up*sin(v))*r0,tip+(side*cos(v)+up*sin(v))*maxf(r1,0.01),tip+(side*cos(u)+up*sin(u))*maxf(r1,0.01)]
				for q in [0,1,2,0,2,3]:branch.set_normal((p[q]-base).normalized());branch.set_color(Color(1,1,1).lerp(Color(0.55,0.5,0.55),1.0-k/4.0));branch.add_vertex(p[q])
			base=tip;dir=(dir+Vector3(sin(i*3.1+k*2.0)*0.45,0.25,cos(i*2.3+k*1.7)*0.45)).normalized()
	var dome:=SphereMesh.new();dome.radius=0.5;dome.height=0.72;dome.radial_segments=14;dome.rings=7
	var meshes:=[branch.commit(),dome];var tones:=[Color("ff5f57"),Color("ff9ac4"),Color("b36ae2"),Color("ffb04a"),Color("58d6c9")];var sets:={}
	for i in 420:
		var p:=Vector2(rng.randf_range(850,930),rng.randf_range(70,200)) if i%3 else Shape.LIGHTHOUSE+Vector2(rng.randfn(0,16),rng.randfn(0,16))
		p=p if i%2 else Vector2(snappedf(p.x,14.0),snappedf(p.y,14.0))+Vector2(rng.randfn(0,1.9),rng.randfn(0,1.9));var y:float=game.land_height(p.x,p.y);if y>Shape.SEA-1.0 or y<Shape.SEA-7.0:continue
		var key:=Vector2i(i%2,(int(p.x/14.0)+int(p.y/14.0)*3)%5);if not sets.has(key):sets[key]=[]
		sets[key].append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*rng.randf_range(0.7,2.0)),Vector3(p.x,y-0.05,p.y)))
	for key in sets:
		var mat:=StandardMaterial3D.new();mat.albedo_color=tones[key.y];mat.roughness=0.8;mat.vertex_color_use_as_albedo=key.x==0;mat.emission_enabled=true;mat.emission=tones[key.y]*0.20;_many(meshes[key.x],sets[key],110.0,mat)

func _palms()->void:
	var trunk:=SurfaceTool.new();trunk.begin(Mesh.PRIMITIVE_TRIANGLES);var leaf:=SurfaceTool.new();leaf.begin(Mesh.PRIMITIVE_TRIANGLES)
	var curve:=func(t:float)->Vector3:return Vector3(0.9*t*t,6.2*t,0.25*sin(t*3.0))
	for i in 18:
		var t0:=i/18.0;var t1:=(i+1)/18.0;var a:Vector3=curve.call(t0);var b:Vector3=curve.call(t1);var r0:=0.20-0.07*t0;var r1:=(0.20-0.07*t1)*0.86
		for s in 8:
			var u:=TAU*s/8.0;var v:=TAU*(s+1)/8.0;var p:=[a+Vector3(cos(u),0,sin(u))*r0,a+Vector3(cos(v),0,sin(v))*r0,b+Vector3(cos(v),0,sin(v))*r1,b+Vector3(cos(u),0,sin(u))*r1]
			for q in [0,2,1,0,3,2]:trunk.set_normal(Vector3(p[q].x-a.x,0,p[q].z-a.z).normalized());trunk.set_color(Color("8a6a48") if i%2 else Color("a58560"));trunk.add_vertex(p[q])
	var top:Vector3=curve.call(1.0)
	for i in 13:
		var a:=TAU*i/13.0+0.2*(i%3);var out:=Vector3(cos(a),0,sin(a));var side:=Vector3(-sin(a),0,cos(a));var lift:=0.75-0.55*(i%3)
		for k in 14:
			var spine:=func(t:float)->Vector3:return top+out*(2.9*t)+Vector3.UP*(lift*t*2.0-2.3*t*t)
			var p0:Vector3=spine.call(k/14.0);var p1:Vector3=spine.call((k+1)/14.0);var w:=0.72*sin(PI*clampf(0.10+k/15.0,0.0,1.0))
			for s in [-1.0,1.0]:
				var tip:Vector3=p1+side*s*w+out*0.22-Vector3.UP*w*0.42;var nn:Vector3=Vector3.UP+side*s*0.4
				for q in [p0,p0.lerp(p1,0.72),tip]:leaf.set_normal(nn.normalized());leaf.set_color(Color("35591f").lerp(Color("8fb343"),0.35+0.5*float(q==tip)));leaf.add_vertex(q)
	var spots:Array=[];for p in [[831.0,86.0],[833.0,113.0],[832.5,151.0],[831.0,179.0],[818.0,112.0],[816.5,152.5],[846.0,70.5],[845.0,190.0],[794.0,126.0],[795.0,145.5],[824.0,80.0],[790.0,92.0],[836.0,198.0],[834.0,210.0],[838.0,62.0],[918.0,101.0],[908.0,86.0],[818.0,26.0],[826.0,40.0]]:
		var y:float=game.land_height(p[0],p[1]);if y<Shape.SEA+0.3:continue
		spots.append(Transform3D(Basis(Vector3.UP,p[0]*1.7+p[1]).scaled(Vector3.ONE*(0.85+0.35*absf(sin(p[1])))),Vector3(p[0],y-0.1,p[1])))
	for pair in [[trunk,false],[leaf,true]]:
		var mat:=StandardMaterial3D.new();mat.vertex_color_use_as_albedo=true;mat.vertex_color_is_srgb=true;mat.roughness=0.85;if pair[1]:mat.cull_mode=BaseMaterial3D.CULL_DISABLED;mat.backlight_enabled=pair[1];mat.backlight=Color(0.20,0.28,0.08)
		_many(pair[0].commit(),spots,260.0,mat)

func _fleet()->void:
	# Dois navios atracados, um veleiro ao largo e botes de pesca.
	for s in [[Vector3(890.5,Shape.SEA,104.0),30.0,3,Color("ece2c8"),Color("1f7f86"),PI,false],[Vector3(905.5,Shape.SEA,137.0),24.0,2,Color("b4523a"),Color("f0dcae"),0.0,false]]:
		var n:=Ship.build(self,s[1],s[2],s[3],s[4],true);n.position=s[0]+Vector3.UP*0.1;n.rotation.y=s[5];boats.append({"node":n,"home":n.position,"phase":s[1],"roll":0.0})
	for s in [[Color("e8dcc0"),Color("7d2f3e"),22.0,2,62.0,0.0],[Color("a8452f"),Color("f0dcae"),18.0,1,44.0,2.6]]:
		var n:=Ship.build(self,s[2],s[3],s[0],s[1]);sailing.append({"node":n,"radius":s[4],"angle":s[5],"speed":1.9/s[4]})
	for p in [[872.0,107.8,0.1],[866.0,100.2,3.0],[860.0,128.0,0.2],[876.0,136.2,3.3],[862.0,165.6,0.0],[868.0,158.2,3.1],[852.0,150.0,1.3],[905.0,103.0,0.8],[851.0,118.0,1.5]]:
		var n:=Ship.skiff(self);n.position=Vector3(p[0],Shape.SEA+0.02,p[1]);n.rotation.y=p[2]+PI*0.5;boats.append({"node":n,"home":n.position,"phase":p[0],"roll":0.05})

func _gulls()->void:
	var body:=SurfaceTool.new();body.begin(Mesh.PRIMITIVE_TRIANGLES);var wing:=SurfaceTool.new();wing.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s in 6:
		var u:=TAU*s/6.0;var v:=TAU*(s+1)/6.0
		for k in [[-0.28,0.02,-0.05,0.085],[-0.05,0.085,0.16,0.06],[0.16,0.06,0.30,0.005]]:
			var p:=[Vector3(cos(u)*k[1],sin(u)*k[1],k[0]),Vector3(cos(v)*k[1],sin(v)*k[1],k[0]),Vector3(cos(v)*k[3],sin(v)*k[3],k[2]),Vector3(cos(u)*k[3],sin(u)*k[3],k[2])]
			for q in [0,1,2,0,2,3]:body.set_normal(Vector3(p[q].x,p[q].y,0).normalized());body.set_color(Color("f2f1ea") if k[0]<0.16 or q<2 else Color("e8a33a"));body.add_vertex(p[q])
	for q in [[Vector3(0,0.03,0.10),0],[Vector3(0.42,0.07,0.06),0],[Vector3(0,0.03,-0.10),0],[Vector3(0.42,0.07,0.06),0],[Vector3(0.40,0.05,-0.10),0],[Vector3(0,0.03,-0.10),0],[Vector3(0.42,0.07,0.06),0],[Vector3(0.86,0.0,-0.12),1],[Vector3(0.40,0.05,-0.10),0]]:wing.set_normal(Vector3.UP);wing.set_color(Color("2a2d33") if q[1] else Color("c9ced4"));wing.add_vertex(q[0])
	var mat:=StandardMaterial3D.new();mat.vertex_color_use_as_albedo=true;mat.cull_mode=BaseMaterial3D.CULL_DISABLED;mat.roughness=0.9;var bm:=body.commit();var wm:=wing.commit()
	for i in 9:
		var g:=Node3D.new();add_child(g);var b:=MeshInstance3D.new();b.mesh=bm;b.material_override=mat;b.visibility_range_end=170.0;g.add_child(b);var w:Array=[]
		for s in [1.0,-1.0]:var n:=MeshInstance3D.new();n.mesh=wm;n.material_override=mat;n.scale.x=s;n.visibility_range_end=170.0;g.add_child(n);w.append(n)
		g.scale=Vector3.ONE*1.25;gulls.append({"node":g,"wings":w,"center":[Vector3(862,24,118),Vector3(880,20,142),Vector3(912,30,96)][i%3],"radius":12.0+i*3.1,"speed":0.34-0.015*i,"phase":i*0.9})

func _people()->void:
	for s in [["villager",833.5,121.0,"Peixeira",1.5],["farmer",833.5,138.5,"Vendedor de conchas",1.5],["miller",839.5,151.0,"Carregador",4.0],["villager",836.0,104.0,"Moradora",5.0],["scout",878.0,131.5,"Vigia das Três Lanternas",3.5],["elf-ranger",826.0,132.0,"Guarda do porto",3.0],["farmer",858.0,104.0,"Pescador",3.0],["miller",862.0,162.0,"Mestre do estaleiro",3.0],["elena",806.0,93.5,"Conselheira do cais",2.0],["villager",814.0,110.0,"Hospedeira",3.5]]:
		var npc:=Node3D.new();add_child(npc);npc.position=Vector3(s[1],(DECK if s[1]>847.0 else L)+0.05,s[2]);var visual=game._new_npc(npc,s[0])
		if visual:game.register_resident(npc,visual,s[0],s[4],s[1]>847.0);_label(npc,s[3],2.5,34)
		else:npc.queue_free()
	game.build_merchant(Vector2(835.5,128.0));game.build_forge(Vector2(818.0,164.0))
	for s in [[Vector2(838,131),"Porto de Veyra",5.2,78],[Vector2(806,94),"Salão do Conselho",5.0,46],[Vector2(858,132),"Cais das Três Lanternas",3.4,44],[Shape.LIGHTHOUSE,"Farol da Guilda",8.0,54]]:
		var a:=Node3D.new();add_child(a);a.position=Vector3(s[0].x,(DECK if s[0].x>847.0 and s[0]!=Shape.LIGHTHOUSE else game.land_height(s[0].x,s[0].y)),s[0].y);_label(a,s[1],s[2],s[3])

func _label(node:Node3D,text:String,h:float,font:int)->void:
	var l:=Label3D.new();l.text=text;l.position.y=h;l.font_size=font;l.billboard=BaseMaterial3D.BILLBOARD_ENABLED;l.modulate=Color("f2dcb0");l.visibility_range_end=60.0;node.add_child(l)

func tick(dt:float,hero:Vector3)->void:
	if hero.x<640.0:return
	clock+=dt
	for b in boats:
		var n:Node3D=b.node;var t:float=clock*0.9+b.phase;n.position.y=b.home.y+sin(t)*0.07;n.rotation.z=sin(t*0.8)*(0.012+b.roll);n.rotation.x=cos(t*0.63)*(0.006+b.roll*0.5)
	for s in sailing:
		s.angle+=s.speed*dt;var c:=Vector2(932,118) if s.radius<50.0 else Vector2(1040,128);var p:=c+Vector2(cos(s.angle)*s.radius*0.55,sin(s.angle)*s.radius*1.35);var n:Node3D=s.node
		n.position=Vector3(p.x,Shape.SEA+0.05+sin(clock*0.8+s.radius)*0.12,p.y);n.rotation=Vector3(cos(clock*0.6)*0.015,atan2(-sin(s.angle)*0.55,cos(s.angle)*1.35),0.05+sin(clock*0.7)*0.02)
	for g in gulls:
		var a:float=clock*g.speed+g.phase;var n:Node3D=g.node;n.position=g.center+Vector3(cos(a)*g.radius,sin(a*1.7)*2.4,sin(a)*g.radius);n.rotation=Vector3(0,-a,-0.35)
		var flap:=sin(clock*7.0+g.phase*3.0)*(0.55 if fposmod(clock*0.23+g.phase,1.0)<0.55 else 0.06)+0.10
		g.wings[0].rotation.z=flap;g.wings[1].rotation.z=-flap
	if beam_light:beam_light.rotation.y=clock*0.45
