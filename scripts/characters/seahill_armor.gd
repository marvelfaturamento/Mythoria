extends RefCounted
## Optional CC0 Seahill pack. Its 17-bone rig is NOT the Mythoria rig.
## Read only the selected GLB, split the suit by dominant skin joint, fit each
## region in the target's rest pose and transfer its body skin weights.
const Shared = preload("res://scripts/characters/shared_animations.gd")
const ARCHIVES := ["res://seahill-armor-complete.zip","res://Seahill_Armor_Complete_v1.0.0.zip","res://Seahill_Armor_Complete.zip","res://assets/equipment/seahill/seahill-armor-complete.zip","res://upload/seahill-armor-complete.zip"]
const Catalog=preload("res://scripts/characters/item_catalog.gd")
const PREFIX := "Seahill_Armor_Complete/Models/GLB/"
const SPECIES := {"velyriano":"hellkin","humano":"human","elfa_noturna":"elf","elfo_noturno":"elf","elfo_claro":"elf","anao":"dwarf","orc":"orc","minotauro":"giantkin","golem":"giantkin","dragonide":"wyrm","lupareo":"hellkin","kitsune":"hellkin","corvo":"human","felino":"hellkin","atlante":"elf","driade":"elf","vampiro":"human"}
const BODY := {"hips":"Hips","chest":"Chest","head":"Head","arm_upper.L":"LeftUpperArm","arm_upper.R":"RightUpperArm","arm_lower.L":"LeftLowerArm","arm_lower.R":"RightLowerArm","mainhand":"RightHand","offhand":"LeftHand","leg_upper.L":"LeftUpperLeg","leg_upper.R":"RightUpperLeg","leg_lower.L":"LeftLowerLeg","leg_lower.R":"RightLowerLeg","foot.L":"LeftFoot","foot.R":"RightFoot","back":"Chest","root":"Hips"}
const SUPPORTED := ["Capacete","Peitoral","Camisa","Ombreiras","Calças","Botas","Luvas","Munhequeiras","Capa"]
static var cache: Dictionary = {}
static var archive_path := ""
static var checked := false
static var archive_entries:Dictionary={}

static func archive() -> String:
	if not checked:
		checked=true
		for path in ARCHIVES:
			if FileAccess.file_exists(path):
				archive_path=path
				break
	return archive_path

static func selection(race: String,slot: String,item: Dictionary,style: String) -> String:
	if slot not in SUPPORTED: return ""
	# Do not force humanoid hard-shell helmets or boots onto beaks, horns or hooves.
	if slot in ["Capacete","Botas"] and race in ["velyriano","dragonide","minotauro","corvo","kitsune","lupareo","felino"]:return ""
	if item.get("model_source","")=="Seahill" and slot in Catalog.SEA_ARMOR.get(item.get("model_asset",""),[]):return str(SPECIES.get(race,"human"))+"_"+str(item.model_asset)+".glb"
	var rarity:=int(item.get("rarity",1))
	var suit: String = {"Placas":"plate" if rarity>=3 else "half_plate","Malha":"chain_mail" if rarity>=3 else "chain_shirt","Couro":"studded_leather" if rarity>=3 else "leather","Tecido":"padded"}.get(style,"padded")
	var variant:=suit
	match slot:
		"Capacete":variant="helmet" if style in ["Placas","Malha"] else "leather_cap"
		"Botas":variant="sabatons" if style in ["Placas","Malha"] else "boots"
		"Luvas":variant="gauntlets" if style in ["Placas","Malha"] else "gloves"
		"Camisa":variant="padded"
		"Capa":variant="cape"
		"Ombreiras":
			if style=="Couro": return ""
		"Calças","Munhequeiras":
			if style not in ["Placas","Malha"]: return ""
			variant="plate" if style=="Placas" else "chain_mail"
	return str(SPECIES.get(race,"human"))+"_"+variant+".glb"

static func available(key:String)->bool:
	if key.is_empty() or archive().is_empty():return false
	if archive_entries.is_empty():
		var zip:=ZIPReader.new()
		if zip.open(archive_path)!=OK:return false
		for entry in zip.get_files():archive_entries[entry]=true
		zip.close()
	return archive_entries.has(PREFIX+key)

