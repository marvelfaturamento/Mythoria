extends RefCounted
## Casa de dois andares que se percorre por dentro: sala com lareira, cozinha,
## escada e dois quartos. Porta em +Z. Medidas pensadas para a camera do jogo.
const Masonry:=preload("res://scripts/maps/city/masonry.gd")
const Assets:=preload("res://scripts/maps/expansion_assets.gd")
const Magic:=preload("res://scripts/effects/magic_fx.gd")
const W:=11.0
const D:=9.0
const H1:=3.5
const H2:=3.1
const PLASTERS:=[Color("ffffff"),Color("f0d9b0"),Color("e8c6a4"),Color("d9dcc8"),Color("f3e3c6")]

## Devolve {root, inside}: inside so aparece com o heroi por perto.
static func build(parent:Node3D,index:int)->Dictionary:
	var m:=Masonry.new();var x0:=-W*0.5
	var door:=[W*0.5-0.75,1.5,0.0,2.45]
	var win1:=[1.6,1.1,1.0,1.35];var win2:=[W-2.7,1.1,1.0,1.35]
	# Terreo de pedra por fora, reboco por dentro.
	m.box("pave",Vector3(0,-0.15,0),Vector3(W+0.5,0.62,D+0.5),true)
	m.box("floor",Vector3(0,0.19,0),Vector3(W-0.7,0.06,D-0.7))
	var base:=0.20
	var sides:=[[Transform3D(Basis.IDENTITY,Vector3(x0,base,D*0.5)),W,[win1,door,win2],1.0],[Transform3D(Basis(Vector3.UP,PI),Vector3(-x0,base,-D*0.5)),W,[[2.0,1.1,1.0,1.35],[W-3.4,1.1,1.0,1.35]],1.0],
		[Transform3D(Basis(Vector3.UP,PI*0.5),Vector3(-x0,base,D*0.5)),D,[[2.2,1.1,1.0,1.35],[5.6,1.1,1.0,1.35]],1.0],[Transform3D(Basis(Vector3.UP,-PI*0.5),Vector3(x0,base,-D*0.5)),D,[[1.6,1.1,1.0,1.35]],1.0]]
	for s in sides:
		m.at=s[0];m.wall("stone",s[1],0,H1,-0.14,0.28,s[2]);m.wall("inner",s[1]-0.56,0,H1-0.02,-0.31,0.06,s[2].map(func(o):return [o[0]-0.28,o[1],o[2],o[3]]),false) if false else m.wall("inner",s[1],0,H1-0.02,-0.31,0.06,s[2],false)
		for o in s[2]:_opening(m,o,o[2]<0.1)
	m.at=Transform3D.IDENTITY
	# Cunhais de pedra alternados.
	for cx in [-1.0,1.0]:
		for cz in [-1.0,1.0]:
			for k in 9:
				var long:=k%2==0
				m.box("stone",Vector3(cx*(W*0.5-(0.24 if long else 0.13)),base+0.2+k*0.39,cz*(D*0.5-(0.13 if long else 0.24))),Vector3(0.62 if long else 0.40,0.36,0.40 if long else 0.62))
	# Andar de cima avanca sobre cachorros de madeira.
	var y2:=base+H1;var j:=0.30;var W2:=W+j*2;var D2:=D+j*2
	_upper_floor(m,y2)
	for i in 9:
		var bx:=-W*0.5+0.3+i*(W-0.6)/8.0
		for cz in [-1.0,1.0]:m.box("wood",Vector3(bx,y2-0.05,cz*(D*0.5+0.12)),Vector3(0.20,0.24,0.62))
	var w3:=[1.5,1.2,0.95,1.25];var w4:=[W2*0.5-0.6,1.2,0.95,1.25];var w5:=[W2-2.7,1.2,0.95,1.25]
	var upper:=[[Transform3D(Basis.IDENTITY,Vector3(-W2*0.5,y2+0.16,D2*0.5)),W2,[w3,w4,w5]],[Transform3D(Basis(Vector3.UP,PI),Vector3(W2*0.5,y2+0.16,-D2*0.5)),W2,[w3,w5]],
		[Transform3D(Basis(Vector3.UP,PI*0.5),Vector3(W2*0.5,y2+0.16,D2*0.5)),D2,[[D2*0.5-0.6,1.2,0.95,1.25]]],[Transform3D(Basis(Vector3.UP,-PI*0.5),Vector3(-W2*0.5,y2+0.16,-D2*0.5)),D2,[[D2*0.5-0.6,1.2,0.95,1.25]]]]
	for s in upper:
		m.at=s[0];m.wall("plaster",s[1],0,H2,-0.12,0.20,s[2]);m.wall("inner",s[1],0,H2,-0.25,0.05,s[2],false)
		for o in s[2]:_opening(m,o,false)
		_frame(m,s[1],s[2],index)
	m.at=Transform3D.IDENTITY
	var top:=y2+0.16+H2;var rise:=3.0+0.25*(index%3)
	m.box("inner",Vector3(0,top-0.03,0),Vector3(W2-0.4,0.08,D2-0.4),true)
	for i in 6:m.box("wood",Vector3(-W2*0.5+0.9+i*(W2-1.8)/5.0,top-0.17,0),Vector3(0.20,0.22,D2-0.45))
	for s in [-1.0,1.0]:
		var gx:float=s*(W2*0.5-0.10)
		if s>0:m.tri("plaster",Vector3(gx,top,D2*0.5),Vector3(gx,top,-D2*0.5),Vector3(gx,top+rise,0))
		else:m.tri("plaster",Vector3(gx,top,-D2*0.5),Vector3(gx,top,D2*0.5),Vector3(gx,top+rise,0))
		var o:float=gx+s*0.07
		m.beam(Vector3(o,top+0.05,-D2*0.5),Vector3(o,top+0.05,D2*0.5),0.24,0.14);m.beam(Vector3(o,top,0),Vector3(o,top+rise-0.1,0),0.22,0.14)
		for z in [-1.0,1.0]:m.beam(Vector3(o,top+0.1,z*D2*0.30),Vector3(o,top+rise*0.55,z*0.15),0.18,0.12);m.beam(Vector3(o+s*0.45,top-0.45,z*(D2*0.5+0.5)),Vector3(o+s*0.45,top+rise+0.08,0),0.20,0.14)
	m.gable_roof(W2,D2,top,rise)
	# Chamine atravessa os dois andares, sobre a lareira.
	var hx:=-W*0.5+0.62
	m.box("stone",Vector3(-W2*0.5-0.10,(top+rise+0.9)*0.5,-1.6),Vector3(0.95,top+rise+0.9,1.5),true)
	m.box("stone",Vector3(-W2*0.5-0.10,top+rise+0.95,-1.6),Vector3(1.2,0.22,1.75))
	for z in [-0.35,0.35]:m.box("tile",Vector3(-W2*0.5-0.10,top+rise+1.25,-1.6+z),Vector3(0.3,0.45,0.3))
	_hearth(m,hx,base)
	_partitions(m,base,y2)
	_stairs(m,base,y2)
	# Porta aberta, com ferragens, e marquise.
	m.at=Transform3D(Basis(Vector3.UP,-1.95),Vector3(-0.72,base,D*0.5-0.05))
	for i in 5:m.box("wood",Vector3(0.14+i*0.285,1.2,0),Vector3(0.275,2.36,0.08))
	for y in [0.45,1.95]:m.box("iron",Vector3(0.62,y,0.05),Vector3(1.15,0.09,0.03))
	m.at=Transform3D.IDENTITY
	m.box("stone",Vector3(0,-1.35,0),Vector3(W+0.3,2.1,D+0.3),true)
	# Degraus descem ate alcancar o terreno; os que sobram ficam enterrados.
	for i in 9:m.box("pave",Vector3(0,-0.02-i*0.20-0.5,D*0.5+0.65+i*0.36),Vector3(2.3,1.30,0.95 if i==0 else 0.40),true)
	for s in [-1.0,1.0]:m.beam(Vector3(s*1.05,base+2.35,D*0.5+0.05),Vector3(s*1.05,base+2.95,D*0.5+0.95),0.13,0.13)
	m.at=Transform3D(Basis(Vector3.RIGHT,0.42),Vector3(0,base+3.02,D*0.5+0.52));m.box("wood",Vector3.ZERO,Vector3(2.7,0.07,1.25))
	for r in 4:
		for c in 10:m.box("tile",Vector3(-1.22+c*0.271,0.07+r*0.004,-0.45+r*0.30),Vector3(0.25,0.06,0.36),false,Basis(Vector3.RIGHT,0.10))
	m.at=Transform3D.IDENTITY
	var root:=m.finish(parent,"Casa%d"%index,{"plaster":PLASTERS[index%PLASTERS.size()],"tile":[Color.WHITE,Color("e8d8d0"),Color("ffe2c8")][index%3]})
	var inside:=Node3D.new();inside.name="Interior";root.add_child(inside)
	_furnish(inside,base,y2,hx,index)
	return {"root":root,"inside":inside,"smoke":Vector3(-W2*0.5-0.10,top+rise+1.6,-1.6)}

