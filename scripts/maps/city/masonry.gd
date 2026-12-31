extends RefCounted
## Construtor de alvenaria. Junta tudo por material e guarda colisoes simples.
## UV em metros: os shaders desenham blocos, tabuas e telhas em escala real.
const MATERIALS:={"stone":0,"plaster":1,"wood":2,"floor":3,"tile":4,"slate":4,"glass":5,"iron":6,"cloth":7,"inner":1,"pave":0,"hearth":0}
const SHADER:=preload("res://scripts/maps/city/masonry.gdshader")
static var cache:Dictionary={}
var tools:Dictionary={}
var solids:Array=[]
var at:=Transform3D.IDENTITY
var ground:=0.0

static func material(key:String,tint:=Color.WHITE)->ShaderMaterial:
	var id:=key+tint.to_html()
	if not cache.has(id):
		var m:=ShaderMaterial.new();m.shader=SHADER
		m.set_shader_parameter("kind",MATERIALS[key]);m.set_shader_parameter("tint",tint)
		m.set_shader_parameter("indoor",1.0 if key in ["inner","floor","hearth"] else 0.0)
		cache[id]=m
	return cache[id]

func tool(key:String)->SurfaceTool:
	if not tools.has(key):
		var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);tools[key]=st
	return tools[key]

func quad(key:String,a:Vector3,b:Vector3,c:Vector3,d:Vector3,uv:Vector2,size:Vector2,shade:=1.0)->void:
	var st:=tool(key);var n:=((at.basis*(c-a)).cross(at.basis*(b-a))).normalized()
	var p:=[a,b,c,d];var t:=[Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1)]
	for i in [0,1,2,0,2,3]:
		var w:Vector3=at*p[i]
		st.set_normal(n);st.set_uv(uv+t[i]*size);st.set_color(Color(clampf((w.y-ground)/1.3,0.0,1.0),shade,0));st.add_vertex(w)

## Caixa com UV continuo em metros. solid cria colisao com o mesmo tamanho.
func box(key:String,center:Vector3,size:Vector3,solid:=false,turn:=Basis.IDENTITY)->void:
	var keep:=at;at=at*Transform3D(turn,center)
	var h:=size*0.5;var o:Vector2=Vector2(center.x+center.z,center.y)
	var along:=key in ["wood","floor"] and (size.y>maxf(size.x,size.z))
	quad(key,Vector3(-h.x,-h.y,h.z),Vector3(h.x,-h.y,h.z),Vector3(h.x,h.y,h.z),Vector3(-h.x,h.y,h.z),o-Vector2(h.x,h.y),Vector2(size.x,size.y))
	quad(key,Vector3(h.x,-h.y,-h.z),Vector3(-h.x,-h.y,-h.z),Vector3(-h.x,h.y,-h.z),Vector3(h.x,h.y,-h.z),o-Vector2(h.x,h.y),Vector2(size.x,size.y))
	quad(key,Vector3(h.x,-h.y,h.z),Vector3(h.x,-h.y,-h.z),Vector3(h.x,h.y,-h.z),Vector3(h.x,h.y,h.z),o-Vector2(h.z,h.y),Vector2(size.z,size.y))
	quad(key,Vector3(-h.x,-h.y,-h.z),Vector3(-h.x,-h.y,h.z),Vector3(-h.x,h.y,h.z),Vector3(-h.x,h.y,-h.z),o-Vector2(h.z,h.y),Vector2(size.z,size.y))
	quad(key,Vector3(-h.x,h.y,h.z),Vector3(h.x,h.y,h.z),Vector3(h.x,h.y,-h.z),Vector3(-h.x,h.y,-h.z),Vector2(center.x-h.x,center.z-h.z),Vector2(size.x,size.z))
	quad(key,Vector3(-h.x,-h.y,-h.z),Vector3(h.x,-h.y,-h.z),Vector3(h.x,-h.y,h.z),Vector3(-h.x,-h.y,h.z),Vector2(center.x-h.x,center.z-h.z),Vector2(size.x,size.z),0.55)
	if solid:solids.append([at,size])
	at=keep
	if along:pass

## Viga entre dois pontos.
func beam(a:Vector3,b:Vector3,w:float,t:float,key:="wood")->void:
	var d:=b-a;var y:=d.normalized();var x:=Vector3.BACK.cross(y)
	if x.length()<0.01:x=Vector3.RIGHT
	x=x.normalized()
	box(key,(a+b)*0.5,Vector3(w,d.length(),t),false,Basis(x,y,x.cross(y)))

