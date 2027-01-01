extends RefCounted
## Penteados e barbas feitos de mechas: cada mecha e um tubo achatado que segue
## uma curva. O espaco de trabalho e o cranio: centro na origem, raio 1, y para
## cima e z para a frente; `place` leva para o corpo de cada raca.
const STYLES:=["Original","Careca","Raspado","Curto","Moicano","Lateral raspada","Rabo alto","Coque","Tranças","Longo"]
const BEARDS:=["Sem barba","Barba cheia","Barba longa","Barba trançada","Cavanhaque"]
const SHAVED:=["Raspado","Moicano"]

var verts:=PackedVector3Array();var normals:=PackedVector3Array();var tangents:=PackedFloat32Array()
var uvs:=PackedVector2Array();var colors:=PackedColorArray();var index:=PackedInt32Array()
var gold_from:=-1
## Altura da linha do cabelo na testa, em graus acima do centro do cranio.
var front:=21.0
var center:=Vector3.ZERO;var radii:=Vector3.ONE
var rng:=RandomNumberGenerator.new()

func place(q:Vector3)->Vector3:return center+q*radii

func jitter(a:float)->Vector3:return Vector3(rng.randf_range(-a,a),rng.randf_range(-a,a),rng.randf_range(-a,a))

static func curve(points:Array,steps:int)->PackedVector3Array:
	var out:=PackedVector3Array();var last:=points.size()-1
	for i in steps+1:
		var u:=float(i)/steps*last;var k:=mini(int(u),last-1);var t:=u-k
		var a:Vector3=points[maxi(k-1,0)];var b:Vector3=points[k];var c:Vector3=points[k+1];var d:Vector3=points[mini(k+2,last)]
		out.append(b.cubic_interpolate(c,a,d,t))
	return out

## Mecha em coordenadas do corpo. `out` aponta para fora da cabeca na raiz.
func lock(path:PackedVector3Array,out:Vector3,width:float,thick:float,profile:="mecha",sides:=8)->void:
	var first:=verts.size();var n:=path.size();var shade:=rng.randf();var face:=out
	for i in n:
		var t:=float(i)/(n-1);var along:=(path[mini(i+1,n-1)]-path[maxi(i-1,0)]).normalized()
		face=(face-along*face.dot(along)).normalized();var side:=along.cross(face).normalized()
		var s:=1.0
		match profile:
			"mecha":s=lerpf(0.72,1.0,smoothstep(0.0,0.25,t))*pow(maxf(0.0,1.0-pow(t,2.4)),0.8)+0.02
			"pena":s=(0.35+0.65*smoothstep(0.0,0.45,t))*pow(maxf(0.0,1.0-pow(t,5.0)),0.6)+0.02
			"cabo":s=1.0
			"gomo":s=0.25+0.75*pow(sin(PI*clampf(t,0.0,1.0)),0.55)
		for k in sides+1:
			var a:=TAU*k/sides;var c:=cos(a);var d:=sin(a)
			verts.append(path[i]+side*c*width*s+face*d*thick*s)
			normals.append((side*c*thick+face*d*width).normalized())
			var tan:=(-side*d*width+face*c*thick).normalized();tangents.append_array([tan.x,tan.y,tan.z,1.0])
			uvs.append(Vector2(float(k)/sides,t));colors.append(Color(shade,0,0))
	for i in n-1:
		for k in sides:
			var a:=first+i*(sides+1)+k;var b:=a+sides+1
			index.append_array([a,b,a+1,a+1,b,b+1])

func head_lock(points:Array,width:float,thick:float,steps:=9,profile:="mecha")->void:
	var path:=curve(points,steps);for i in path.size():path[i]=place(path[i])
	var unit:=(radii.x+radii.z)*0.5
	lock(path,(path[0]-center).normalized(),width*unit,thick*unit,profile)

## Altura da linha do cabelo em cada direcao (graus).
func _edge(turn:float)->float:
	var t:=absf(turn)
	return front-(front+10.0)*pow(t/104.0,1.3) if t<104.0 else -10.0-16.0*clampf((t-104.0)/30.0,0.0,1.0)

static func dir(up:float,turn:float)->Vector3:
	var u:=deg_to_rad(up);var t:=deg_to_rad(turn)
	return Vector3(cos(u)*sin(t),sin(u),cos(u)*cos(t))

