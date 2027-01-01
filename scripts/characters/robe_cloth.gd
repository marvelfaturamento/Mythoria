extends MeshInstance3D
## Saia do robe como pano de verdade. Uma grade de pontos balanca com inercia e,
## a cada quadro, e mantida por fora do casco convexo das duas pernas na pose
## atual: agachar, correr, chutar ou sentar empurra o tecido, nunca o fura.
## A malha e fixa; o shader curva a superficie pelos pontos, sem refazer nada.
const Shared=preload("res://scripts/characters/shared_animations.gd")
const COLS:=20
const ROWS:=10
const FACETS:=14
const SHADER:=preload("res://scripts/characters/robe_cloth.gdshader")
static var grid:ArrayMesh
var rig:Skeleton3D
var hips:=-1
var rest_hips:=Transform3D.IDENTITY
var waist:=Vector2(0.15,0.12)
var waist_drop:=0.0
var length:=0.8
var height:=1.8
var front:=1.0
var bones:Array=[]
var legs:Array=[]
var offsets:=PackedVector3Array()
var speeds:=PackedVector3Array()
var last:=Transform3D.IDENTITY
var ready_once:=false
var surface:ShaderMaterial
var points:=PackedVector3Array()
var heading_now:=0.0
var origin_now:=Vector3.ZERO

func setup(rig_ref:Skeleton3D,data:Array,waist_size:Vector2,body_height:float,front_sign:float,material:ShaderMaterial)->void:
	rig=rig_ref;height=body_height;front=front_sign;waist=waist_size;surface=material
	hips=Shared.target_bone(rig,"Hips");rest_hips=rig.get_bone_global_rest(hips)
	waist_drop=height*0.006
	var foot:=Shared.target_bone(rig,"LeftFoot")
	var ground:float=rig.get_bone_global_rest(foot).origin.y if foot>=0 else 0.0
	length=(rest_hips.origin.y-ground)*0.90
	# Pernas: raio medido no proprio corpo, perto do quadril, joelho e tornozelo.
	for side in ["Left","Right"]:
		var chain:Array=[];var calf:=0.0;var names:=[side+"UpperLeg",side+"LowerLeg",side+"Foot"]
		for n in names:chain.append(Shared.target_bone(rig,n))
		if chain.min()<0:continue
		var joints:Array=chain.map(func(b):return rig.get_bone_global_rest(b).origin)
		var radii:=[height*0.075,height*0.05,height*0.035]
		for k in 2:
			var a:Vector3=joints[k];var axis:Vector3=joints[k+1]-a;var near:Array[float]=[];var far:Array[float]=[]
			for d in data:
				for i in range(0,d.vertices.size(),2):
					if d.names[i]!=names[k] or d.protected[i]:continue
					var p:Vector3=d.to_rig*d.vertices[i];var f:=(p-a).dot(axis)/axis.length_squared();var r:=(p-a-axis*clampf(f,0.0,1.0)).length()
					if f<0.35:near.append(r)
					elif f>0.65:far.append(r)
			near.sort();far.sort()
			if k==1:
				# Panturrilha: o meio da canela passa da linha entre joelho e tornozelo.
				for d in data:
					for i in range(0,d.vertices.size(),2):
						if d.names[i]!=names[1] or d.protected[i]:continue
						var p:Vector3=d.to_rig*d.vertices[i];var f:=(p-a).dot(axis)/axis.length_squared()
						if f>0.1 and f<0.75:calf=maxf(calf,(p-a-axis*f).length())
			if near.size()>8 and k==0:radii[0]=clampf(near[int(near.size()*0.78)],height*0.05,height*0.10)
			if far.size()>8:
				if k==0:radii[1]=clampf(far[int(far.size()*0.9)],height*0.035,height*0.085)
				else:radii[2]=clampf(far[int(far.size()*0.9)],height*0.02,height*0.07)
			if near.size()>8 and k==1:radii[1]=maxf(radii[1],minf(near[int(near.size()*0.9)],height*0.085))
		legs.append({"bones":chain,"radii":radii,"calf":clampf(calf-lerpf(radii[1],radii[2],0.3),0.0,height*0.045)})
	offsets.resize(COLS*ROWS);speeds.resize(COLS*ROWS);points.resize(COLS*ROWS)
	if not grid:grid=_grid()
	mesh=grid;material_override=surface
	# A malha base e so a grade de coordenadas; o volume real vem do shader.
	custom_aabb=AABB(Vector3(-1.6,-0.4,-1.6),Vector3(3.2,2.8,3.2))
	process_priority=99
	_step(0.0)