static func source(key: String) -> Dictionary:
	if key.is_empty() or archive().is_empty():return {}
	if cache.has(key): return cache[key]
	var zip:=ZIPReader.new()
	if zip.open(archive_path)!=OK:return {}
	var entry:=PREFIX+key
	if not zip.file_exists(entry):zip.close();return {}
	var bytes:=zip.read_file(entry)
	zip.close()
	var doc:=GLTFDocument.new()
	var state:=GLTFState.new()
	if doc.append_from_buffer(bytes,"",state)!=OK:return {}
	var loaded:=doc.generate_scene(state)
	if not loaded:return {}
	var rig:=loaded.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
	var actor:=loaded.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
	var points:Dictionary={}
	for b in rig.get_bone_count():
		var part:String=BODY.get(rig.get_bone_name(b),"")
		if not part.is_empty():points[part]=rig.get_bone_global_rest(b).origin
	var joints:Array[String]=[]
	var to_rig:=Transform3D.IDENTITY
	var transform_found:=false
	for i in actor.skin.get_bind_count():
		var b:=actor.skin.get_bind_bone(i)
		if b<0:b=rig.find_bone(actor.skin.get_bind_name(i))
		joints.append(BODY.get(rig.get_bone_name(b),"") if b>=0 else "")
		if b>=0 and not transform_found:
			to_rig=rig.get_bone_global_rest(b)*actor.skin.get_bind_pose(i)
			transform_found=true
	var surfaces:Array=[]
	for i in actor.mesh.get_surface_count():
		var a:=actor.mesh.surface_get_arrays(i)
		var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
		var n:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
		var uv:PackedVector2Array=a[Mesh.ARRAY_TEX_UV]
		var j:PackedInt32Array=a[Mesh.ARRAY_BONES]
		var w:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS]
		var stride:=int(j.size()/v.size())
		var names:=PackedStringArray()
		for p in v.size():
			var best:=0
			for k in stride:
				if w[p*stride+k]>w[p*stride+best]:best=k
			names.append(joints[j[p*stride+best]])
			v[p]=to_rig*v[p]
			n[p]=(to_rig.basis.inverse().transposed()*n[p]).normalized()
		var indices:PackedInt32Array=a[Mesh.ARRAY_INDEX]
		surfaces.append({"v":v,"n":n,"uv":uv,"names":names,"indices":indices,"material":actor.mesh.surface_get_material(i)})
	var result:Dictionary={"points":points,"surfaces":surfaces}
	loaded.free()
	if cache.size()>=16:cache.erase(cache.keys()[0])
	cache[key]=result
	return result

static func side(name: String) -> String:
	return "Left" if name.begins_with("Left") else ("Right" if name.begins_with("Right") else "")

static func group(slot: String,name: String,source_mesh: bool) -> String:
	var s:=side(name)
	var p:=name.trim_prefix("Left").trim_prefix("Right")
	match slot:
		"Peitoral","Camisa":
			if p in ["Hips","Spine","Chest","UpperChest"]:return "Torso"
		"Ombreiras":
			if p in ["UpperArm","Shoulder"]:return s+"UpperArm"
		"Calças":
			if p in ["UpperLeg","LowerLeg"]:return s+"Leg"
		"Botas":
			if p in ["Foot","Toes","LowerLeg"]:return s+"Foot"
		"Luvas":
			if p=="Hand" or (source_mesh and p=="LowerArm"):return s+"Hand"
		"Munhequeiras":
			if p=="LowerArm":return s+"LowerArm"
		"Capacete":
			if p=="Head":return "Head"
		"Capa":
			if p in ["Hips","Spine","Chest","UpperChest"]:return "Torso"
	return ""

static func frame(points: Dictionary,g: String,forward: Vector3) -> Transform3D:
	var s:=side(g)
	var p:=g.trim_prefix("Left").trim_prefix("Right")
	var start:Vector3=points.get("Hips",Vector3.ZERO)
	var end:=start+Vector3.UP
	match p:
		"UpperArm":
			start=points.get(s+"UpperArm",start);end=points.get(s+"LowerArm",start+Vector3.DOWN)
		"LowerArm","Hand":
			start=points.get(s+"LowerArm",start);end=points.get(s+"Hand",start+Vector3.DOWN)
		"Leg":
			start=points.get(s+"UpperLeg",start);end=points.get(s+"Foot",start+Vector3.DOWN)
		"Foot":
			start=points.get(s+"Foot",start);end=start+Vector3.UP
		"Head":
			start=points.get("Head",start);end=start+Vector3.UP
		"Torso":
			end=start+Vector3.UP
	var y:=(end-start).normalized()
	if y.length_squared()<0.01:y=Vector3.UP
	var z:=(forward-y*forward.dot(y)).normalized()
	if z.length_squared()<0.01:z=Vector3.RIGHT
	var x:=y.cross(z).normalized()
	z=x.cross(y).normalized()
	return Transform3D(Basis(x,y,z),start)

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