func ring(at:Vector3,axis:Vector3,radius:float,tube:float)->void:
	var a:=axis.normalized();var x:=a.cross(Vector3.RIGHT if absf(a.x)<0.8 else Vector3.UP).normalized();var y:=a.cross(x)
	var path:=PackedVector3Array()
	for i in 15:path.append(at+(x*cos(TAU*i/14)+y*sin(TAU*i/14))*radius)
	lock(path,a,tube*1.5,tube,"cabo",6)

## Tranca de tres mechas cruzadas ao longo de um caminho no corpo.
func braid(path:PackedVector3Array,out:Vector3,radius:float,turns:float)->void:
	var total:=0.0;for i in path.size()-1:total+=path[i].distance_to(path[i+1])
	for s in 3:
		var made:=PackedVector3Array();var n:=int(turns*9);var face:=out
		for i in n+1:
			var t:=float(i)/n;var u:=t*(path.size()-1);var k:=mini(int(u),path.size()-2);var p:=path[k].lerp(path[k+1],u-k)
			var along:=(path[k+1]-path[k]).normalized();face=(face-along*face.dot(along)).normalized();var side:=along.cross(face).normalized()
			var phase:=TAU*(t*turns+s/3.0);var r:=radius*lerpf(1.0,0.62,t)
			made.append(p+side*sin(phase)*r*0.62+face*sin(phase*2.0)*r*0.34)
		lock(made,out,radius*0.52,radius*0.40,"cabo",6)
	var tail:=path[path.size()-1];var along:=(tail-path[path.size()-2]).normalized()
	for i in 5:lock(curve([tail,tail+along*radius*1.6+jitter(radius*0.5),tail+along*radius*3.4+jitter(radius*0.5)],4),out,radius*0.34,radius*0.22,"mecha",6)

