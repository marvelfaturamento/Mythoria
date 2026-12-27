extends RefCounted
## CC0 Stuffin3D armor. Source models are unrigged. Import only the selected
## non-raw mesh and preserve its PBR textures; separate slots by anatomical region.
const Shared = preload("res://scripts/characters/shared_animations.gd")
const ARCHIVE := "free-knight-armor-medieval-weapons-3d-glb.zip"
const FOLDER := "res://assets/equipment/stuffin3d/"
const EXOTIC := ["minotauro","dragonide","corvo","kitsune","lupareo","felino"]
const SUPPORTED := ["Peitoral","Ombreiras","Calças","Cinto","Luvas","Munhequeiras","Botas","Capacete"]
static var cache: Dictionary = {}

static func source_key(slot:String,item:Dictionary,race:String,style:String)->String:
	if style!="Placas" or slot not in SUPPORTED:return ""
	if slot=="Capacete" and race in EXOTIC:return ""
	match slot:
		"Capacete":return "knight-great-helm"
		"Luvas","Munhequeiras":return "knight-gauntlets"
		"Botas":return "steel-greaves"
	var rarity:=int(item.get("rarity",1))
	if rarity>=4 or (race=="minotauro" and rarity>=3):return "boss-knight-pauldrons"
	if rarity>=3:return "knight-breastplate-legendary"
	return "knight-breastplate"

static func archive_path()->String:
	for path in ["res://"+ARCHIVE,FOLDER+ARCHIVE,"res://upload/"+ARCHIVE]:
		if FileAccess.file_exists(path):return path
	return ""

static func source(key:String)->Dictionary:
	if key.is_empty():return {}
	if cache.has(key):return cache[key]
	var path:=FOLDER+key+".glb"
	var bytes:=PackedByteArray()
	if FileAccess.file_exists(path):
		bytes=FileAccess.get_file_as_bytes(path)
	else:
		var pack:=archive_path()
		if pack.is_empty():return {}
		var reader:=ZIPReader.new()
		if reader.open(pack)!=OK:return {}
		if reader.file_exists(key+".glb"):bytes=reader.read_file(key+".glb")
		reader.close()
	if bytes.is_empty():return {}
	var doc:=GLTFDocument.new()
	var state:=GLTFState.new()
	if doc.append_from_buffer(bytes,"",state)!=OK:return {}
	var scene:=doc.generate_scene(state)
	if not scene:return {}
	var surfaces:Array=[]
	var complete:=PackedVector3Array()
	var meshes:=scene.find_children("*","MeshInstance3D",true,false)
	if scene is MeshInstance3D:meshes.push_front(scene)
	for mesh_node in meshes:
		var node:=mesh_node as MeshInstance3D
		if not node.mesh:continue
		# GLB source has a single, identity-transformed mesh.
		var xf:=node.transform
		for i in node.mesh.get_surface_count():
			var a:=node.mesh.surface_get_arrays(i)
			if a[Mesh.ARRAY_VERTEX]==null or a[Mesh.ARRAY_NORMAL]==null or a[Mesh.ARRAY_TEX_UV]==null:continue
			var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
			var n:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
			var uv:PackedVector2Array=a[Mesh.ARRAY_TEX_UV]
			var tangents:PackedFloat32Array=a[Mesh.ARRAY_TANGENT] if a[Mesh.ARRAY_TANGENT]!=null else PackedFloat32Array()
			var indices:PackedInt32Array=a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX]!=null else PackedInt32Array()
			if indices.is_empty():
				indices.resize(v.size())
				for j in v.size():indices[j]=j
			for j in v.size():
				v[j]=xf*v[j]
				n[j]=(xf.basis.inverse().transposed()*n[j]).normalized()
			complete.append_array(v)
			surfaces.append({"v":v,"n":n,"uv":uv,"tangents":tangents,"indices":indices,"material":node.mesh.surface_get_material(i)})
	scene.free()
	if surfaces.is_empty():return {}
	var result:Dictionary={"surfaces":surfaces,"box":bounds(complete)}
	cache[key]=result
	return result

static func side_for(name:String)->String:
	if name.begins_with("Left"):return "Left"
	if name.begins_with("Right"):return "Right"
	return ""