static func fit(rig:Skeleton3D,actor:MeshInstance3D,holder:Node3D,data:Array,slot:String,item:Dictionary,style:String,race:String,bit:int) -> MeshInstance3D:
	var key:=selection(race,slot,item,style)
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
			if (int(d.masks[i]) & bit)==0 and slot!="Capa":continue
			var g:=group(slot,d.names[i],false)
			if g.is_empty():continue
			if not groups.has(g):
				groups[g]={"frame":frame(points,g,forward),"v":PackedVector3Array(),"j":[],"w":[]}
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
		t.grid={}
		for i in t.v.size():
			var c:=cell(t.v[i],height*0.05)
			if not t.grid.has(c):t.grid[c]=[]
			t.grid[c].append(i)
	var out:=ArrayMesh.new()
	for surface in src.surfaces:
		var source_groups:Dictionary={}
		var v:PackedVector3Array=surface.v
		var names:PackedStringArray=surface.names
		var indices:PackedInt32Array=surface.indices
		for i in range(0,indices.size()-2,3):
			var a:=indices[i];var b:=indices[i+1];var c:=indices[i+2]
			var ga:=group(slot,names[a],true);var gb:=group(slot,names[b],true);var gc:=group(slot,names[c],true)
			var g:=ga if ga==gb or ga==gc else (gb if gb==gc else "")
			if not groups.has(g):continue
			if not source_groups.has(g):
				source_groups[g]={"frame":frame(src.points,g,Vector3.BACK),"indices":PackedInt32Array(),"map":{},"picked":PackedInt32Array(),"v":PackedVector3Array()}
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
			var padding:=height*(0.012 if slot in ["Camisa","Luvas","Calças"] else 0.020)
			target=target.grow(padding)
			if slot=="Capa":
				target.position.y-=height*0.40
				target.size.y+=height*0.40
				target.position.z=t.bounds.position.z-height*0.14
				target.size.z=height*0.10
				target=target.grow(height*0.01)
			var ratio:=target.size/sbox.size
			var vout:=PackedVector3Array()
			var nout:=PackedVector3Array()
			var uvout:=PackedVector2Array()
			var jout:=PackedInt32Array()
			var wout:=PackedFloat32Array()
			# All resulting mesh coordinates use the original body skin's bind space.
			var to_actor:Transform3D=data[0].to_rig.affine_inverse()
			var normal_transform:Basis=(to_actor.basis*t.frame.basis*Basis.from_scale(ratio)*sg.frame.basis.inverse()).inverse().transposed()
			for i in sg.picked.size():
				var p:Vector3=target.position+(sg.v[i]-sbox.position)*ratio
				var closest:=nearest(p,t.grid,t.v,height*0.05)
				vout.append(to_actor*(t.frame*p))
				nout.append((normal_transform*surface.n[sg.picked[i]]).normalized())
				uvout.append(surface.uv[sg.picked[i]])
				jout.append_array(t.j[closest]);wout.append_array(t.w[closest])
			var arrays:=[];arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX]=vout;arrays[Mesh.ARRAY_NORMAL]=nout;arrays[Mesh.ARRAY_TEX_UV]=uvout
			arrays[Mesh.ARRAY_BONES]=jout;arrays[Mesh.ARRAY_WEIGHTS]=wout;arrays[Mesh.ARRAY_INDEX]=sg.indices
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
			var mat:=surface.material.duplicate() as StandardMaterial3D
			mat.cull_mode=BaseMaterial3D.CULL_DISABLED
			mat.roughness=0.65 if style in ["Placas","Malha"] else 0.85
			mat.metallic=0.42 if style=="Placas" else (0.2 if style=="Malha" else 0.0)
			out.surface_set_material(out.get_surface_count()-1,mat)
	if out.get_surface_count()==0:return null
	var node:=MeshInstance3D.new()
	node.name="Seahill_"+slot
	node.mesh=out
	node.skin=actor.skin
	holder.add_child(node)
	node.skeleton=node.get_path_to(rig)
	node.custom_aabb=actor.custom_aabb
	node.set_meta("seahill_asset",key)
	return node

## Preview the requested GLB's actual slot, not a generic breastplate icon.
static func display_mesh(key:String,slot:String)->MeshInstance3D:
	var src:=source(key)
	if src.is_empty():return null
	var mesh:=ArrayMesh.new()
	for surface in src.surfaces:
		var v:=PackedVector3Array();var n:=PackedVector3Array();var uv:=PackedVector2Array();var indices:=PackedInt32Array()
		var remap:Dictionary={}
		for i in range(0,surface.indices.size()-2,3):
			var a:int=surface.indices[i];var b:int=surface.indices[i+1];var c:int=surface.indices[i+2]
			var ga:=group(slot,surface.names[a],true);var gb:=group(slot,surface.names[b],true);var gc:=group(slot,surface.names[c],true)
			var g:=ga if ga==gb or ga==gc else (gb if gb==gc else "")
			if g.is_empty():continue
			for index in [a,b,c]:
				if not remap.has(index):
					remap[index]=v.size();v.append(surface.v[index]);n.append(surface.n[index]);uv.append(surface.uv[index])
				indices.append(remap[index])
		if indices.is_empty():continue
		var arrays:=[];arrays.resize(Mesh.ARRAY_MAX);arrays[Mesh.ARRAY_VERTEX]=v;arrays[Mesh.ARRAY_NORMAL]=n;arrays[Mesh.ARRAY_TEX_UV]=uv;arrays[Mesh.ARRAY_INDEX]=indices
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays);mesh.surface_set_material(mesh.get_surface_count()-1,surface.material)
	if mesh.get_surface_count()==0:return null
	var node:=MeshInstance3D.new();node.mesh=mesh;return node