static func _grid()->ArrayMesh:
	var across:=100;var down:=44;var v:=PackedVector3Array();var uv:=PackedVector2Array();var n:=PackedVector3Array();var index:=PackedInt32Array()
	for y in down+1:
		for x in across+1:
			uv.append(Vector2(float(x)/across,float(y)/down));v.append(Vector3(float(x)/across,-float(y)/down,0));n.append(Vector3.BACK)
	for y in down:
		for x in across:
			var i:=y*(across+1)+x
			index.append_array(PackedInt32Array([i,i+1,i+across+1,i+1,i+across+2,i+across+1]))
	var a:=[];a.resize(Mesh.ARRAY_MAX);a[Mesh.ARRAY_VERTEX]=v;a[Mesh.ARRAY_NORMAL]=n;a[Mesh.ARRAY_TEX_UV]=uv;a[Mesh.ARRAY_INDEX]=index
	var m:=ArrayMesh.new();m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a);return m

## Distancia do eixo ate o pano na direcao e altura de um ponto; -1 fora da saia.
func reach(p:Vector3)->float:
	var t:=(origin_now.y-waist_drop-p.y)/length;var flat:=Vector2(p.x-origin_now.x,p.z-origin_now.z)
	if t<0.0 or t>1.0 or flat.length()<0.001:return -1.0
	var cf:=fposmod((atan2(flat.x,flat.y)-heading_now)/TAU*COLS,COLS);var c:=int(cf)%COLS;var f:=cf-int(cf);var r:=mini(int(t*(ROWS-1)),ROWS-2);var g:=t*(ROWS-1)-r
	var near:=func(i:int)->float:return Vector2(points[i].x-origin_now.x,points[i].z-origin_now.z).length()
	var top:=lerpf(near.call(r*COLS+c),near.call(r*COLS+(c+1)%COLS),f);var low:=lerpf(near.call((r+1)*COLS+c),near.call((r+1)*COLS+(c+1)%COLS),f)
	return lerpf(top,low,g)

## Usado pela capa: leva um ponto (espaco do esqueleto) para fora da saia.
func outside(p:Vector3)->Vector3:
	var need:=reach(p)
	if need<0.0:return p
	need+=height*0.020;var flat:=Vector2(p.x-origin_now.x,p.z-origin_now.z);var d:=flat.length()
	if d>=need:return p
	flat*=need/d;return Vector3(origin_now.x+flat.x,p.y,origin_now.z+flat.y)

func _process(dt:float)->void:
	if is_instance_valid(rig) and is_visible_in_tree():_step(minf(dt,0.05))

## Circulos das pernas que cortam cada altura: [centro xz, raio].
func _slices(origin:Vector3)->Array:
	var rows:Array=[];var half:=length/(ROWS-1)*0.5
	for r in ROWS:rows.append([])
	for leg in legs:
		var j:Array=leg.bones.map(func(b):return rig.get_bone_global_pose(b).origin)
		for k in 2:
			for s in 7:
				var f:=s/6.0
				if k==1 and s==0:continue
				var c:Vector3=j[k].lerp(j[k+1],f);var radius:float=lerpf(leg.radii[k],leg.radii[k+1],f)+(leg.calf*sin(PI*pow(f,0.6)) if k==1 else 0.0)+height*0.012
				for r in range(1,ROWS):
					# Meia linha de folga: nenhum trecho fino cai entre duas linhas.
					var dy:=maxf(absf(c.y-_row_y(r,origin))-half,0.0)
					if dy>=radius:continue
					rows[r].append([Vector2(c.x-origin.x,c.z-origin.z),sqrt(radius*radius-dy*dy)])
	return rows

func _row_y(r:int,origin:Vector3)->float:return origin.y-waist_drop-length*float(r)/(ROWS-1)