## Parede ao longo de +X, com vaos [inicio, largura, base, altura].
func wall(key:String,length:float,y0:float,h:float,z:float,thick:float,holes:Array,solid:=true)->void:
	var x:=0.0
	for o in holes:
		if o[0]>x:box(key,Vector3((x+o[0])*0.5,y0+h*0.5,z),Vector3(o[0]-x,h,thick),solid)
		if o[2]>0.02:box(key,Vector3(o[0]+o[1]*0.5,y0+o[2]*0.5,z),Vector3(o[1],o[2],thick),solid)
		var top:float=h-o[2]-o[3]
		if top>0.02:box(key,Vector3(o[0]+o[1]*0.5,y0+h-top*0.5,z),Vector3(o[1],top,thick),solid)
		x=o[0]+o[1]
	if x<length:box(key,Vector3((x+length)*0.5,y0+h*0.5,z),Vector3(length-x,h,thick),solid)

func tri(key:String,a:Vector3,b:Vector3,c:Vector3)->void:
	var st:=tool(key);var n:=((at.basis*(c-a)).cross(at.basis*(b-a))).normalized()
	for p in [a,b,c]:
		st.set_normal(n);st.set_uv(Vector2(p.x+p.z,p.y));st.set_color(Color(1,1,0));st.add_vertex(at*p)

## Telhado de duas aguas, cumeeira em X. Cada telha de barro e uma meia-cana.
func gable_roof(length:float,depth:float,y:float,rise:float,over:=0.55,key:="tile")->void:
	var run:=depth*0.5+over;var L:=length+over*1.6;var slope:=sqrt(run*run+rise*rise)
	var drop:=rise*over/(depth*0.5+0.0001)
	var ang:=atan2(rise+drop,run)
	slope=run/cos(ang)
	var rows:=int(slope/0.34);var cols:=int(L/0.27)
	for s in [-1.0,1.0]:
		var frame:=Transform3D(Basis(Vector3(s,0,0),Vector3(0,cos(ang),s*sin(ang)*1.0),Vector3(0,-sin(ang),s*cos(ang))),Vector3(0,y+rise,0))
		var keep:=at;at=at*frame
		# base x: ao longo da cumeeira; z: desce a agua; y: para fora
		box("wood",Vector3(0,-0.02,slope*0.5),Vector3(L,0.10,slope),true)
		var st:=tool(key);var cw:=L/cols;var rh:=slope/rows
		for r in rows:
			var z0:=r*rh-0.03;var z1:=(r+1)*rh+0.05
			for c in cols:
				var cx:=-L*0.5+(c+0.5)*cw;var j:=sin(r*12.9898+c*78.233+s)*43758.5453;j=j-floorf(j)
				var pts:Array=[]
				for k in 5:
					var a:=PI*k/4.0
					pts.append(Vector2(-cos(a)*cw*0.52,sin(a)*0.075))
				for k in 4:
					var p:Vector2=pts[k];var q:Vector2=pts[k+1];var n:=Vector3(p.x+q.x,(p.y+q.y)*1.4+0.03,0).normalized()
					var v:=[Vector3(cx+p.x,0.035+p.y,z0),Vector3(cx+q.x,0.035+q.y,z0),Vector3(cx+q.x,0.085+q.y+j*0.012,z1),Vector3(cx+p.x,0.085+p.y+j*0.012,z1)]
					for i in ([0,1,2,0,2,3] if s>0 else [0,2,1,0,3,2]):
						st.set_normal((at.basis*n).normalized());st.set_uv(Vector2(j,float(r)/rows));st.set_color(Color(1.0 if v[i].z==z1 else 0.45,j,0));st.add_vertex(at*v[i])
		at=keep
	for c in int(L/0.42):
		var x:=-L*0.5+(c+0.5)*0.42;box(key,Vector3(x,y+rise+0.10,0),Vector3(0.40,0.12,0.30),false,Basis(Vector3.FORWARD,0.03*(1 if c%2 else -1)))