## Moldura, peitoril, folhas de madeira e vidro aceso; portas ganham batente.
static func _opening(m:Masonry,o:Array,door:bool)->void:
	var c:float=o[0]+o[1]*0.5
	for s in [-1.0,1.0]:m.box("wood",Vector3(c+s*(o[1]*0.5+0.02),o[2]+o[3]*0.5,-0.10),Vector3(0.14,o[3]+0.1,0.42))
	m.box("wood",Vector3(c,o[2]+o[3]+0.05,-0.10),Vector3(o[1]+0.42,0.20,0.46))
	if door:return
	m.box("stone",Vector3(c,o[2]-0.07,0.04),Vector3(o[1]+0.36,0.14,0.42))
	m.box("glass",Vector3(c,o[2]+o[3]*0.5,-0.12),Vector3(o[1]-0.1,o[3]-0.04,0.03))
	m.box("wood",Vector3(c,o[2]+o[3]*0.5,-0.09),Vector3(0.07,o[3],0.08));m.box("wood",Vector3(c,o[2]+o[3]*0.55,-0.09),Vector3(o[1],0.07,0.08))
	for s in [-1.0,1.0]:
		for k in 3:m.box("wood",Vector3(c+s*(o[1]*0.5+0.16+k*0.165),o[2]+o[3]*0.5,0.055),Vector3(0.155,o[3]+0.02,0.045))
		for y in [0.2,0.8]:m.box("iron",Vector3(c+s*(o[1]*0.5+0.32),o[2]+o[3]*y,0.085),Vector3(0.50,0.055,0.02))