static func target_group(slot:String,name:String,exotic:bool)->String:
	var s:=side_for(name)
	var p:=name.trim_prefix("Left").trim_prefix("Right")
	match slot:
		"Peitoral","Cinto":
			if p in ["Hips","Spine","Chest","UpperChest"]:return "Torso"
		"Ombreiras":
			if p in ["UpperArm","Shoulder"]:return s+"UpperArm"
		"Calças":
			if p=="UpperLeg":return s+"UpperLeg"
		"Botas":
			if p=="LowerLeg" or (not exotic and p in ["Foot","Toes"]):return s+"Foot"
		"Luvas":
			if p=="Hand":return s+"Hand"
		"Munhequeiras":
			if p=="LowerArm":return s+"LowerArm"
		"Capacete":
			if p=="Head":return "Head"
	return ""

static func source_group(slot:String,p:Vector3,box:AABB,key:String,exotic:bool)->String:
	var h:float=(p.y-box.position.y)/maxf(box.size.y,0.00001)
	var x:float=absf(p.x-box.get_center().x)/maxf(box.size.x*0.5,0.00001)
	var s:="Left" if p.x>box.get_center().x else "Right"
	if slot=="Capacete":return "Head"
	if slot=="Luvas":return s+"Hand" if h<0.34 else ""
	if slot=="Munhequeiras":return s+"LowerArm" if h>=0.34 else ""
	if slot=="Botas":return s+"Foot" if (not exotic or h>0.24) else ""
	# Full suits: non-overlapping spatial cuts, calibrated to front view.
	var boss:=key.begins_with("boss")
	var edge:=0.52 if boss else 0.56
	match slot:
		"Peitoral":
			if h>=0.56 and h<0.83 and x<edge:return "Torso"
		"Cinto":
			if h>=0.49 and h<0.56 and x<edge:return "Torso"
		"Ombreiras":
			if h>=0.69 and h<0.91 and x>=edge:return s+"UpperArm"
		"Calças":
			if h>=0.25 and h<0.49 and x<0.64 and x>0.08:return s+"UpperLeg"
	return ""

static func axes(points:Dictionary,g:String,forward:Vector3)->Transform3D:
	var side:=side_for(g)
	var part:=g.trim_prefix("Left").trim_prefix("Right")
	var start:Vector3=points.get("Hips",Vector3.ZERO)
	var end:=start+Vector3.UP
	match part:
		"UpperArm":
			start=points.get(side+"UpperArm",start);end=points.get(side+"LowerArm",start+Vector3.DOWN)
		"UpperLeg":
			start=points.get(side+"UpperLeg",start);end=points.get(side+"LowerLeg",start+Vector3.DOWN)
		"LowerArm","Hand":
			start=points.get(side+"LowerArm",start);end=points.get(side+"Hand",start+Vector3.DOWN)
		"Foot":
			start=points.get(side+"Foot",start);end=points.get(side+"LowerLeg",start+Vector3.UP)
		"Head":
			start=points.get("Head",start);end=start+Vector3.UP
	var y:=(end-start).normalized()
	if y.length_squared()<0.01:y=Vector3.UP
	var z:=(forward-y*forward.dot(y)).normalized()
	if z.length_squared()<0.01:z=Vector3.RIGHT
	var x:=y.cross(z).normalized()
	z=x.cross(y).normalized()
	return Transform3D(Basis(x,y,z),start)

static func source_frame(g:String)->Transform3D:
	# The source suits are upright with their arms hanging beside the torso.
	var down:=g.ends_with("UpperArm") or g.ends_with("UpperLeg") or g.ends_with("LowerArm") or g.ends_with("Hand")
	return Transform3D(Basis(Vector3.LEFT,Vector3.DOWN,Vector3.BACK) if down else Basis.IDENTITY,Vector3.ZERO)

static func bounds(values: PackedVector3Array) -> AABB:
	if values.is_empty():return AABB()
	var b:=AABB(values[0],Vector3.ZERO)
	for p in values:b=b.expand(p)
	return b

static func cell(p:Vector3,size:float) -> Vector3i:
	return Vector3i(floori(p.x/size),floori(p.y/size),floori(p.z/size))

static func nearest(p:Vector3,grid:Dictionary,values:PackedVector3Array,size:float) -> int:
	var c:=cell(p,size)
	var best:=-1
	var distance:=INF
	for x in range(-1,2):
		for y in range(-1,2):
			for z in range(-1,2):
				var bucket: Array=grid.get(c+Vector3i(x,y,z),[])
				var step:=maxi(1,ceili(float(bucket.size())/96.0))
				for k in range(0,bucket.size(),step):
					var i: int=bucket[k]
					var d:=p.distance_squared_to(values[i])
					if d<distance:distance=d;best=i
	if best<0:
		var step:=maxi(1,int(values.size()/300))
		for i in range(0,values.size(),step):
			var d:=p.distance_squared_to(values[i])
			if d<distance:distance=d;best=i
	return best

