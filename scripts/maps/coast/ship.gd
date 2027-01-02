extends RefCounted
## Navio de casco trincado com conves, castelo de popa, mastros, velas cheias,
## cordame e lanternas. Proa em +Z, linha d'agua em y=0.
const Masonry:=preload("res://scripts/maps/city/masonry.gd")
const SAIL:=preload("res://scripts/maps/coast/sail.gdshader")

static func cloth(base:Color,mark:Color,stripes:=0.0,crest:=false,wind:=0.06)->ShaderMaterial:
	var m:=ShaderMaterial.new();m.shader=SAIL;m.set_shader_parameter("base",base);m.set_shader_parameter("stripe",mark);m.set_shader_parameter("stripes",stripes);m.set_shader_parameter("crest",1.0 if crest else 0.0);m.set_shader_parameter("wind",wind);return m

## Pano curvo entre quatro cantos; belly empurra o meio na direcao out.
static func sheet(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,d:Vector3,out:Vector3,belly:float,n:=10)->void:
	var at:=func(u:float,v:float)->Vector3:return a.lerp(b,u).lerp(d.lerp(c,u),v)+out*belly*sin(PI*u)*(0.30+0.70*sin(PI*clampf(v*0.86+0.10,0.0,1.0)))
	for i in n:
		for j in n:
			for k in [[0,0],[1,0],[0,1],[1,0],[1,1],[0,1]]:
				var u:=float(i+k[0])/n;var v:=float(j+k[1])/n;var e:=0.02
				var nn:Vector3=(at.call(u+e,v)-at.call(u-e,v)).cross(at.call(u,v+e)-at.call(u,v-e)).normalized()
				st.set_normal(nn if nn.dot(out)>0 else -nn);st.set_uv(Vector2(u,v));st.add_vertex(at.call(u,v))

static func hull(m:Masonry,L:float,B:float,H:float,draft:float)->Callable:
	# Meia boca e altura da borda ao longo do comprimento (0 popa, 1 proa).
	var half:=func(t:float)->float:return B*0.5*(pow(clampf(1.0-pow(maxf(0.0,(t-0.42)/0.58),2.3),0.0,1.0),0.9) if t>0.42 else 0.80+0.20*sin(PI*0.5*t/0.42))
	var sheer:=func(t:float)->float:return H*(1.0+0.42*pow(maxf(0.0,(t-0.5)*2.0),2.0)+0.20*pow(maxf(0.0,(0.5-t)*2.0),2.0))
	var N:=26;var M:=8;var st:=m.tool("floor")
	var at:=func(i:int,j:int,s:float)->Vector3:
		var t:=float(i)/N;var v:=float(j)/M;var w:float=half.call(t);var top:float=sheer.call(t);var keel:=-draft*(1.0-pow(maxf(0.0,(t-0.72)/0.28),2.0)*0.85)
		return Vector3(s*w*pow(sin(v*PI*0.5),0.55)*(1.0+0.05*v),lerpf(keel,top,pow(v,1.35)),(t-0.5)*L+pow(maxf(0.0,(t-0.75)/0.25),2.0)*v*L*0.05)
	for s in [-1.0,1.0]:
		for i in N:
			for j in M:
				var q:=[at.call(i,j,s),at.call(i+1,j,s),at.call(i+1,j+1,s),at.call(i,j+1,s)];var nn:Vector3=(q[1]-q[0]).cross(q[3]-q[0])
				if nn.length()<0.0001:nn=(q[2]-q[1]).cross(q[3]-q[1])
				nn=nn.normalized();nn=nn if nn.x*s>0 else -nn
				var order:=[0,1,2,0,2,3] if s<0 else [0,2,1,0,3,2]
				for k in order:st.set_normal((m.at.basis*nn).normalized());st.set_uv(Vector2(q[k].z,q[k].y*1.15));st.set_color(Color(1,0.55+0.45*clampf((q[k].y+0.2)/H,0.0,1.0),0));st.add_vertex(m.at*q[k])
			# Verdugo e borda.
			for band in [[1.0,0.13,0.16],[0.80,0.10,0.10]]:
				var a:Vector3=at.call(i,int(M*band[0]),s);var b:Vector3=at.call(i+1,int(M*band[0]),s);m.beam(a,b,band[1],band[2])
	var a0:Vector3=at.call(0,M,1.0) # painel da popa
	m.quad("floor",Vector3(-a0.x,-draft*0.4,a0.z),Vector3(a0.x,-draft*0.4,a0.z),Vector3(a0.x,a0.y,a0.z),Vector3(-a0.x,a0.y,a0.z),Vector2.ZERO,Vector2(a0.x*2.0,a0.y+draft*0.4))
	m.quad("floor",Vector3(a0.x,-draft*0.4,a0.z),Vector3(-a0.x,-draft*0.4,a0.z),Vector3(-a0.x,a0.y,a0.z),Vector3(a0.x,a0.y,a0.z),Vector2.ZERO,Vector2(a0.x*2.0,a0.y+draft*0.4))
	return half