## Enxaimel aparente, sem cruzar as janelas.
static func _frame(m:Masonry,L:float,holes:Array,index:int)->void:
	for y in [0.10,H2-0.10]:m.box("wood",Vector3(L*0.5,y,0.03),Vector3(L+0.06,0.24,0.16))
	var posts:=[0.10,L-0.10]
	for o in holes:posts.append(o[0]-0.62);posts.append(o[0]+o[1]+0.62)
	posts.sort()
	for x in posts:m.box("wood",Vector3(x,H2*0.5,0.03),Vector3(0.20,H2,0.15))
	for i in posts.size()-1:
		var a:float=posts[i]+0.12;var b:float=posts[i+1]-0.12;var open:=false
		for o in holes:
			if o[0]<b and o[0]+o[1]>a:open=true
		if b-a<0.45:continue
		if open:
			m.beam(Vector3(a,0.22,0.03),Vector3((a+b)*0.5,0.80,0.03),0.14,0.12);m.beam(Vector3(b,0.22,0.03),Vector3((a+b)*0.5,0.80,0.03),0.14,0.12)
		elif (i+index)%2:m.beam(Vector3(a,0.2,0.03),Vector3(b,H2-0.2,0.03),0.17,0.12)
		else:m.beam(Vector3(b,0.2,0.03),Vector3(a,H2-0.2,0.03),0.17,0.12)

const HOLE:=[1.35,4.95,-4.05,-2.75] # vao da escada: x0,x1,z0,z1
static func _upper_floor(m:Masonry,y:float)->void:
	var e:=W*0.5-0.1;var f:=D*0.5-0.1
	for r in [[-e,HOLE[0],-f,f],[HOLE[0],HOLE[1],HOLE[3],f],[HOLE[0],HOLE[1],-f,HOLE[2]],[HOLE[1],e,-f,f]]:
		var s:=Vector3(r[1]-r[0],0.16,r[3]-r[2]);var c:=Vector3((r[0]+r[1])*0.5,y+0.08,(r[2]+r[3])*0.5)
		if s.x<0.02 or s.z<0.02:continue
		m.box("floor",c,s,true)
	m.box("wood",Vector3(0,y+0.02,D*0.5+0.18),Vector3(W+0.6,0.30,0.34));m.box("wood",Vector3(0,y+0.02,-D*0.5-0.18),Vector3(W+0.6,0.30,0.34))
	for s in [-1.0,1.0]:m.box("wood",Vector3(s*(W*0.5+0.18),y+0.02,0),Vector3(0.34,0.30,D+0.6))
	for i in 7:
		var x:=-W*0.5+0.8+i*(W-1.6)/6.0
		if x>HOLE[0]-0.1 and x<HOLE[1]+0.1:m.box("wood",Vector3(x,y-0.11,(HOLE[3]+f)*0.5),Vector3(0.20,0.24,f-HOLE[3]))
		else:m.box("wood",Vector3(x,y-0.11,0),Vector3(0.20,0.24,D-0.6))

