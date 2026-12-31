extends RefCounted
## Fecha a mao de modelos sem ossos nos dedos. Mede a mao na pose original e
## cria uma forma de malha por lado ("Punho_E"/"Punho_D") em que os dedos dao a
## volta no cabo e o polegar fecha por cima. Quem tem ossos de dedo nao passa aqui.
const Shared:=preload("res://scripts/characters/shared_animations.gd")
const Grip:=preload("res://scripts/characters/hand_grip.gd")
const SHAPES:={"Left":&"Punho_E","Right":&"Punho_D"}
const CURL:=3.75 # radianos percorridos pela ponta dos dedos

static func install(rig:Skeleton3D,actor:MeshInstance3D)->bool:
	var source:=actor.mesh as ArrayMesh
	if not source or not actor.skin:return false
	if source.get_blend_shape_count()>0 and source.get_blend_shape_name(source.get_blend_shape_count()-1)==SHAPES.Right:return true
	var frames:Dictionary={}
	for side in SHAPES:
		if Grip.fingers(rig,side).has("Index1"):return false
		var f:=_measure(rig,actor,source,side)
		if f.is_empty():return false
		frames[side]=f
	var out:=ArrayMesh.new()
	out.blend_shape_mode=source.blend_shape_mode if source.get_blend_shape_count()>0 else Mesh.BLEND_SHAPE_MODE_NORMALIZED
	for i in source.get_blend_shape_count():out.add_blend_shape(source.get_blend_shape_name(i))
	for side in SHAPES:out.add_blend_shape(SHAPES[side])
	var absolute:=out.blend_shape_mode==Mesh.BLEND_SHAPE_MODE_NORMALIZED
	for s in source.get_surface_count():
		var a:=source.surface_get_arrays(s);var shapes:Array=source.surface_get_blend_shape_arrays(s)
		var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
		var has_n:bool=a[Mesh.ARRAY_NORMAL]!=null;var has_t:bool=a[Mesh.ARRAY_TANGENT]!=null
		for side in SHAPES:
			var f:Dictionary=frames[side];var made:=[];made.resize(Mesh.ARRAY_MAX)
			var nv:=v.duplicate();var nn:PackedVector3Array=a[Mesh.ARRAY_NORMAL].duplicate() if has_n else PackedVector3Array()
			var nt:PackedFloat32Array=a[Mesh.ARRAY_TANGENT].duplicate() if has_t else PackedFloat32Array()
			if not absolute:nv.fill(Vector3.ZERO);nn.fill(Vector3.ZERO);nt.fill(0.0)
			for i in f.members.get(s,PackedInt32Array()):
				var xf:Transform3D=f.to_rig;var moved:=_bend(xf*v[i],f)
				var p:Vector3=xf.affine_inverse()*moved[0]
				nv[i]=p if absolute else p-v[i]
				if has_n:
					var turn:Basis=xf.basis.inverse()*moved[1]*xf.basis
					var n:Vector3=(turn*a[Mesh.ARRAY_NORMAL][i]).normalized()
					nn[i]=n if absolute else n-a[Mesh.ARRAY_NORMAL][i]
			made[Mesh.ARRAY_VERTEX]=nv
			if has_n:made[Mesh.ARRAY_NORMAL]=nn
			if has_t:made[Mesh.ARRAY_TANGENT]=nt
			shapes.append(made)
		out.add_surface_from_arrays(source.surface_get_primitive_type(s),a,shapes,{},source.surface_get_format(s)&Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
		out.surface_set_material(s,source.surface_get_material(s));out.surface_set_name(s,source.surface_get_name(s))
	var values:=PackedFloat32Array()
	for i in actor.get_blend_shape_count():values.append(actor.get_blend_shape_value(i))
	actor.mesh=out
	for i in values.size():actor.set_blend_shape_value(i,values[i])
	for side in SHAPES:frames[side].erase("members")
	actor.set_meta("fists",frames)
	return true

static func close(actor:MeshInstance3D,sides:Array)->void:
	for side in SHAPES:
		var i:=actor.find_blend_shape_by_name(SHAPES[side])
		if i>=0:actor.set_blend_shape_value(i,1.0 if side in sides else 0.0)

static func _measure(rig:Skeleton3D,actor:MeshInstance3D,source:ArrayMesh,side:String)->Dictionary:
	var hand:=Shared.target_bone(rig,side+"Hand");var arm:=Shared.target_bone(rig,side+"LowerArm")
	if hand<0 or arm<0:return {}
	var bind:=-1
	for i in actor.skin.get_bind_count():
		var b:=actor.skin.get_bind_bone(i)
		if b<0:b=rig.find_bone(actor.skin.get_bind_name(i))
		if b==hand:bind=i;break
	if bind<0:return {}
	var to_rig:=rig.get_bone_global_rest(hand)*actor.skin.get_bind_pose(bind)
	var wrist:=rig.get_bone_global_rest(hand).origin;var elbow:=rig.get_bone_global_rest(arm).origin
	var members:Dictionary={};var points:=PackedVector3Array()
	for s in source.get_surface_count():
		var a:=source.surface_get_arrays(s)
		if a[Mesh.ARRAY_BONES]==null:continue
		var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var j:PackedInt32Array=a[Mesh.ARRAY_BONES];var w:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS]
		var stride:=int(j.size()/maxi(1,v.size()));var list:=PackedInt32Array()
		for i in v.size():
			var amount:=0.0
			for k in stride:
				if j[i*stride+k]==bind:amount+=w[i*stride+k]
			if amount>0.5:list.append(i);points.append(to_rig*v[i])
		members[s]=list
	if points.size()<60:return {}
	# Eixos da mao: comprimento, largura (dos dedos ao polegar) e palma.
	var along:=(wrist-elbow).normalized();var mean:=Vector3.ZERO
	for p in points:mean+=p
	mean/=points.size();along=(along*0.35+(mean-wrist).normalized()*0.65).normalized()
	var guess:=Vector3.BACK if rig.get_bone_global_rest(maxi(0,Shared.target_bone(rig,"LeftToes"))).origin.z>=rig.get_bone_global_rest(maxi(0,Shared.target_bone(rig,"LeftFoot"))).origin.z else Vector3.FORWARD
	var x:=(guess-along*guess.dot(along)).normalized();var y:=along.cross(x).normalized()
	var xx:=0.0;var xy:=0.0;var yy:=0.0
	for p in points:
		var q:=p-mean;var u:=q.dot(x);var t:=q.dot(y);xx+=u*u;xy+=u*t;yy+=t*t
	var angle:=0.5*atan2(2.0*xy,xx-yy)
	var across:=(x*cos(angle)+y*sin(angle)).normalized()
	if across.dot(guess)<0:across=-across
	var palm:=along.cross(across).normalized()
	var inward:=Vector3(-signf(wrist.x),0,0)*0.6+Vector3.DOWN
	if palm.dot(inward)<0:palm=-palm
	var reach:=0.0
	for p in points:reach=maxf(reach,(p-wrist).dot(along))
	var middle:=PackedFloat32Array();var wide:=PackedFloat32Array()
	for p in points:
		var t:=(p-wrist).dot(along)/reach
		if t>0.55 and t<0.85:middle.append((p-wrist).dot(palm));wide.append((p-wrist).dot(across))
	if middle.size()<12:return {}
	middle.sort();wide.sort()
	var plane:=middle[middle.size()/2];var lo:=wide[int(wide.size()*0.04)];var hi:=wide[int(wide.size()*0.96)]
	var knuckle:=reach*0.50
	var radius:float=(reach-knuckle)/CURL
	var center:=wrist+along*knuckle+palm*(plane+radius)+across*(lo+hi)*0.5
	return {"to_rig":to_rig,"wrist":wrist,"along":along,"across":across,"palm":palm,"reach":reach,"knuckle":knuckle,"plane":plane,"lo":lo,"hi":hi,"radius":radius,"center":center,"members":members}

