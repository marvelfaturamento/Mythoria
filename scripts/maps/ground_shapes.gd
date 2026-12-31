extends RefCounted
## Malhas do chao: pedras de calcada, seixos, tufos e flores. Feitas uma vez,
## repetidas por MultiMesh. Tudo original, sem depender de pacotes locais.

static func _noise(p:Vector3)->float:return sin(p.x*12.9+p.y*4.1+p.z*7.7)*0.5+sin(p.x*5.3-p.z*9.1)*0.5

## Pedra talhada: contorno irregular, borda gasta e topo levemente abaulado.
static func cobble(id:int,round_stone:=false)->ArrayMesh:
	var rng:=RandomNumberGenerator.new();rng.seed=911+id*37
	var sides:=9 if round_stone else 8
	var ring:Array[Vector2]=[]
	for i in sides:
		var a:=TAU*(i+rng.randf_range(-0.22,0.22))/sides
		var c:=Vector2(cos(a),sin(a))
		var square:float=1.0/maxf(absf(c.x),absf(c.y))
		ring.append(c*lerpf(1.0,minf(square,1.32),0.10 if round_stone else 0.72)*rng.randf_range(0.88,1.0)*0.5)
	# escala, altura, tom
	var rows:=[[1.0,-0.16,0.42],[1.0,0.00,0.62],[0.965,0.045,0.98],[0.86,0.072,1.0],[0.45,0.088,0.92]]
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tilt:=Vector2(rng.randf_range(-0.05,0.05),rng.randf_range(-0.05,0.05))
	for r in rows:
		for q in ring:
			var p:=Vector3(q.x*r[0],0,q.y*r[0]);p.y=r[1]+(p.x*tilt.x+p.z*tilt.y if r[1]>0.0 else 0.0)+_noise(p*2.2)*0.012*float(r[1]>0.03)
			st.set_color(Color(r[2],r[2],r[2]));st.set_uv(Vector2(p.x,p.z)+Vector2(id*0.31,id*0.17));st.add_vertex(p)
	st.set_color(Color(0.9,0.9,0.9));st.set_uv(Vector2(id*0.31,id*0.17));st.add_vertex(Vector3(0,0.090,0))
	for k in rows.size()-1:
		for i in sides:
			var a:=k*sides+i;var b:=k*sides+(i+1)%sides
			for x in [a,b,a+sides,b,b+sides,a+sides]:st.add_index(x)
	for i in sides:
		for x in [(rows.size()-1)*sides+i,(rows.size()-1)*sides+(i+1)%sides,rows.size()*sides]:st.add_index(x)
	st.generate_normals()
	return st.commit()

## Tufo de laminas curvas; a cor do vertice guarda altura (r) e sorteio (g).
static func tuft(id:int,blades:int,height:float,spread:float,width:float,far:=false)->ArrayMesh:
	var rng:=RandomNumberGenerator.new();rng.seed=77+id*13
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);var n:=0
	for i in blades:
		var a:=rng.randf()*TAU;var root:=Vector3(cos(a),0,sin(a))*spread*sqrt(rng.randf())
		var lean:=Vector3(cos(a+rng.randf_range(-0.7,0.7)),0,sin(a+rng.randf_range(-0.7,0.7)))*rng.randf_range(0.15,0.55)
		var side:=Vector3(-sin(a+0.6),0,cos(a+0.6))*width*rng.randf_range(0.7,1.2)
		var h:=height*rng.randf_range(0.6,1.1);var tone:=rng.randf()
		for k in 4:
			var t:=k/3.0
			var c:=root+lean*h*t*t+Vector3.UP*h*(t-0.12*t*t)
			var w:=side*(1.0-t*0.85) if k<3 else Vector3.ZERO
			for s in ([-1.0,1.0] if k<3 else [0.0]):
				st.set_normal((Vector3.UP*1.4+lean*0.6).normalized());st.set_color(Color(t,tone,0.0));st.set_uv(Vector2(s*0.5+0.5,t));st.add_vertex(c+w*s)
		# De longe cada lamina vira um triangulo so.
		for x in ([0,1,6] if far else [0,1,2,1,3,2,2,3,4,3,5,4,4,5,6]):st.add_index(n+x)
		n+=7
	return st.commit()