static func _stairs(m:Masonry,base:float,y2:float)->void:
	var n:=16;var x0:=5.05;var x1:=1.45;var rise:=y2+0.16-base;var z:float=(HOLE[2]+HOLE[3])*0.5
	for i in n:
		var t:=float(i)/n;var x:=lerpf(x0,x1,t+0.5/n);var y:=base+rise*float(i+1)/n
		m.box("floor",Vector3(x,y-0.03,z),Vector3((x0-x1)/n+0.05,0.06,1.22));m.box("wood",Vector3(x+(x0-x1)/n*0.5,y-rise/n*0.5-0.03,z),Vector3(0.04,rise/n,1.18))
	var a:=Vector3(x0,base,z);var b:=Vector3(x1,base+rise,z);var d:=b-a;var ang:=atan2(d.y,-d.x)
	m.solids.append([Transform3D(Basis(Vector3.FORWARD,ang),(a+b)*0.5-Vector3(sin(ang),cos(ang),0)*0.12*Vector3(1,1,0)),Vector3(d.length()+0.25,0.22,1.25)])
	for s in [HOLE[3]+0.05]:
		m.beam(Vector3(x0,base+0.95,s),Vector3(x1,base+rise+0.95,s),0.09,0.09)
		for i in 9:
			var t:=i/8.0;var q:=a.lerp(b,t);m.box("wood",Vector3(q.x,q.y+0.47,s),Vector3(0.06,0.95,0.06))
	# guarda-corpo em cima
	m.box("wood",Vector3((HOLE[0]+HOLE[1])*0.5+0.3,y2+1.05,HOLE[3]+0.08),Vector3(HOLE[1]-HOLE[0]-0.4,0.09,0.09))
	for i in 10:m.box("wood",Vector3(HOLE[0]+0.7+i*0.33,y2+0.6,HOLE[3]+0.08),Vector3(0.05,0.9,0.05))

static func _partitions(m:Masonry,base:float,y2:float)->void:
	# Sala a esquerda, cozinha a direita, com passagem larga.
	m.at=Transform3D(Basis(Vector3.UP,PI*0.5),Vector3(1.05,base,D*0.5-0.3))
	m.wall("inner",6.6,0,H1-0.02,0,0.18,[[1.9,2.1,0.0,2.5]])
	for x in [1.86,4.04]:m.box("wood",Vector3(x,1.25,0),Vector3(0.16,2.5,0.28))
	m.box("wood",Vector3(2.95,2.56,0),Vector3(2.4,0.2,0.30))
	# Dois quartos em cima, abrindo para o corredor da escada.
	m.at=Transform3D(Basis.IDENTITY,Vector3(-W*0.5+0.1,y2+0.16,-1.55))
	m.wall("inner",W-0.2,0,H2-0.05,0,0.16,[[2.0,1.25,0.0,2.3],[7.6,1.25,0.0,2.3]])
	for x in [1.96,3.29,7.56,8.89]:m.box("wood",Vector3(x,1.15,0),Vector3(0.14,2.3,0.26))
	m.at=Transform3D(Basis(Vector3.UP,PI*0.5),Vector3(0.0,y2+0.16,D*0.5+0.1))
	m.wall("inner",6.1,0,H2-0.05,0,0.16,[])
	m.at=Transform3D.IDENTITY

static func _hearth(m:Masonry,hx:float,base:float)->void:
	var z:=-1.6
	for s in [-1.0,1.0]:m.box("hearth",Vector3(hx,base+0.75,z+s*0.98),Vector3(0.75,1.5,0.42),true)
	m.box("wood",Vector3(hx+0.06,base+1.62,z),Vector3(0.95,0.22,2.65));m.box("hearth",Vector3(hx-0.06,base+2.55,z),Vector3(0.62,1.75,1.9))
	m.box("hearth",Vector3(hx+0.28,base+0.06,z),Vector3(1.45,0.14,2.5));m.box("iron",Vector3(hx-0.30,base+0.75,z),Vector3(0.06,1.4,1.6))
	for i in 3:m.beam(Vector3(hx-0.05+i*0.12,base+0.24+0.09*(i%2),z-0.45),Vector3(hx+0.05-i*0.04,base+0.26+0.09*(i%2),z+0.45),0.14,0.14)