func _step(dt:float)->void:
	if not is_inside_tree() or hips<0:return
	global_transform=rig.global_transform
	var pose:=rig.get_bone_global_pose(hips);var origin:=pose.origin
	# Giro do quadril em torno da vertical: o painel da frente acompanha.
	var turn:=pose.basis*rest_hips.basis.inverse();var ahead:=turn*Vector3(0,0,front);var heading:=atan2(ahead.x,ahead.z)
	heading_now=heading;origin_now=origin
	var now:=rig.global_transform
	var shift:=Vector3.ZERO
	if ready_once and dt>0.0:
		shift=now.basis.inverse()*(now*origin-last*origin)
		if shift.length()>1.5:shift=Vector3.ZERO;offsets.fill(Vector3.ZERO);speeds.fill(Vector3.ZERO)
	var spun:=(now.basis.inverse()*last.basis).get_euler().y if ready_once else 0.0
	last=now;ready_once=true
	var slices:=_slices(origin);var above:=PackedFloat32Array();above.resize(COLS)
	var floor_y:=height*0.012;var step_y:=length/(ROWS-1)
	var rests:=PackedFloat32Array();rests.resize(COLS);var flare:=1.0+height*0.085/waist.y
	for c in COLS:
		var s:=sin(TAU*c/COLS);var k:=cos(TAU*c/COLS);rests[c]=1.0/sqrt(s*s/(waist.x*waist.x)+k*k/(waist.y*waist.y))
	var thighs:Array=[]
	for leg in legs:
		var a:Vector3=rig.get_bone_global_pose(leg.bones[0]).origin;var b:Vector3=rig.get_bone_global_pose(leg.bones[1]).origin
		# So coxas realmente erguidas levantam o tecido; em pe, nada muda.
		var raised:=1.0-smoothstep(0.35,0.75,(a.y-b.y)/maxf(a.distance_to(b),0.001))
		if raised>0.0:
			for s in range(2,8):thighs.append([a.lerp(b,s/7.0)-origin,lerpf(leg.radii[0],leg.radii[1],s/7.0)+height*0.014,raised])
	for r in ROWS:
		var t:=float(r)/(ROWS-1);var y:=_row_y(r,origin);var cuts:Array=slices[r]
		# Funcao de apoio do casco convexo que envolve as duas pernas.
		var support:=PackedFloat32Array();support.resize(FACETS)
		for f in FACETS:
			var dir:=Vector2(sin(TAU*f/FACETS),cos(TAU*f/FACETS));var reach:=0.0
			for c in cuts:reach=maxf(reach,c[0].dot(dir)+c[1])
			support[f]=reach
		var needs:=PackedFloat32Array();needs.resize(COLS)
		for c in COLS:
			var dir:=Vector2(sin(TAU*c/COLS+heading),cos(TAU*c/COLS+heading))
			var need:float=rests[c]*lerpf(1.0,flare,t*t)
			if r>0 and not cuts.is_empty():
				var hull:=INF
				for f in FACETS:
					var cosine:=dir.dot(Vector2(sin(TAU*f/FACETS),cos(TAU*f/FACETS)))
					if cosine>0.25:hull=minf(hull,support[f]/cosine)
				if is_finite(hull):need=maxf(need,hull)
			# O pano que passou por cima de um joelho cai dali, sem voltar para dentro.
			if r>0:need=maxf(need,above[c]-step_y*0.30)
			needs[c]=need
		# Arredonda o casco: so aumenta, nunca corta a perna.
		for pass_index in 2:
			var soft:=needs.duplicate()
			for c in COLS:soft[c]=maxf(needs[c],(needs[(c+1)%COLS]+needs[(c+COLS-1)%COLS])*0.5)
			needs=soft
		above=needs
		var stiff:=lerpf(190.0,46.0,t);var damp:=lerpf(19.0,8.5,t)
		for c in COLS:
			var i:=r*COLS+c;var angle:=TAU*c/COLS+heading;var dir:=Vector2(sin(angle),cos(angle))
			var rest:float=rests[c]*lerpf(1.0,flare,t*t);var need:=needs[c]
			if r==0:offsets[i]=Vector3.ZERO;points[i]=Vector3(origin.x+dir.x*need,y,origin.z+dir.y*need);continue
			if dt>0.0:
				# Inercia: o corpo anda e a barra fica para tras; gira e ela atrasa.
				var o:Vector3=offsets[i]-shift*t*0.85
				o-=Vector3(dir.y,0,-dir.x)*spun*rest*t*0.8
				speeds[i]+=(-o*stiff-speeds[i]*damp)*dt;o+=speeds[i]*dt
				offsets[i]=o.limit_length(height*0.16*t)
			var at:=Vector2(dir.x*need,dir.y*need)+Vector2(offsets[i].x,offsets[i].z)
			# Depois do balanco, a perna continua mandando: nada entra no casco.
			var out:=at.dot(dir)
			var solid:float=maxf(need*(0.90 if need<=rest+0.001 else 1.0),rest*0.90)
			if out<solid:at+=dir*(solid-out)
			var level:=y+offsets[i].length()*0.10
			if r<4:
				# Coxa erguida: o tecido passa por cima dela, nao por baixo.
				var far:=maxf(at.length(),0.001);var lie:=at/far;var start:=rests[c];var drop:=level-origin.y
				for thigh in thighs:
					var q:Vector3=thigh[0];var flat:=Vector2(q.x,q.z);var along:=flat.dot(lie);var side:=absf(flat.cross(lie));var radius:float=thigh[1]
					if along<start*0.95 or side>=radius:continue
					var crest:=minf(q.y+sqrt(radius*radius-side*side),height*0.055)
					drop=maxf(drop,lerpf(level-origin.y,crest-step_y*0.55*(r-1),thigh[2]))
				level=origin.y+drop
			points[i]=Vector3(origin.x+at.x,maxf(level,floor_y),origin.z+at.y)
	surface.set_shader_parameter("ctrl",points)