# Cross-section envelope in the target bone frame. A pure bounding-box fit
# can leave the breastplate inside a muscular chest; push the shell outside
# the actual skin contour instead of making a solid block.
const LEVELS:=16
const SECTORS:=32
static func envelope(values:PackedVector3Array,box:AABB)->PackedFloat32Array:
	var radii:=PackedFloat32Array()
	radii.resize(LEVELS*SECTORS)
	var center:=box.get_center()
	for p in values:
		var d:=Vector2(p.x-center.x,p.z-center.z)
		var y:=clampi(roundi((p.y-box.position.y)/maxf(box.size.y,0.0001)*(LEVELS-1)),0,LEVELS-1)
		var a:=posmod(roundi((atan2(d.y,d.x)+PI)/TAU*SECTORS),SECTORS)
		var index:=y*SECTORS+a
		radii[index]=maxf(radii[index],d.length())
	return radii

static func clear_body(p:Vector3,box:AABB,radii:PackedFloat32Array,pad:float)->Vector3:
	var center:=box.get_center()
	var d:=Vector2(p.x-center.x,p.z-center.z)
	if d.length_squared()<0.0000001:return p
	var y:=clampi(roundi((p.y-box.position.y)/maxf(box.size.y,0.0001)*(LEVELS-1)),0,LEVELS-1)
	var a:=posmod(roundi((atan2(d.y,d.x)+PI)/TAU*SECTORS),SECTORS)
	var radius:=0.0
	for dy in range(-1,2):
		for da in range(-2,3):
			var idx:=clampi(y+dy,0,LEVELS-1)*SECTORS+posmod(a+da,SECTORS)
			radius=maxf(radius,radii[idx])
	if radius>0.0 and d.length()<radius+pad:
		d=d.normalized()*(radius+pad)
		p.x=center.x+d.x
		p.z=center.z+d.y
	return p

