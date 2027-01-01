extends RefCounted
## Armadura em volume real. As pecas de tools/gear/sets.py sao esculpidas num
## painel plano (x = contorno, y = comprimento, z = relevo) e curvadas aqui
## sobre a superficie medida de cada corpo, com os pesos do proprio corpo.
const Shared=preload("res://scripts/characters/shared_animations.gd")
const Gear=preload("res://scripts/characters/gear_art.gd")
const Stuffin=preload("res://scripts/characters/stuffin3d_armor.gd")
## nome: centro x, largura e altura no painel. Igual a PANELS em sets.py.
const PANELS:={"peito":[0.0,1.0,0.95],"costas":[1.3,1.0,0.95],"cinto":[3.0,2.0,0.36],"coxa":[4.5,0.62,0.66],"joelho":[5.2,0.46,0.50],"canela":[6.1,0.95,0.70],"braco":[7.2,0.75,0.54],"mao":[7.9,0.38,0.34],"pe":[8.7,0.74,0.62]}
const CLASSES:=["guerreiro","paladino","mago","cacador","ladino","sacerdote","bruxo","druida"]
const PARTS:={"Peitoral":["peito","costas"],"Cinto":["cinto"],"Calças":["coxa","joelho"],"Botas":["canela","pe"],"Luvas":["braco","mao"],"Munhequeiras":["braco"]}
const TORSO:=["Hips","Spine","Chest","UpperChest"]
const RINGS:=14
const SPOKES:=24
static var panels:Dictionary={}

## Conjunto usado pelo item, ou vazio quando a peca continua simples.
static func set_of(item:Dictionary,style:String)->String:
	if not Gear.is_ours(item) or not PARTS.has(str(item.get("slot",""))):return ""
	var t:=Gear.tier(int(item.get("rarity",1)))
	if t==0:return ""
	var asset:String="set_"+(CLASSES[clampi(int(item.get("class",0)),0,7)] if t==2 else str(Gear.STYLE_KEYS.get(style,"placas")))
	return asset if Gear.available(asset) else ""

static func helmet_of(item:Dictionary,style:String)->String:
	if not Gear.is_ours(item) or str(item.get("slot",""))!="Capacete":return ""
	var t:=Gear.tier(int(item.get("rarity",1)))
	if t==0:return ""
	var asset:String="elmo_"+(CLASSES[clampi(int(item.get("class",0)),0,7)] if t==2 else str(Gear.STYLE_KEYS.get(style,"placas")))
	return asset if Gear.available(asset) else ""

