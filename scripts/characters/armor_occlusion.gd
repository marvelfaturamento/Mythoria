extends RefCounted
## Hide only skin triangles proven to be directly covered by an equipped
## plate, on a disposable mesh. The original character mesh is never edited.
## This removes body/plate z-fighting in poses without hiding uncovered limbs.
const COVERED:=["Peitoral","Calças","Botas","Cinto","Luvas"]
static func original(actor:MeshInstance3D)->Mesh:
	return actor.get_meta("equipment_original_mesh",actor.mesh) as Mesh

static func cell(p:Vector3,size:float)->Vector3i:
	return Vector3i(floori(p.x/size),floori(p.y/size),floori(p.z/size))

static func coverage(holder:Node3D,size:float)->Dictionary:
	var grid:Dictionary={}
	var triangles:Array=[]
	for child in holder.get_children():
		if not child.has_meta("stuffin3d_asset") or child.get_meta("slot","") not in COVERED:continue
		var part:=child as MeshInstance3D
		if not part or not part.mesh:continue
		for i in part.mesh.get_surface_count():
			var arrays:=part.mesh.surface_get_arrays(i)
			var v:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
			var idx:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
			for k in range(0,idx.size()-2,3):
				var a:=part.transform*v[idx[k]]
				var b:=part.transform*v[idx[k+1]]
				var c:=part.transform*v[idx[k+2]]
				if (b-a).cross(c-a).length_squared()<0.0000000001:continue
				var lo:=cell(a.min(b).min(c),size)
				var hi:=cell(a.max(b).max(c),size)
				var id:=triangles.size()
				triangles.append([a,b,c])
				for x in range(lo.x,hi.x+1):
					for y in range(lo.y,hi.y+1):
						for z in range(lo.z,hi.z+1):
							var key:=Vector3i(x,y,z)
							if not grid.has(key):grid[key]=PackedInt32Array()
							grid[key].append(id)
	return {"grid":grid,"triangles":triangles}

static func covered(p:Vector3,n:Vector3,size:float,height:float,cover:Dictionary)->bool:
	var a:=p-n*height*0.008
	var b:=p+n*height*0.105
	var grid:Dictionary=cover.grid
	var triangles:Array=cover.triangles
	var used:Dictionary={}
	for k in range(5):
		var key:=cell(a.lerp(b,float(k)/4),size)
		var list:PackedInt32Array=grid.get(key,PackedInt32Array())
		for id in list:
			if used.has(id):continue
			used[id]=true
			var t:Array=triangles[id]
			if Geometry3D.segment_intersects_triangle(a,b,t[0],t[1],t[2])!=null:return true
	return false

static func apply(actor:MeshInstance3D,holder:Node3D,data:Array,enabled:bool)->void:
	var base:=original(actor) as ArrayMesh
	if not base:return
	var signatures:Array=[]
	var closed_gloves:=false
	if enabled:
		for child in holder.get_children():
			if child.has_meta("stuffin3d_asset") and child.get_meta("slot","") in COVERED:
				signatures.append(child.get_meta("signature",""))
				if child.get_meta("slot","")=="Luvas":closed_gloves=true
	signatures.sort()
	var signature:=JSON.stringify(signatures)
	if actor.get_meta("equipment_occlusion_signature","")==signature:return
	actor.set_meta("equipment_occlusion_signature",signature)
	var values:=PackedFloat32Array()
	for i in actor.get_blend_shape_count():values.append(actor.get_blend_shape_value(i))
	if signatures.is_empty():
		if actor.has_meta("equipment_original_mesh"):
			actor.mesh=base
			actor.remove_meta("equipment_original_mesh")
			for i in values.size():actor.set_blend_shape_value(i,values[i])
		return
	if data.is_empty():return
	actor.set_meta("equipment_original_mesh",base)
	var height:float=data[0].height
	var size:=maxf(0.015,height*0.043)
	var cover:=coverage(holder,size)
	var replacement:=ArrayMesh.new()
	for i in base.get_blend_shape_count():replacement.add_blend_shape(base.get_blend_shape_name(i))
	replacement.blend_shape_mode=base.blend_shape_mode
	var removed:=0
	for i in base.get_surface_count():
		var a:Array=base.surface_get_arrays(i)
		var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
		var normals:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
		var idx:PackedInt32Array=a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX]!=null else PackedInt32Array()
		if idx.is_empty():
			idx.resize(v.size())
			for k in v.size():idx[k]=k
		var flags:=PackedByteArray();flags.resize(v.size())
		if normals.size()==v.size() and i<data.size():
			var names:PackedStringArray=data[i].names
			if names.size()==v.size():
				for k in v.size():
					# Full closed gauntlets replace the hand surface, including
					# fingers; the forearm and wrist seam remain intact.
					var part:=names[k].trim_prefix("Left").trim_prefix("Right")
					if part=="Hand" and closed_gloves:
						flags[k]=1
						continue
					if part not in ["Hips","Spine","Chest","UpperChest","UpperLeg","LowerLeg"]:continue
					if covered(v[k],normals[k].normalized(),size,height,cover):flags[k]=1
		var out:=PackedInt32Array()
		for k in range(0,idx.size()-2,3):
			var x:=idx[k];var y:=idx[k+1];var z:=idx[k+2]
			if flags[x] and flags[y] and flags[z]:
				removed+=1;continue
			out.append_array(PackedInt32Array([x,y,z]))
		# Keep the original surface and all vertex/bone/shape buffers.
		if out.is_empty():out=idx
		a[Mesh.ARRAY_INDEX]=out
		var format:int=base.surface_get_format(i)&Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
		replacement.add_surface_from_arrays(base.surface_get_primitive_type(i),a,base.surface_get_blend_shape_arrays(i),{},format)
		replacement.surface_set_material(replacement.get_surface_count()-1,base.surface_get_material(i))
	if removed>0 and replacement.get_surface_count()==base.get_surface_count():
		actor.mesh=replacement
		for i in values.size():actor.set_blend_shape_value(i,values[i])
	else:actor.mesh=base
	actor.set_meta("equipment_hidden_triangles",removed)