## Devolve [ponto, giro].
static func _bend(p:Vector3,f:Dictionary)->Array:
	var q:Vector3=p-f.wrist;var a:=q.dot(f.along);var c:=q.dot(f.across);var h:float=q.dot(f.palm)-f.plane
	var span:float=maxf(0.0001,f.hi-f.lo)
	# Polegar: sai da largura dos dedos, do lado da frente, na metade de tras.
	var thumb:=smoothstep(0.02,0.20,(c-f.hi)/span)*(1.0-smoothstep(0.62,0.82,a/f.reach))
	var bent:=p;var turn:=Basis.IDENTITY
	if a>f.knuckle*0.86:
		var s:float=maxf(0.0,a-f.knuckle*0.86);var t:float=s/f.radius*0.90
		var r:float=f.radius-h*0.92
		var base:float=f.knuckle*0.86
		bent=f.wrist+f.along*(base+sin(t)*r)+f.palm*(f.plane+f.radius-cos(t)*r)+f.across*(lerpf(c,(f.lo+f.hi)*0.5,0.10))
		turn=Basis(f.along.cross(f.palm).normalized(),t)
	if thumb>0.001:
		# Dobra por cima dos dedos, encostando no cabo.
		var pivot:Vector3=f.wrist+f.along*f.reach*0.26+f.across*f.hi+f.palm*f.plane
		var swing:=Basis(f.across.cross(f.palm).normalized(),0.95)*Basis(f.palm.cross(f.along).normalized() if false else f.palm,0.0)
		var target:Vector3=pivot+swing*(p-pivot)
		bent=bent.lerp(target,thumb);turn=swing if thumb>0.5 else turn
	return [bent,turn]