const MUZZLES:=["corvo","kitsune","lupareo","felino","dragonide","minotauro"]
## Veste o capacete pela medida do cranio, sem contar chifres, orelhas ou focinho.
static func helmet(rig:Skeleton3D,actor:MeshInstance3D,holder:Node3D,data:Array,item:Dictionary,style:String,race:String)->MeshInstance3D:
	var asset:=helmet_of(item,style);var source:=Gear.mesh_of(asset) if not asset.is_empty() else null
	if not source or data.is_empty():return null
	var d:Dictionary=data[0];var h:float=d.height;var head:=joint(rig,"Head")
	var forward:=1.0 if not joint(rig,"LeftToes").is_finite() or joint(rig,"LeftToes").z>=joint(rig,"LeftFoot").z else -1.0
	var heights:Array[float]=[];var pts:Array[Vector3]=[]
	for s in data:
		for i in s.vertices.size():
			if s.names[i]!="Head" or s.protected[i]:continue
			var p:Vector3=s.to_rig*s.vertices[i]-head;pts.append(p)
			if absf(p.x)<h*0.028:heights.append(p.y)
	if heights.size()<12:return null
	heights.sort();var top:float=heights[int((heights.size()-1)*0.985)]
	var wide:Array[float]=[];var backs:Array[float]=[]
	for p in pts:
		if p.y<top-h*0.085 or p.y>top-h*0.030:continue
		wide.append(absf(p.x))
		if absf(p.x)<h*0.030:backs.append(p.z*forward)
	if wide.size()<12 or backs.size()<6:return null
	wide.sort();backs.sort()
	var half:=clampf(wide[int((wide.size()-1)*0.86)],h*0.040,h*0.060)
	var unit:=half/0.10*1.05;var center:=Vector3(0,top-unit*0.126,(backs[int((backs.size()-1)*0.04)]+half*1.24)*forward)+head
	var basis:=Basis(Vector3(forward,0,0),Vector3.UP,Vector3(0,0,forward)).scaled(Vector3.ONE*unit)
	var inv:Transform3D=d.to_rig.affine_inverse();var bind:=Stuffin.stable_bind(rig,actor.skin,"Head")
	if bind<0:return null
	var a:=source.surface_get_arrays(0);var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var n:PackedVector3Array=a[Mesh.ARRAY_NORMAL];var t:PackedFloat32Array=a[Mesh.ARRAY_TANGENT];var index:PackedInt32Array=a[Mesh.ARRAY_INDEX]
	var xf:=inv*Transform3D(basis,center);var turn:=(inv.basis*basis).orthonormalized();var keep:=PackedInt32Array();var bones:=PackedInt32Array();var weights:=PackedFloat32Array();var face:=PackedByteArray();face.resize(v.size())
	for i in v.size():
		if v[i].x>0.7:face[i]=1;v[i].x-=1.0
		v[i]=xf*v[i];n[i]=(turn*n[i]).normalized()
		var g:=turn*Vector3(t[i*4],t[i*4+1],t[i*4+2]);t[i*4]=g.x;t[i*4+1]=g.y;t[i*4+2]=g.z
		bones.append_array(PackedInt32Array([bind,0,0,0]));weights.append_array(PackedFloat32Array([1,0,0,0]))
	for i in range(0,index.size(),3):
		if face[index[i]] and race in MUZZLES:continue
		for k in 3:keep.append(index[i+k])
	var made:=[];made.resize(Mesh.ARRAY_MAX);made[Mesh.ARRAY_VERTEX]=v;made[Mesh.ARRAY_NORMAL]=n;made[Mesh.ARRAY_TANGENT]=t;made[Mesh.ARRAY_TEX_UV]=a[Mesh.ARRAY_TEX_UV];made[Mesh.ARRAY_BONES]=bones;made[Mesh.ARRAY_WEIGHTS]=weights;made[Mesh.ARRAY_INDEX]=keep
	var mesh:=ArrayMesh.new();mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,made);mesh.surface_set_material(0,source.surface_get_material(0))
	var node:=MeshInstance3D.new();node.name="Volume_Capacete";node.mesh=mesh;node.skin=actor.skin;holder.add_child(node);node.skeleton=node.get_path_to(rig);node.custom_aabb=actor.custom_aabb
	node.set_meta("anatomical_fitting","Capacete");node.set_meta("library_model",str(item.get("model_asset","")));node.set_meta("volume_set",asset)
	return node

## Separa o painel em pecas uma unica vez por conjunto.
static func panel(asset:String,part:String)->Dictionary:
	if not panels.has(asset):
		var made:Dictionary={}
		var source:=Gear.mesh_of(asset)
		for s in (source.get_surface_count() if source else 0):
			var a:=source.surface_get_arrays(s)
			var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var n:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
			var uv:PackedVector2Array=a[Mesh.ARRAY_TEX_UV];var t:PackedFloat32Array=a[Mesh.ARRAY_TANGENT];var index:PackedInt32Array=a[Mesh.ARRAY_INDEX]
			for name in PANELS:
				var cx:float=PANELS[name][0];var reach:float=PANELS[name][1]*0.5+0.12
				var map:Dictionary={};var out:={"v":PackedVector3Array(),"n":PackedVector3Array(),"uv":PackedVector2Array(),"t":PackedFloat32Array(),"i":PackedInt32Array(),"m":source.surface_get_material(s)}
				for i in range(0,index.size(),3):
					if absf(v[index[i]].x-cx)>reach:continue
					for k in 3:
						var j:=index[i+k]
						if not map.has(j):
							map[j]=out.v.size();out.v.append(v[j]-Vector3(cx,0,0));out.n.append(n[j]);out.uv.append(uv[j])
							for q in 4:out.t.append(t[j*4+q])
						out.i.append(map[j])
				if not out.i.is_empty():made[name]=out
		panels[asset]=made
	return panels[asset].get(part,{})