static func _prop(parent:Node3D,id:String,p:Vector3,h:float,yaw:=0.0,solid:=false)->Node3D:
	var n:=Assets.spawn(parent,"props",id+".gltf",p,h,yaw,solid)
	return n

static func _furnish(root:Node3D,base:float,y2:float,hx:float,index:int)->void:
	var f:=base+0.03;var u:=y2+0.17
	var own:=Masonry.new()
	# Sala: mesa de jantar posta, cadeiras, estante, tapete, bau.
	if not _prop(root,"Table_Large",Vector3(-1.75,f,1.35),0.86,PI*0.5,true):_table(own,Vector3(-1.75,f,1.35),1.1,2.2)
	for s in [[-0.95,0.75,-PI*0.5],[-0.95,1.95,-PI*0.5],[-2.55,0.75,PI*0.5],[-2.55,1.95,PI*0.5]]:
		if not _prop(root,"Chair_1",Vector3(s[0],f,s[1]),1.05,s[2]):_chair(own,Vector3(s[0],f,s[1]),s[2])
	for s in [[-1.45,0.75],[-1.45,1.95],[-2.05,0.75],[-2.05,1.95]]:_prop(root,"Table_Plate",Vector3(s[0],f+0.87,s[1]),0.017)
	_prop(root,"CandleStick_Triple",Vector3(-1.75,f+0.87,1.35),0.42);_prop(root,"Mug",Vector3(-1.38,f+0.87,1.05),0.13);_prop(root,"Mug",Vector3(-2.1,f+0.87,1.62),0.13)
	_prop(root,"Bookcase_2",Vector3(-4.9,f,1.6),2.1,PI*0.5,true);_prop(root,"Chest_Wood",Vector3(-4.75,f,3.4),0.62,PI*0.5,true);_prop(root,"Chandelier",Vector3(-1.75,base+2.55,1.35),0.75)
	own.box("cloth",Vector3(-3.55,f+0.012,-1.6),Vector3(1.9,0.02,2.3))
	if not _prop(root,"Bench",Vector3(-2.5,f,-1.6),0.55,PI*0.5):_table(own,Vector3(-2.5,f,-1.6),0.4,1.6,0.45)
	# Cozinha: bancada, fogao de pedra, caldeirao, barris e prateleiras.
	own.box("hearth",Vector3(4.55,f+0.44,2.1),Vector3(0.95,0.88,3.2),true);own.box("wood",Vector3(4.53,f+0.92,2.1),Vector3(1.05,0.08,3.3))
	own.box("iron",Vector3(4.06,f+0.42,2.9),Vector3(0.03,0.5,0.62));own.box("iron",Vector3(4.55,f+0.98,2.9),Vector3(0.6,0.04,0.6))
	_prop(root,"Pot_1",Vector3(4.55,f+1.0,2.9),0.34);_prop(root,"Cauldron",Vector3(hx+0.35,f+0.32,-1.6),0.55)
	_prop(root,"Bucket_Wooden_1",Vector3(4.5,f+0.96,1.1),0.32);_prop(root,"Carrot",Vector3(4.45,f+0.97,1.8),0.07)
	_prop(root,"Barrel",Vector3(1.75,f,3.6),0.95,0,true);_prop(root,"Barrel_Apples",Vector3(2.65,f,3.7),0.9,0,true);_prop(root,"FarmCrate_Carrot",Vector3(1.75,f,2.75),0.4)
	for b in [["BookGroup_Medium_1",0.98,1.45],["BookGroup_Medium_2",1.36,1.75],["BookGroup_Medium_3",0.60,1.70],["BookGroup_Small_1",1.36,1.35]]:_prop(root,b[0],Vector3(-4.88,f+b[1],b[2]),0.26,PI*0.5)
	_prop(root,"Banner_2_Cloth",Vector3(0.93,f+0.95,-3.0),1.7,-PI*0.5);_prop(root,"Cabinet",Vector3(2.4,f,-0.2),1.95,PI*0.5 if false else 0.0,true)
	_prop(root,"Pot_1",Vector3(4.6,f+0.97,3.6),0.26);_prop(root,"Bottle_1",Vector3(4.7,f+0.97,1.5),0.30);_prop(root,"Vase_2",Vector3(hx+0.05,f+1.72,-0.75),0.34);_prop(root,"CandleStick",Vector3(hx+0.05,f+1.72,-2.45),0.26)
	_prop(root,"Lantern_Wall",Vector3(-0.9,f+1.9,3.95),0.42,PI)
	_prop(root,"Shelf_Small_Bottles",Vector3(5.0,f+1.55,0.4),0.55,-PI*0.5);_prop(root,"Peg_Rack",Vector3(3.2,f+1.75,4.02),0.30,PI)
	# Quartos.
	for s in [[-3.6,2.6,0.0],[3.3,2.6,0.0]]:
		if not _prop(root,"Bed_Twin1" if s[0]<0 else "Bed_Twin2",Vector3(s[0],u,s[1]),1.05,PI,true):_bed(own,Vector3(s[0],u,s[1]))
		_prop(root,"Nightstand_Shelf",Vector3(s[0]+1.35,u,3.75),0.68,PI);_prop(root,"CandleStick",Vector3(s[0]+1.35,u+0.68,3.75),0.24)
	_prop(root,"Cabinet",Vector3(-0.75,u,-0.95),1.95,-PI*0.5 if false else 0.0,true);_prop(root,"Cabinet",Vector3(0.85,u,1.2),1.95,PI*0.5,true)
	_prop(root,"BookStand",Vector3(4.6,u,0.3),1.15,-PI*0.75);_prop(root,"Chest_Wood",Vector3(-3.6,u,0.9),0.6,0,true)
	own.box("cloth",Vector3(-2.2,u+0.012,2.4),Vector3(1.4,0.02,2.0));own.box("cloth",Vector3(1.75,u+0.012,2.4),Vector3(1.3,0.02,2.0))
	own.finish(root,"MoveisFixos",{"cloth":[Color("ffffff"),Color(0.35,0.75,1.4),Color(0.45,1.7,0.8)][index%3]})
	var fire:=Magic.flame(root,Color("ff8a2e"),0.42,true);fire.position=Vector3(hx+0.02,base+0.36,-1.6)
	for l in [[Vector3(hx+0.9,base+1.3,-1.3),Color("ff9a48"),2.6,8.5],[Vector3(3.2,base+2.6,1.5),Color("ffc27a"),1.2,6.5],[Vector3(-0.2,u+2.2,1.2),Color("ffc27a"),1.2,8.0]]:
		var lamp:=OmniLight3D.new();lamp.position=l[0];lamp.light_color=l[1];lamp.light_energy=l[2];lamp.omni_range=l[3];lamp.omni_attenuation=1.2;root.add_child(lamp)
	for body in root.find_children("*","StaticBody3D",true,false):body.collision_layer=2