static func fit(rig:Skeleton3D,actor:MeshInstance3D,holder:Node3D,data:Array,slot:String,item:Dictionary,style:String,race:String,bit:int) -> MeshInstance3D:
	var key:=source_key(slot,item,race,style)
	var exotic:=race in EXOTIC
	var src:=source(key)
	if src.is_empty() or data.is_empty():return null
	var points:Dictionary={}
	for i in rig.get_bone_count():
		var name:=Shared.source_bone(rig.get_bone_name(i),rig)
		points[name]=rig.get_bone_global_rest(i).origin
	var forward:=Vector3.BACK
	if points.has("LeftToes") and points.has("LeftFoot"):
		if (points.LeftToes.z-points.LeftFoot.z)<0:forward=Vector3.FORWARD
	var height:float=data[0].height
	var groups:Dictionary={}
	# Target shell points, anatomical region and the exact skin binding of the hero.
	for d in data:
		var to_rig:Transform3D=d.to_rig
		for i in d.vertices.size():
			if (int(d.masks[i]) & bit)==0 and slot!="Capacete" and not (slot=="Botas" and d.names[i].ends_with("LowerLeg")):continue
			var g:=target_group(slot,d.names[i],exotic)
			if g.is_empty():continue
			if not groups.has(g):
				groups[g]={"frame":axes(points,g,forward),"v":PackedVector3Array(),"j":[],"w":[]}
			var t:Dictionary=groups[g]
			var local:Vector3=t.frame.affine_inverse()*(to_rig*d.vertices[i])
			t.v.append(local)
			var joints:=PackedInt32Array()
			var weights:=PackedFloat32Array()
			# Godot permits 4 or 8 influences. Preserve the original actor's bind indices.
			for k in d.stride:
				joints.append(d.joints[i*d.stride+k])
				weights.append(d.weights[i*d.stride+k])
			while joints.size()<8:joints.append(0);weights.append(0.0)
			t.j.append(joints);t.w.append(weights)
	for g in groups.keys():
		var t:Dictionary=groups[g]
		if t.v.size()<3:groups.erase(g);continue
		t.bounds=bounds(t.v)
		if minf(t.bounds.size.x,minf(t.bounds.size.y,t.bounds.size.z))<height*0.005:groups.erase(g);continue
		t.envelope=envelope(t.v,t.bounds)
		t.grid={}
		for i in t.v.size():
			var c:=cell(t.v[i],height*0.05)
			if not t.grid.has(c):t.grid[c]=[]
			t.grid[c].append(i)
	var out:=ArrayMesh.new()
	for surface in src.surfaces:
		var source_groups:Dictionary={}
		var v:PackedVector3Array=surface.v
		var indices:PackedInt32Array=surface.indices
		for i in range(0,indices.size()-2,3):
			var a:=indices[i];var b:=indices[i+1];var c:=indices[i+2]
			var center:Vector3=(v[a]+v[b]+v[c])/3.0
			var g:=source_group(slot,center,src.box,key,exotic)
			if not groups.has(g):continue
			if not source_groups.has(g):
				source_groups[g]={"frame":source_frame(g),"indices":PackedInt32Array(),"map":{},"picked":PackedInt32Array(),"v":PackedVector3Array()}
			var sg:Dictionary=source_groups[g]
			for index in [a,b,c]:
				if not sg.map.has(index):
					sg.map[index]=sg.picked.size()
					sg.picked.append(index)
					sg.v.append(sg.frame.affine_inverse()*v[index])
				sg.indices.append(sg.map[index])
		for g in source_groups:
			var sg:Dictionary=source_groups[g]
			var t:Dictionary=groups[g]
			var sbox:=bounds(sg.v)
			if minf(sbox.size.x,minf(sbox.size.y,sbox.size.z))<0.0001:continue
			var target:AABB=t.bounds
			var padding:=height*(0.010 if slot in ["Luvas","Calças","Cinto"] else 0.018)
			target=target.grow(padding)
			if slot=="Ombreiras":
				# Give ornate pauldrons volume without distorting the hero.
				target=target.grow(height*0.014)
			if slot=="Botas" and exotic:
				# No closed sabatons over hoof or paw geometry.
				target.position.y=maxf(target.position.y,0.06*height)
				target.size.y=maxf(target.size.y-0.06*height,0.03*height)
			var ratio:=target.size/sbox.size
			var vout:=PackedVector3Array()
			var nout:=PackedVector3Array()
			var uvout:=PackedVector2Array()
			var tout:=PackedFloat32Array()
			var jout:=PackedInt32Array()
			var wout:=PackedFloat32Array()
			# All resulting mesh coordinates use the original body skin's bind space.
			var to_actor:Transform3D=data[0].to_rig.affine_inverse()
			var position_transform:Basis=to_actor.basis*t.frame.basis*Basis.from_scale(ratio)*sg.frame.basis.inverse()
			var normal_transform:Basis=position_transform.inverse().transposed()
			for i in sg.picked.size():
				var p:Vector3=target.position+(sg.v[i]-sbox.position)*ratio
				if slot in ["Peitoral","Calças","Cinto","Botas"]:
					p=clear_body(p,t.bounds,t.envelope,height*0.012)
				var closest:=nearest(p,t.grid,t.v,height*0.05)
				vout.append(to_actor*(t.frame*p))
				var index:int=sg.picked[i]
				var normal:Vector3=(normal_transform*surface.n[index]).normalized()
				nout.append(normal)
				if surface.tangents.size()==v.size()*4:
					var k:=index*4
					var tangent:=position_transform*Vector3(surface.tangents[k],surface.tangents[k+1],surface.tangents[k+2])
					tangent=(tangent-normal*tangent.dot(normal)).normalized()
					tout.append_array(PackedFloat32Array([tangent.x,tangent.y,tangent.z,surface.tangents[k+3]]))
				uvout.append(surface.uv[sg.picked[i]])
				jout.append_array(t.j[closest]);wout.append_array(t.w[closest])
			var arrays:=[];arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX]=vout;arrays[Mesh.ARRAY_NORMAL]=nout;arrays[Mesh.ARRAY_TEX_UV]=uvout
			arrays[Mesh.ARRAY_BONES]=jout;arrays[Mesh.ARRAY_WEIGHTS]=wout;arrays[Mesh.ARRAY_INDEX]=sg.indices
			if tout.size()==vout.size()*4:arrays[Mesh.ARRAY_TANGENT]=tout
			var previous:=out.get_surface_count()
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
			if out.get_surface_count()==previous:continue
			var mat:=surface.material.duplicate() as StandardMaterial3D if surface.material is StandardMaterial3D else StandardMaterial3D.new()
			mat.cull_mode=BaseMaterial3D.CULL_DISABLED
			out.surface_set_material(out.get_surface_count()-1,mat)
	if out.get_surface_count()==0:return null
	var node:=MeshInstance3D.new()
	node.name="Stuffin3D_"+slot
	node.mesh=out
	node.skin=actor.skin
	holder.add_child(node)
	node.skeleton=node.get_path_to(rig)
	node.custom_aabb=actor.custom_aabb
	node.set_meta("stuffin3d_asset",key)
	return node