static func joint(rig:Skeleton3D,name:String)->Vector3:
	var b:=Shared.target_bone(rig,name)
	return rig.get_bone_global_rest(b).origin if b>=0 else Vector3.INF

## Mede o corpo em aneis ao redor do eixo de..ate: centro, raio e pesos.
static func measure(data:Array,names:Array,from:Vector3,to:Vector3,front:Vector3,limit:float,smooth:int=2)->Dictionary:
	var along:=(from-to);var length:=along.length();along/=length
	var f:=(front-along*front.dot(along)).normalized();var side:=along.cross(f)
	var pts:Array[Vector3]=[];var refs:Array[Vector2i]=[]
	for s in data.size():
		var d:Dictionary=data[s]
		for i in d.vertices.size():
			if d.names[i] not in names or d.protected[i] or d.hair[i]:continue
			var q:Vector3=d.to_rig*d.vertices[i]-to
			var y:=q.dot(along)/length
			if y<-0.10 or y>1.10:continue
			var local:=Vector3(q.dot(side),y,q.dot(f))
			if Vector2(local.x,local.z).length()>limit:continue
			pts.append(local);refs.append(Vector2i(s,i))
	if pts.size()<24:return {}
	var lo:Array[Vector2]=[];var hi:Array[Vector2]=[]
	for r in RINGS:lo.append(Vector2(INF,INF));hi.append(Vector2(-INF,-INF))
	for p in pts:
		var r:=clampi(roundi(p.y*(RINGS-1)),0,RINGS-1);var q:=Vector2(p.x,p.z)
		lo[r]=lo[r].min(q);hi[r]=hi[r].max(q)
	var centers:Array[Vector2]=[]
	for r in RINGS:
		var best:=-1
		for k in RINGS:
			if is_finite(lo[k].x) and (best<0 or absi(k-r)<absi(best-r)):best=k
		centers.append((lo[best]+hi[best])*0.5)
	for pass_index in 3:
		var next:=centers.duplicate()
		for r in range(1,RINGS-1):next[r]=(centers[r-1]+centers[r]*2.0+centers[r+1])*0.25
		centers=next
	var radius:=PackedFloat32Array();radius.resize(RINGS*SPOKES);var weights:Array=[]
	for i in radius.size():weights.append({})
	for k in pts.size():
		var p:=pts[k];var r:=clampi(roundi(p.y*(RINGS-1)),0,RINGS-1)
		var q:=Vector2(p.x,p.z)-centers[r];var a:=posmod(roundi(atan2(q.x,q.y)/TAU*SPOKES),SPOKES);var cell:=r*SPOKES+a
		radius[cell]=maxf(radius[cell],q.length())
		var d:Dictionary=data[refs[k].x];var bucket:Dictionary=weights[cell]
		if bucket.size()<9:
			for w in d.stride:
				var amount:float=d.weights[refs[k].y*d.stride+w]
				if amount>0.02:bucket[d.joints[refs[k].y*d.stride+w]]=float(bucket.get(d.joints[refs[k].y*d.stride+w],0.0))+amount
	# Celulas vazias herdam do vizinho mais proximo.
	var filled:=radius.duplicate()
	for r in RINGS:
		for a in SPOKES:
			if radius[r*SPOKES+a]>0.0:continue
			var best:=INF
			for r2 in RINGS:
				for a2 in SPOKES:
					if radius[r2*SPOKES+a2]<=0.0:continue
					var da:=absi(a-a2);da=mini(da,SPOKES-da);var cost:=float(da)+absf(r-r2)*1.4
					if cost<best:best=cost;filled[r*SPOKES+a]=radius[r2*SPOKES+a2];weights[r*SPOKES+a]=weights[r2*SPOKES+a2]
	# Alisa sem nunca entrar no corpo.
	for pass_index in smooth:
		var next:=filled.duplicate()
		for r in RINGS:
			for a in SPOKES:
				var mean:=(filled[r*SPOKES+(a+1)%SPOKES]+filled[r*SPOKES+(a+SPOKES-1)%SPOKES]+filled[maxi(0,r-1)*SPOKES+a]+filled[mini(RINGS-1,r+1)*SPOKES+a])*0.25
				next[r*SPOKES+a]=maxf(filled[r*SPOKES+a]*0.985,mean)
		filled=next
	return {"to":to,"along":along,"length":length,"f":f,"side":side,"centers":centers,"radius":filled,"weights":weights}