## Torre redonda com base alargada, ameias ou telhado conico e janelas.
func tower(center:Vector3,r:float,h:float,roof:float,sides:=16)->void:
	var keep:=at;at=at*Transform3D(Basis.IDENTITY,center)
	var rows:=[[0.0,r*1.14],[1.4,r*1.02],[1.55,r],[h-0.9,r],[h-0.45,r*1.13],[h,r*1.13]]
	for k in rows.size()-1:
		for i in sides:
			var a:=TAU*i/sides;var b:=TAU*(i+1)/sides
			var p:=Vector3(sin(a),0,cos(a));var q:=Vector3(sin(b),0,cos(b));var w:float=TAU*r/sides
			quad("stone",p*rows[k][1]+Vector3.UP*rows[k][0],q*rows[k][1]+Vector3.UP*rows[k][0],q*rows[k+1][1]+Vector3.UP*rows[k+1][0],p*rows[k+1][1]+Vector3.UP*rows[k+1][0],Vector2(i*w,rows[k][0]),Vector2(w,rows[k+1][0]-rows[k][0]))
	if roof>0.0:
		for k in 9:
			for i in sides:
				var a:=TAU*i/sides;var b:=TAU*(i+1)/sides;var r0:=r*1.32*(1.0-k/9.0);var r1:=maxf(0.02,r*1.32*(1.0-(k+1)/9.0)-0.05)
				var y0:=h+0.02+roof*k/9.0-0.05;var y1:=h+0.02+roof*(k+1)/9.0
				quad("slate",Vector3(sin(a)*r0,y0,cos(a)*r0),Vector3(sin(b)*r0,y0,cos(b)*r0),Vector3(sin(b)*r1,y1,cos(b)*r1),Vector3(sin(a)*r1,y1,cos(a)*r1),Vector2(sin(i*3.7+k)*0.5+0.5,k*0.1),Vector2.ZERO,fposmod(sin(i*7.1+k*3.3)*51.3,1.0))
		beam(Vector3(0,h+roof-0.1,0),Vector3(0,h+roof+1.3,0),0.06,0.06,"iron")
		quad("cloth",Vector3(0.03,h+roof+0.75,0),Vector3(0.95,h+roof+0.85,0),Vector3(0.95,h+roof+1.15,0),Vector3(0.03,h+roof+1.25,0),Vector2.ZERO,Vector2.ONE)
	else:
		for i in sides:
			if i%2==0:
				var a:=TAU*(i+0.5)/sides;box("stone",Vector3(sin(a)*r*1.05,h+0.35,cos(a)*r*1.05),Vector3(r*0.42,0.75,0.35),false,Basis(Vector3.UP,a))
	for i in 4:
		var a:=TAU*(i+0.5)/4.0
		for y in [h*0.42,h*0.74]:
			var t:=Basis(Vector3.UP,a);var o:Vector3=Vector3(sin(a),0,cos(a))*(r+0.01)+Vector3.UP*float(y)
			box("glass",o,Vector3(0.24,0.85,0.06),false,t);box("stone",o+Vector3.UP*0.52,Vector3(0.52,0.18,0.20),false,t);box("stone",o-Vector3.UP*0.50,Vector3(0.52,0.14,0.22),false,t)
	solids.append([at*Transform3D(Basis.IDENTITY,Vector3(0,h*0.5,0)),Vector3(r*1.75,h,r*1.75)])
	solids.append([at*Transform3D(Basis(Vector3.UP,PI/4),Vector3(0,h*0.5,0)),Vector3(r*1.75,h,r*1.75)])
	at=keep

## Muralha com base alargada, passadico e ameias; de a ate b.
func rampart(a:Vector3,b:Vector3,h:float,thick:=1.8)->void:
	var d:=(b-a)*Vector3(1,0,1);var L:=d.length();var x:=d.normalized();var keep:=at
	at=at*Transform3D(Basis(x,Vector3.UP,x.cross(Vector3.UP)),a)
	box("stone",Vector3(L*0.5,h*0.5,0),Vector3(L,h,thick),true)
	box("stone",Vector3(L*0.5,0.55,0),Vector3(L,1.1,thick+0.45))
	box("stone",Vector3(L*0.5,h-0.14,0),Vector3(L,0.28,thick+0.35))
	for s in [-1.0,1.0]:
		var n:=int(L/1.5)
		for i in n:
			box("stone",Vector3((i+0.5)*L/n,h+0.45,s*(thick*0.5-0.05)),Vector3(0.85,0.9,0.38))
			if s>0 or true:box("stone",Vector3((i+0.5)*L/n,h-0.42,s*(thick*0.5+0.11)),Vector3(0.26,0.34,0.26))
	at=keep

## Arco de aduelas de pedra no plano XY.
func arch(center:Vector3,width:float,depth:float,n:=11,thick:=0.42)->void:
	for i in n:
		var a:=PI*(i+0.5)/n;var r:=width*0.5+thick*0.5;var k:=thick*(1.35 if i==n/2 else 1.0)
		box("stone",center+Vector3(cos(a)*r,sin(a)*r,0),Vector3(k,PI*r/n*0.96,depth+(0.14 if i==n/2 else 0.0)),false,Basis(Vector3.BACK,a))

func finish(parent:Node3D,name:String,tints:Dictionary={},range_end:=0.0)->Node3D:
	var root:=Node3D.new();root.name=name;parent.add_child(root)
	for key in tools:
		var st:SurfaceTool=tools[key];st.index()
		var n:=MeshInstance3D.new();n.name=key;n.mesh=st.commit();n.material_override=material(key,tints.get(key,Color.WHITE));n.visibility_range_end=range_end
		if key in ["glass","cloth"]:n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(n)
	if not solids.is_empty():
		var body:=StaticBody3D.new();body.collision_layer=2;body.collision_mask=0;root.add_child(body)
		for s in solids:
			var c:=CollisionShape3D.new();var b:=BoxShape3D.new();b.size=s[1];c.shape=b;c.transform=s[0].orthonormalized();body.add_child(c)
	tools={};solids=[]
	return root