## Flor com miolo e petalas abertas; b=1 marca a petala, para receber cor.
static func flower(id:int,petals:int,height:float)->ArrayMesh:
	var rng:=RandomNumberGenerator.new();rng.seed=501+id
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);var n:=0
	for stem in 3:
		var root:=Vector3(rng.randf_range(-0.13,0.13),0,rng.randf_range(-0.13,0.13));var h:=height*rng.randf_range(0.65,1.05)
		var top:=root+Vector3(rng.randf_range(-0.06,0.06),h,rng.randf_range(-0.06,0.06));var side:=Vector3(0.007,0,0.004)
		for q in [[root-side,0.0],[root+side,0.0],[top-side,0.9],[top+side,0.9]]:st.set_normal(Vector3.UP);st.set_color(Color(q[1],0.5,0));st.add_vertex(q[0])
		for x in [0,1,2,1,3,2]:st.add_index(n+x)
		n+=4
		for leaf in 2:
			var la:=rng.randf()*TAU;var ld:=Vector3(cos(la),0.5,sin(la));var ls:=Vector3(-sin(la),0,cos(la))*0.022;var lb:=root.lerp(top,0.25+leaf*0.2)
			for q in [lb,lb+ld*0.06+ls,lb+ld*0.06-ls,lb+ld*0.13]:st.set_normal(Vector3.UP);st.set_color(Color(0.45,0.3,0));st.add_vertex(q)
			for x in [0,1,2,1,3,2]:st.add_index(n+x)
			n+=4
		var r:=0.055*rng.randf_range(0.85,1.2);var tip:=Vector3(rng.randf_range(-0.3,0.3),1,rng.randf_range(-0.3,0.3)).normalized()
		var u:=tip.cross(Vector3.RIGHT).normalized();var v:=tip.cross(u)
		for i in petals:
			var a:=TAU*i/petals;var d:=u*cos(a)+v*sin(a);var s:=(v*cos(a)-u*sin(a))*r*0.50
			for q in [[top,0.55],[top+d*r*0.6+s+tip*0.012,0.9],[top+d*r*0.6-s+tip*0.012,0.9],[top+d*r*1.15+tip*0.004,1.0]]:st.set_normal((tip+d*0.35).normalized());st.set_color(Color(q[1],0.5,1));st.add_vertex(q[0])
			for x in [0,1,2,1,3,2]:st.add_index(n+x)
			n+=4
		for i in 5:
			var a:=TAU*i/5;st.set_normal(tip);st.set_color(Color(1,0,0.5));st.add_vertex(top+tip*0.012+(u*cos(a)+v*sin(a))*r*0.26)
		for x in [0,1,2,0,2,3,0,3,4]:st.add_index(n+x)
		n+=5
	return st.commit()

## Samambaia: folhas em arco com foliolos.
static func fern(id:int)->ArrayMesh:
	var rng:=RandomNumberGenerator.new();rng.seed=300+id
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);var n:=0
	for f in 8:
		var a:=TAU*(f+rng.randf_range(-0.25,0.25))/8;var d:=Vector3(cos(a),0,sin(a));var s:=Vector3(-sin(a),0,cos(a));var L:=rng.randf_range(0.34,0.52)
		for k in 9:
			var t:=(k+0.5)/9.0;var c:=d*L*t+Vector3.UP*(L*0.95*t*(1.35-t));var w:=0.115*sin(PI*minf(1.0,t*0.85+0.12));var tone:=rng.randf()
			for g in [-1.0,1.0]:
				var out:Vector3=(s*g+d*0.55-Vector3.UP*0.22).normalized()
				for q in [[c-d*0.013,0.35],[c+d*0.026,0.5],[c+out*w,1.0]]:st.set_normal((Vector3.UP+out*0.3).normalized());st.set_color(Color(0.25+0.75*t*float(q[1]),tone,0));st.add_vertex(q[0])
				for x in 3:st.add_index(n+x)
				n+=3
	return st.commit()

static func mushroom()->ArrayMesh:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);var n:=0
	for m in [[Vector3.ZERO,1.0],[Vector3(0.09,0,0.05),0.65],[Vector3(-0.05,0,0.09),0.5]]:
		var rows:=[[0.0,0.022,0.8],[0.08,0.016,0.9],[0.085,0.060,0.6],[0.10,0.062,0.0],[0.125,0.044,0.0],[0.138,0.012,0.0]]
		for r in rows:
			for i in 9:
				var a:=TAU*i/9.0;st.set_color(Color(r[2],0,0));st.add_vertex(m[0]+Vector3(cos(a)*r[1],r[0],sin(a)*r[1])*m[1])
		for k in rows.size()-1:
			for i in 9:
				var a:=n+k*9+i;var b:=n+k*9+(i+1)%9
				for x in [a,b,a+9,b,b+9,a+9]:st.add_index(x)
		n+=rows.size()*9
	st.generate_normals()
	return st.commit()