static func _sample(map:Dictionary,y:float,angle:float)->Array:
	var rf:=clampf(y,0.0,1.0)*(RINGS-1);var r:=mini(int(rf),RINGS-2);var u:=rf-r
	var af:=fposmod(angle/TAU*SPOKES,SPOKES);var a:=int(af)%SPOKES;var v:=af-int(af);var b:=(a+1)%SPOKES
	var g:PackedFloat32Array=map.radius
	return [map.centers[r].lerp(map.centers[r+1],u),lerpf(lerpf(g[r*SPOKES+a],g[r*SPOKES+b],v),lerpf(g[(r+1)*SPOKES+a],g[(r+1)*SPOKES+b],v),u),[[r*SPOKES+a,(1-u)*(1-v)],[r*SPOKES+b,(1-u)*v],[(r+1)*SPOKES+a,u*(1-v)],[(r+1)*SPOKES+b,u*v]]]

## Curva uma peca do painel. span = abertura em radianos; binds = [[osso, peso]]
## fixos, ou vazio para herdar os pesos do corpo.
static func bend(part:Dictionary,shape:Array,map:Dictionary,span:float,gap:float,relief:float,binds:Array,inv:Transform3D,turned:bool,out:Array)->void:
	if map.is_empty() or part.is_empty():return
	var start:int=out[0].size();var inv_basis:Basis=inv.basis
	for i in part.v.size():
		var p:Vector3=part.v[i];var angle:float=p.x/float(shape[1])*span;var y:float=p.y/float(shape[2])
		var t:=1.0-y if turned else y
		var s:=_sample(map,t,angle);var radial:Vector3=map.f*cos(angle)+map.side*sin(angle)
		var up:Vector3=-map.along if turned else map.along
		var across:=up.cross(radial)
		if turned:radial=map.f*cos(angle)-map.side*sin(angle);across=up.cross(radial);s=_sample(map,t,-angle)
		var c:Vector2=s[0]
		var at:Vector3=map.to+map.along*(t*map.length)+map.side*c.x+map.f*c.y+radial*(float(s[1])+gap+p.z*relief)
		out[0].append(inv*at)
		var n:Vector3=part.n[i];out[1].append((inv_basis*(across*n.x+up*n.y+radial*n.z)).normalized())
		out[2].append(part.uv[i])
		var g:Vector3=(inv_basis*(across*part.t[i*4]+up*part.t[i*4+1]+radial*part.t[i*4+2])).normalized()
		out[3].append_array(PackedFloat32Array([g.x,g.y,g.z,part.t[i*4+3]]))
		var mix:Dictionary={}
		if binds.is_empty():
			for cell in s[2]:
				var bucket:Dictionary=map.weights[cell[0]];var total:=0.0
				for b in bucket:total+=bucket[b]
				for b in bucket:mix[b]=float(mix.get(b,0.0))+float(bucket[b])/maxf(total,0.0001)*float(cell[1])
		else:
			for b in binds:
				if b[0]>=0:mix[b[0]]=float(mix.get(b[0],0.0))+(float(b[1])+float(b[2])*clampf(y,0.0,1.0) if b.size()>2 else float(b[1]))
		var keys:=mix.keys();keys.sort_custom(func(a,b):return mix[a]>mix[b]);var sum:=0.0
		for k in mini(4,keys.size()):sum+=mix[keys[k]]
		for k in 4:
			out[4].append(keys[k] if k<keys.size() else 0);out[5].append(mix[keys[k]]/maxf(sum,0.0001) if k<keys.size() else 0.0)
	for i in part.i:out[6].append(start+i)