static func _table(m:Masonry,p:Vector3,w:float,d:float,h:=0.84)->void:
	m.box("wood",p+Vector3.UP*h,Vector3(w,0.08,d),true)
	for x in [-1.0,1.0]:
		for z in [-1.0,1.0]:m.box("wood",p+Vector3(x*(w*0.5-0.08),h*0.5,z*(d*0.5-0.1)),Vector3(0.09,h,0.09))
static func _chair(m:Masonry,p:Vector3,yaw:float)->void:
	var keep:=m.at;m.at=m.at*Transform3D(Basis(Vector3.UP,yaw),p)
	m.box("wood",Vector3(0,0.46,0),Vector3(0.44,0.05,0.44));m.box("wood",Vector3(0,0.82,-0.2),Vector3(0.42,0.36,0.04))
	for x in [-0.19,0.19]:
		for z in [-0.19,0.19]:m.box("wood",Vector3(x,0.5 if z<0 else 0.23,z),Vector3(0.05,1.0 if z<0 else 0.46,0.05))
	m.at=keep
static func _bed(m:Masonry,p:Vector3)->void:
	m.box("wood",p+Vector3(0,0.28,0),Vector3(1.35,0.26,2.2),true);m.box("plaster",p+Vector3(0,0.48,0),Vector3(1.22,0.20,2.05));m.box("cloth",p+Vector3(0,0.56,-0.35),Vector3(1.32,0.12,1.4))
	m.box("wood",p+Vector3(0,0.65,1.1),Vector3(1.4,1.0,0.09));m.box("plaster",p+Vector3(0,0.63,0.75),Vector3(0.85,0.14,0.42))