func build(style:String,feathers:=false)->bool:
	rng.seed=hash(style)
	match style:
		"Moicano":
			for i in 17:
				var t:=float(i)/16;var up:=lerpf(front+6.0,178.0,t);var d:=dir(up,0.0);var tall:=lerpf(0.55,0.95,sin(PI*minf(1.0,t*1.25)))*lerpf(1.0,0.62,t);var tangent:=dir(up+90.0,0.0)
				for s in [-1,0,1]:
					var root:=d*0.94+Vector3(0.11*s,0,0);var lean:=tangent*(0.20+0.30*t)
					head_lock([root,root+d*tall*0.50+lean*0.25+Vector3(0.03*s,0,0),root+d*tall*(1.0 if s==0 else 0.84)+lean+jitter(0.05)],0.15 if not feathers else 0.20,0.085 if not feathers else 0.03,6,"pena" if feathers else "mecha")
			return true
		"Curto":
			# Mechinhas em fileiras, da testa para a nuca, todas penteadas para tras.
			for row in 11:
				var t:=row/10.0
				for i in 25:
					var turn:=-170.0+340.0*(i+0.5*(row%2))/24.0;var edge:=_edge(turn);var up:=lerpf(edge,86.0,1.0-pow(1.0-t,1.25));if row==0:up=edge
					var root:=dir(up,turn)*0.985;var flow:=(Vector3(0.10*signf(sin(deg_to_rad(turn))),0.10,-1.0)+Vector3.DOWN*(0.9 if absf(turn)>75.0 else 0.0)+jitter(0.14));flow=(flow-root*flow.dot(root)).normalized()
					var long:=rng.randf_range(0.34,0.46);head_lock([root,(root+flow*long*0.5).normalized()*(1.075+0.02*t),(root+flow*long).normalized()*1.045],0.125,0.045,5)
			return true
		"Lateral raspada":
			for row in 3:
				for i in 11:
					var t:=float(i)/10;var z:=lerpf(0.78,-0.72,t)+rng.randf_range(-0.03,0.03);var lift:=0.10+0.05*row
					var half:=sqrt(maxf(0.04,1.0-z*z));var pts:Array=[]
					for a in [-28.0+8.0*row,10.0,46.0,82.0,112.0-14.0*row]:
						var r:=deg_to_rad(a);pts.append(Vector3(sin(r)*half*(1.0+lift),cos(r)*half*(1.0+lift)-(0.16 if a>100 else 0.0),z+(0.10 if a>40 else 0.0))+jitter(0.025))
					pts[0]=pts[0].normalized()*0.95;head_lock(pts,0.155,0.060,9)
			return true
		"Rabo alto":
			_pulled(Vector3(0,0.58,-0.98))
			var tie:=Vector3(0,0.62,-1.06)
			for i in 30:
				var a:=TAU*i/30.0;var wide:=0.35+0.65*float(i%3)/2.0;var o:=Vector3(cos(a),sin(a),0)*0.15*wide;var fan:=Vector3(cos(a)*0.46*wide,0,sin(a)*0.26*wide);var long:=rng.randf_range(0.85,1.1)
				head_lock([tie+o*0.5,tie+Vector3(0,0.10,-0.30)+o*1.5,tie+Vector3(0,-0.22,-0.58)+fan*0.8,tie+Vector3(0,-1.10*long,-0.58)+fan,tie+Vector3(0,-2.15*long,-0.34)+fan*0.70+jitter(0.08)],0.165,0.090,12)
			_band(tie+Vector3(0,0.03,-0.08),Vector3(0,0.30,-1.0),0.20)
			return true
		"Coque":
			_pulled(Vector3(0,0.78,-0.82))
			var c:=Vector3(0,0.92,-1.06)
			for i in 13:
				var pts:Array=[];var tilt:=rng.randf_range(-0.5,0.5);var start:=TAU*i/13.0;var size:=0.36+0.05*float(i%2)
				for k in 7:
					var a:=start+k*0.62;var h:=lerpf(-0.9,0.9,fposmod(float(i)/13+k*0.05,1.0));pts.append(c+Vector3(cos(a)*sqrt(1.0-h*h*0.8),sin(a)*sqrt(1.0-h*h*0.8)*0.92,h*0.62+tilt*0.12)*size)
				head_lock(pts,0.150,0.085,12,"gomo")
			_band(c+Vector3(0,-0.10,0.24),Vector3(0,0.35,-1.0),0.30)
			for s in [-1.0,1.0]:head_lock([c+Vector3(0.62*s,0.42,0.05),c,c+Vector3(-0.62*s,-0.42,-0.05)],0.030,0.030,6,"cabo")
			return true
		"Tranças":
			_pulled(Vector3(0.80,-0.10,-0.52),true)
			return true # as trancas entram depois, com o corpo medido
		"Longo":
			_pulled(Vector3(0,0.30,-1.02))
			for row in 3:
				for i in 15:
					var turn:=lerpf(72.0,288.0,float(i)/14)+rng.randf_range(-4,4);var up:=52.0-20.0*row;var d:=dir(up,turn);var low:=dir(-14.0,turn);var out:=1.10-0.03*row
					var crown:=dir(84.0,turn)*1.02;var back:=-cos(deg_to_rad(turn));var side:=sin(deg_to_rad(turn))
					var fall:=Vector3(side*0.86,-1.25,-0.62-0.46*maxf(0.0,back));var tip:=Vector3(side*0.84,-2.25-0.35*maxf(0.0,back)+rng.randf_range(-0.16,0.16),-0.70-0.50*maxf(0.0,back))
					head_lock([crown,d*out,low*Vector3(1.10,1,1.08),fall+jitter(0.05),tip+jitter(0.06)],0.185,0.060,13)
			return true
	return false

## Cabelo puxado para tras ate o ponto de amarrar.
func _pulled(to:Vector3,halves:=false)->void:
	if halves:
		# Laterais: da linha do cabelo ate atras da orelha.
		for s in [-1.0,1.0]:
			for i in 9:
				var root:=dir(_edge(10.0+11.0*i)+1.0,(10.0+11.0*i)*s)*0.985;var goal:=Vector3(to.x*s,to.y,to.z);var mid:=(root+goal).normalized()*1.05
				head_lock([root,(root*0.6+mid*0.5).normalized()*1.04,mid,goal],0.18,0.045,8)
	for i in 34:
		var turn:=-160.0+320.0*i/33.0
		if halves:
			var s:=signf(turn) if absf(turn)>1.0 else 1.0;var t:=absf(turn)/160.0
			var root:=Vector3(0.03*s,0,0)+dir(lerpf(front+2.0,206.0,t),0.0)*0.97;var goal:=Vector3(to.x*s,to.y,to.z);var mid:=(root+goal).normalized()*1.05
			head_lock([root,(root*0.6+mid*0.5).normalized()*1.045,mid,goal],0.20,0.045,8)
			continue
		var root:=dir(_edge(turn)+1.0,turn)*0.985;var mid:=(root+to*0.9).normalized()*1.05
		head_lock([root,(root*0.7+mid*0.4).normalized()*1.035,mid,to],0.155,0.045,8)