static func make(rig:Skeleton3D,actor:MeshInstance3D,holder:Node3D,data:Array,slot:String,item:Dictionary,style:String,race:String,robe:bool,only:Array=[])->MeshInstance3D:
	var asset:=set_of(item,style)
	if asset.is_empty() or data.is_empty():return null
	var d:Dictionary=data[0];var h:float=d.height;var inv:Transform3D=d.to_rig.affine_inverse();var limits:Dictionary=d.limits
	var hips:=joint(rig,"Hips");var neck:Vector3=limits.Neck
	var forward:=Vector3.BACK if joint(rig,"LeftToes").is_finite()==false or joint(rig,"LeftToes").z>=joint(rig,"LeftFoot").z else Vector3.FORWARD
	var bind:=func(name:String):return Stuffin.stable_bind(rig,actor.skin,name)
	var out:=[PackedVector3Array(),PackedVector3Array(),PackedVector2Array(),PackedFloat32Array(),PackedInt32Array(),PackedFloat32Array(),PackedInt32Array()]
	var relief:=h*0.27;var material:Material
	for name in (only if not only.is_empty() else PARTS[slot]):
		var part:=panel(asset,name)
		if part.is_empty():continue
		material=part.m;var shape:Array=PANELS[name]
		match name:
			"peito","costas":
				var low:=Vector3(hips.x,hips.y+h*0.040,hips.z);var top:=Vector3(hips.x,neck.y-h*0.004,hips.z)
				var map:=measure(data,TORSO+["Neck"],top,low,forward if name=="peito" else -forward,h*0.22)
				bend(part,shape,map,deg_to_rad(172.0),h*(0.013 if robe or race=="elfa_noturna" else 0.007),relief,[],inv,false,out)
			"cinto":
				var low:=Vector3(hips.x,hips.y-h*0.034,hips.z);var top:=Vector3(hips.x,hips.y+h*0.064,hips.z)
				var map:=measure(data,TORSO+["LeftUpperLeg","RightUpperLeg"],top,low,forward,h*0.20,4)
				bend(part,shape,map,TAU,h*(0.016 if robe else 0.009),relief*0.92,[[bind.call("Hips"),1.0]],inv,false,out)
			_:
				if name in ["coxa","joelho"] and robe:continue
				for side in ["Left","Right"]:
					var hip:=joint(rig,side+"UpperLeg");var knee:=joint(rig,side+"LowerLeg");var ankle:=joint(rig,side+"Foot")
					var elbow:=joint(rig,side+"LowerArm");var wrist:=joint(rig,side+"Hand")
					var outward:=Vector3(signf(knee.x-hips.x),0,0)
					match name:
						"coxa":
							var map:=measure(data,[side+"UpperLeg"],hip.lerp(knee,0.10),hip.lerp(knee,0.66),forward*0.75+outward*0.66,h*0.14)
							bend(part,shape,map,deg_to_rad(138.0),h*0.008,relief,[[bind.call(side+"UpperLeg"),1.0,-0.35],[bind.call("Hips"),0.0,0.35]],inv,false,out)
						"joelho":
							var up:=knee+(hip-knee).normalized()*h*0.058;var down:=knee+(ankle-knee).normalized()*h*0.058
							var map:=measure(data,[side+"UpperLeg",side+"LowerLeg"],up,down,forward,h*0.12)
							bend(part,shape,map,deg_to_rad(128.0),h*0.007,relief,[[bind.call(side+"UpperLeg"),0.45],[bind.call(side+"LowerLeg"),0.55]],inv,false,out)
						"canela":
							var map:=measure(data,[side+"LowerLeg"],knee.lerp(ankle,0.15),knee.lerp(ankle,0.94),forward,h*0.12)
							bend(part,shape,map,TAU,h*0.006,relief,[[bind.call(side+"LowerLeg"),1.0]],inv,false,out)
						"braco":
							var map:=measure(data,[side+"LowerArm"],elbow.lerp(wrist,0.14),elbow.lerp(wrist,0.98),Vector3.UP+outward*0.8,h*0.10)
							bend(part,shape,map,TAU,h*0.005,relief*0.85,[[bind.call(side+"LowerArm"),1.0]],inv,false,out)
						"mao":
							var dir:=(wrist-elbow).normalized()
							var map:=measure(data,[side+"Hand"],wrist,wrist+dir*h*0.062,Vector3.UP+outward*0.8,h*0.07)
							bend(part,shape,map,deg_to_rad(140.0),h*0.004,relief*0.8,[[bind.call(side+"Hand"),1.0]],inv,true,out)
						"pe":
							var toes:=joint(rig,side+"Toes")
							if race in ["velyriano","minotauro","dragonide","corvo","kitsune","lupareo","felino"] or not toes.is_finite():continue
							var tip:=_toe_tip(data,side,toes,forward);var base:=Vector3(ankle.x,tip.y,ankle.z)+forward*h*0.004
							var map:=measure(data,[side+"Foot",side+"Toes"],Vector3(ankle.x,tip.y,base.z),tip,Vector3.UP,h*0.11)
							bend(part,shape,map,deg_to_rad(215.0),h*0.005,relief*0.8,[],inv,true,out)
	if out[6].is_empty():return null
	var arrays:=[];arrays.resize(Mesh.ARRAY_MAX)
	for pair in [[Mesh.ARRAY_VERTEX,0],[Mesh.ARRAY_NORMAL,1],[Mesh.ARRAY_TEX_UV,2],[Mesh.ARRAY_TANGENT,3],[Mesh.ARRAY_BONES,4],[Mesh.ARRAY_WEIGHTS,5],[Mesh.ARRAY_INDEX,6]]:arrays[pair[0]]=out[pair[1]]
	var mesh:=ArrayMesh.new();mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays);mesh.surface_set_material(0,material)
	var node:=MeshInstance3D.new();node.name="Volume_"+slot;node.mesh=mesh;node.skin=actor.skin
	holder.add_child(node);node.skeleton=node.get_path_to(rig);node.custom_aabb=actor.custom_aabb
	node.set_meta("anatomical_fitting",slot);node.set_meta("library_model",str(item.get("model_asset","")));node.set_meta("volume_set",asset)
	return node

static func _toe_tip(data:Array,side:String,toes:Vector3,forward:Vector3)->Vector3:
	var far:=-INF;var low:=INF;var high:=-INF
	for d in data:
		for i in d.vertices.size():
			if d.names[i]!=side+"Toes" or d.protected[i]:continue
			var p:Vector3=d.to_rig*d.vertices[i];far=maxf(far,p.dot(forward));low=minf(low,p.y);high=maxf(high,p.y)
	if not is_finite(far):return toes
	var tip:=toes;tip.y=lerpf(low,high,0.35);return tip+forward*(far-toes.dot(forward))