static func build(parent:Node3D,L:float,masts:int,base:Color,mark:Color,solid:=false)->Node3D:
	var root:=Node3D.new();root.name="Navio";parent.add_child(root)
	var m:=Masonry.new();m.ground=-50.0;var B:=L*0.27;var H:=L*0.105;var half:=hull(m,L,B,H,L*0.055)
	var deck:=H*0.62
	for i in 22:
		var t:=(i+0.5)/22.0;var w:float=half.call(t)*1.90
		if w>0.3:m.box("floor",Vector3(0,deck,(t-0.5)*L),Vector3(w,0.10,L/22.0+0.01),solid)
	# Castelo de popa com janelas acesas e varanda.
	var W:float=half.call(0.12)*1.86;var back:=-L*0.5+L*0.12
	m.box("floor",Vector3(0,deck+H*0.45,back),Vector3(W,H*0.9,L*0.22),solid);m.box("wood",Vector3(0,deck+H*0.93,back),Vector3(W+0.3,0.14,L*0.24))
	for x in [-0.30,0.0,0.30]:
		m.box("glass",Vector3(x*W,deck+H*0.45,back-L*0.111),Vector3(W*0.18,H*0.42,0.05));m.box("wood",Vector3(x*W,deck+H*0.20,back-L*0.115),Vector3(W*0.24,0.10,0.14))
		m.box("wood",Vector3(x*W*0.9,deck+H*0.42,back+L*0.112),Vector3(W*0.16,H*0.66,0.08))
	for s in [-1.0,1.0]:
		for i in 6:m.box("wood",Vector3(s*(W*0.5),deck+H*1.18,back-L*0.10+i*L*0.04),Vector3(0.09,H*0.42,0.09))
		m.box("wood",Vector3(s*W*0.5,deck+H*1.40,back),Vector3(0.14,0.10,L*0.22))
	for i in 6:m.box("wood",Vector3(W*0.40-i*0.02,deck+0.12+i*H*0.15,back+L*0.20-i*L*0.014),Vector3(W*0.18,0.08,L*0.02))
	# Roda do leme, escotilha, carga e ancora.
	for i in 8:var a:=TAU*i/8.0;m.beam(Vector3(0,deck+H*1.35,back+L*0.03),Vector3(cos(a)*H*0.30,deck+H*1.35+sin(a)*H*0.30,back+L*0.03),0.05,0.05)
	m.box("wood",Vector3(0,deck+0.16,L*0.03),Vector3(B*0.34,0.26,L*0.11));m.box("iron",Vector3(0,deck+0.31,L*0.03),Vector3(B*0.28,0.03,L*0.09))
	m.box("iron",Vector3(half.call(0.86)*1.05,H*0.55,L*0.37),Vector3(0.10,H*0.6,0.16));m.box("iron",Vector3(half.call(0.86)*1.05,H*0.28,L*0.37),Vector3(0.10,0.12,H*0.55))
	m.beam(Vector3(0,H*1.05,L*0.44),Vector3(0,H*2.0,L*0.70),L*0.014,L*0.014) # gurupes
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);var spots:Array={1:[0.02],2:[-0.14,0.18],3:[-0.24,0.02,0.26]}[masts]
	for k in spots.size():
		var z:float=spots[k]*L;var tall:float=L*(0.74 if k==spots.size()/2 else 0.62);var r:=L*0.011
		m.beam(Vector3(0,deck,z),Vector3(0,deck+tall*0.6,z),r*2.0,r*2.0);m.beam(Vector3(0,deck+tall*0.55,z),Vector3(0,deck+tall,z),r*1.3,r*1.3)
		m.box("wood",Vector3(0,deck+tall*0.60,z),Vector3(L*0.055,0.12,L*0.055));m.box("wood",Vector3(0,deck+tall*0.63,z),Vector3(L*0.06,0.05,L*0.06))
		var rows:=[[0.13,0.50,0.215],[0.53,0.77,0.175],[0.79,0.95,0.125]]
		for q in rows:
			var w:float=q[2]*L;var y0:float=deck+tall*q[0];var y1:float=deck+tall*q[1];m.beam(Vector3(-w*1.08,y1,z+r*1.5),Vector3(w*1.08,y1,z+r*1.5),r*1.1,r*1.1)
			sheet(st,Vector3(-w,y1,z+r*2.6),Vector3(w,y1,z+r*2.6),Vector3(w*1.06,y0,z+r*3.0),Vector3(-w*1.06,y0,z+r*3.0),Vector3(0,-0.10,1.0),L*0.060)
		for s in [-1.0,1.0]:
			for o in [-0.035,0.0,0.035]:m.beam(Vector3(s*half.call(0.5+spots[k])*0.99,H*0.98,z+o*L),Vector3(0,deck+tall*0.60,z),0.035,0.035)
			for i in 7:
				var f:=0.12+i*0.12;var p:=Vector3(s*half.call(0.5+spots[k])*0.99,H*0.98,z).lerp(Vector3(0,deck+tall*0.60,z),f);m.box("wood",p,Vector3(0.03,0.03,L*0.07*(1.0-f)))
		m.beam(Vector3(0,deck+tall*0.97,z),Vector3(0,H*1.9 if k==spots.size()-1 else deck,L*0.68 if k==spots.size()-1 else z+L*0.22),0.03,0.03)
		sheet(st,Vector3(0,deck+tall+0.1,z),Vector3(0,deck+tall+L*0.05,z-0.01),Vector3(0,deck+tall+L*0.03,z+L*0.10),Vector3(0,deck+tall+L*0.02,z+L*0.10),Vector3.RIGHT,0.12,4)
	sheet(st,Vector3(0,H*1.95,L*0.66),Vector3(0,deck+L*0.48,spots[-1]*L+L*0.02),Vector3(0,deck+L*0.10,spots[-1]*L+L*0.05),Vector3(0,H*1.5,L*0.56),Vector3.RIGHT,L*0.03)
	for s in [-1.0,1.0]:m.box("iron",Vector3(s*W*0.42,deck+H*1.55,back-L*0.10),Vector3(0.06,H*0.5,0.06));m.box("glass",Vector3(s*W*0.42,deck+H*1.90,back-L*0.10),Vector3(0.24,0.34,0.24))
	m.finish(root,"Casco",{"floor":Color(0.82,0.66,0.50)},420.0)
	var sails:=MeshInstance3D.new();sails.name="Velas";sails.mesh=st.commit();sails.material_override=cloth(base,mark,0.0,true);root.add_child(sails)
	return root

## Bote de pesca: casco curto, bancos, remos e rede.
static func skiff(parent:Node3D,L:=4.6)->Node3D:
	var root:=Node3D.new();root.name="Bote";parent.add_child(root);var m:=Masonry.new();m.ground=-50.0
	var half:=hull(m,L,L*0.36,L*0.13,L*0.05);m.box("floor",Vector3(0,0.02,-L*0.04),Vector3(L*0.27,0.05,L*0.70))
	for z in [-0.28,0.0,0.24]:m.box("wood",Vector3(0,L*0.085,z*L),Vector3(half.call(0.5+z)*1.9,0.06,0.26))
	for s in [-1.0,1.0]:m.beam(Vector3(s*0.15,L*0.11,-L*0.34),Vector3(s*0.42,L*0.13,L*0.30),0.05,0.05);m.box("wood",Vector3(s*0.45,L*0.13,L*0.36),Vector3(0.16,0.03,0.5))
	m.finish(root,"Casco",{"floor":[Color(0.55,0.75,0.80),Color(0.90,0.62,0.45),Color(0.80,0.78,0.66)][parent.get_child_count()%3]},140.0);return root