func _band(at:Vector3,axis:Vector3,radius:float)->void:
	if gold_from<0:gold_from=index.size()
	var unit:=(radii.x+radii.z)*0.5
	for k in 2:ring(place(at+axis.normalized()*0.07*k),axis,radius*unit,0.030*unit)

## Barba a partir da grade medida no maxilar (7 alturas x 19 angulos).
func beard(style:String,jaw:Array,unit:float,top:float,widest:=82.0)->bool:
	if style not in BEARDS or style=="Sem barba" or jaw.is_empty():return false
	rng.seed=hash(style);var chin:=Vector3.ZERO;var low:=INF
	for i in range(7,12):
		var q:Array=jaw[5*19+i]
		if q[3]!=0.0 or q[5]!=0.0:chin+=Vector3(q[0],q[1],q[2])/5.0
	for j in 7:
		for i in 19:
			var q:Array=jaw[j*19+i];var n:=Vector3(q[3],q[4],q[5]);if n==Vector3.ZERO:continue
			var p:=Vector3(q[0],q[1],q[2]);var turn:=absf(-95.0+190.0*i/18.0);var front:=1.0-smoothstep(12.0,62.0,turn)
			# A boca e as bochechas da frente ficam livres.
			if turn<42.0 and p.y>top:continue
			if style=="Cavanhaque" and turn>24.0:continue
			if turn>widest and (j>4 or widest<80.0):continue
			var long:float=unit*{"Barba cheia":lerpf(0.34,0.62,front),"Barba longa":lerpf(0.40,1.55,front),"Barba trançada":lerpf(0.34,0.70,front),"Cavanhaque":0.85}[style]*rng.randf_range(0.82,1.1)
			n.y=minf(n.y,0.2);n=n.normalized();var toward:=Vector3(chin.x-p.x,0,chin.z+unit*0.15-p.z)*front*0.45
			var root:=p-n*unit*0.05+Vector3(rng.randf_range(-1,1),0,0)*unit*0.03
			lock(curve([root,p+n*unit*0.16+Vector3.DOWN*long*0.30,p+n*unit*0.14+Vector3.DOWN*long*0.72+toward*0.6,p+n*unit*0.05+Vector3.DOWN*long+toward],7),n,unit*0.155,unit*0.075)
	if style=="Barba trançada":
		for s in ([-1.0,1.0]):
			var a:=chin+Vector3(0.26*s,-0.42,0.12)*unit;braid(curve([a,a+Vector3(0.05*s,-0.75,0.10)*unit,a+Vector3(0.10*s,-1.45,0.02)*unit],10),Vector3.BACK,unit*0.17,2.6)
		gold_from=index.size()
		for s in ([-1.0,1.0]):
			var a:=chin+Vector3(0.26*s,-0.42,0.12)*unit
			for k in 2:ring(a+Vector3(0.095*s,-1.34-0.10*k,0.03)*unit,Vector3.UP,unit*0.150,unit*0.045)
	return true

func mesh(hair:Material,gold:Material,bones:PackedInt32Array,weights:PackedFloat32Array)->ArrayMesh:
	var out:=ArrayMesh.new();var cut:=gold_from if gold_from>=0 else index.size()
	for part in 2:
		var list:=index.slice(0,cut) if part==0 else index.slice(cut)
		if list.is_empty():continue
		var a:=[];a.resize(Mesh.ARRAY_MAX);a[Mesh.ARRAY_VERTEX]=verts;a[Mesh.ARRAY_NORMAL]=normals;a[Mesh.ARRAY_TANGENT]=tangents;a[Mesh.ARRAY_TEX_UV]=uvs;a[Mesh.ARRAY_COLOR]=colors;a[Mesh.ARRAY_BONES]=bones;a[Mesh.ARRAY_WEIGHTS]=weights;a[Mesh.ARRAY_INDEX]=list
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a);out.surface_set_material(out.get_surface_count()-1,hair if part==0 else gold)
	return out
