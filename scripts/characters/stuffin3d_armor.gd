extends RefCounted
## CC0 Stuffin3D armor. Source models are unrigged. Import only the selected
## non-raw mesh and preserve its PBR textures; separate slots by anatomical region.
const Catalog = preload("res://scripts/characters/item_catalog.gd")
const Shared = preload("res://scripts/characters/shared_animations.gd")
const Anchors = preload("res://scripts/characters/armor_anchors.gd")
const ARCHIVE := "free-knight-armor-medieval-weapons-3d-glb.zip"
const FOLDER := "res://assets/equipment/stuffin3d/"
const EXOTIC := ["velyriano","minotauro","draenei","draenei_like","draenei_feminina","dragonide","corvo","kitsune","lupareo","felino"]
const SUPPORTED := ["Peitoral","Ombreiras","Calças","Cinto","Luvas","Munhequeiras","Botas","Capacete"]
static var cache: Dictionary = {}
static var archive_entries:Dictionary={}
static var entries_path:=""

static func source_key(slot:String,item:Dictionary,race:String,style:String)->String:
	if style!="Placas" or slot not in SUPPORTED:return ""
	if slot=="Capacete" and race in EXOTIC and race not in ["minotauro","kitsune"]:return ""
	if item.get("model_source","")=="Stuffin3D" and slot in Catalog.STUFFIN_ARMOR.get(item.get("model_asset",""),[]):return str(item.model_asset)
	match slot:
		"Capacete":return "knight-great-helm"
		"Luvas","Munhequeiras":return "knight-gauntlets"
		"Botas":return "steel-greaves"
	return Catalog.plate_set(item)

static func archive_path()->String:
	for path in ["res://"+ARCHIVE,FOLDER+ARCHIVE,"res://upload/"+ARCHIVE]:
		if FileAccess.file_exists(path):return path
	return ""

static func available(key:String)->bool:
	if key.is_empty():return false
	var path:="res://assets/equipment/weapons/"+key.trim_prefix("kaykit/")+".glb" if key.begins_with("kaykit/") else FOLDER+key+".glb"
	if FileAccess.file_exists(path):return true
	if key.begins_with("kaykit/"):return false
	var pack:=archive_path()
	if pack.is_empty():return false
	if entries_path!=pack:
		archive_entries.clear();var zip:=ZIPReader.new()
		if zip.open(pack)!=OK:return false
		for entry in zip.get_files():archive_entries[entry]=true
		zip.close();entries_path=pack
	return archive_entries.has(key+".glb")

static func source(key:String)->Dictionary:
	if key.is_empty():return {}
	if cache.has(key):return cache[key]
	var path:="res://assets/equipment/weapons/"+key.trim_prefix("kaykit/")+".glb" if key.begins_with("kaykit/") else FOLDER+key+".glb"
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
	if cache.size()>=8:cache.erase(cache.keys()[0])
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
	if slot=="Capacete":return "Head" if not exotic or h>=0.49 else ""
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
			var low:=0.67 if boss else (0.72 if key=="knight-pauldrons" else 0.71)
			var high:=0.92 if boss or key=="knight-pauldrons" else 0.87
			if h>=low and h<high and x>=0.36 and x<0.99:return s+"UpperArm"
		"Calças":
			if h>=0.25 and h<0.49 and x<0.64 and x>0.08:return s+"UpperLeg"
	return ""

## Source profiles describe the geometry of the shared library, not the hero.
static func anatomical_source_group(slot:String,p:Vector3,box:AABB,key:String,exotic:bool=false)->String:
	var h:float=(p.y-box.position.y)/maxf(box.size.y,0.00001)
	var x:float=absf(p.x-box.get_center().x)/maxf(box.size.x*0.5,0.00001)
	var side:="Left" if p.x>box.get_center().x else "Right"
	match slot:
		"Calças":
			if h>=0.36 and h<0.57 and x>=0.17 and x<0.67:return side+"ThighPlate"
			if h>=0.19 and h<0.35 and x>=0.13 and x<0.69:return side+"Knee"
			return ""
		"Luvas":
			# This source is a closed fist: retain its palm plate, not the
			# clenched fingers. The hero's own articulated glove fingers remain.
			return side+"Hand" if h>=0.17 and h<0.43 else ""
		"Munhequeiras":
			return side+"LowerArm" if h>=0.43 else ""
		"Peitoral":
			return "Torso" if h>=0.57 and h<0.82 and x<0.43 else ""
		"Cinto":
			return "Torso" if h>=0.52 and h<0.61 and x<0.48 else ""
	return source_group(slot,p,box,key,exotic)

static func clamp_profile_vertex(p:Vector3,slot:String,g:String,box:AABB,key:String)->Vector3:
	var low:=0.0;var high:=1.0;var inner:=0.0;var outer:=1.0
	match slot:
		"Ombreiras":
			low=0.67 if key.begins_with("boss") else (0.72 if key=="knight-pauldrons" else 0.71)
			high=0.92 if key.begins_with("boss") or key=="knight-pauldrons" else 0.87
			inner=0.36;outer=0.99
		"Calças":
			if g.ends_with("Knee"):low=0.19;high=0.35;inner=0.13;outer=0.69
			else:low=0.36;high=0.57;inner=0.17;outer=0.67
		"Luvas":low=0.17;high=0.43
		"Munhequeiras":low=0.43
		"Peitoral":low=0.57;high=0.82;outer=0.43
		"Cinto":low=0.52;high=0.61;outer=0.48
		_:return p
	p.y=clampf(p.y,box.position.y+box.size.y*low,box.position.y+box.size.y*high)
	var center:=box.get_center().x
	var half:=box.size.x*0.5
	if side_for(g)=="Left":p.x=clampf(p.x,center+half*inner,center+half*outer)
	elif side_for(g)=="Right":p.x=clampf(p.x,center-half*outer,center-half*inner)
	else:p.x=clampf(p.x,center-half*outer,center+half*outer)
	return p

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
	var down:=g.ends_with("UpperArm") or g.ends_with("UpperLeg") or g.ends_with("LowerArm") or g.ends_with("Hand") or g.ends_with("ThighPlate") or g.ends_with("Knee")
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

static func radial_sample(p:Vector3,box:AABB,radii:PackedFloat32Array)->float:
	var center:=box.get_center()
	var d:=Vector2(p.x-center.x,p.z-center.z)
	var y:=clampi(roundi((p.y-box.position.y)/maxf(box.size.y,0.0001)*(LEVELS-1)),0,LEVELS-1)
	var a:=posmod(roundi((atan2(d.y,d.x)+PI)/TAU*SECTORS),SECTORS)
	var radius:=0.0
	for dy in range(-1,2):
		for da in range(-2,3):
			var idx:=clampi(y+dy,0,LEVELS-1)*SECTORS+posmod(a+da,SECTORS)
			radius=maxf(radius,radii[idx])
	return radius

# Uniform transverse expansion for each plate. Unlike pointwise radial
# clamping, this preserves the thickness, UVs and order of nested surfaces.
static func shell_scale(values:PackedVector3Array,target:AABB,body:AABB,radii:PackedFloat32Array,pad:float)->float:
	var source_radii:=envelope(values,target)
	var factor:=1.0
	for y in range(1,LEVELS-1):
		for a in SECTORS:
			var theta:=float(a)*TAU/SECTORS-PI
			var dir:=Vector2(cos(theta),sin(theta))
			var p:=target.get_center()+Vector3(dir.x,0,dir.y)
			p.y=target.position.y+float(y)/float(LEVELS-1)*target.size.y
			var r:=radial_sample(p,body,radii)
			var outer:=radial_sample(p,target,source_radii)
			# Don't overinflate at open seams or cut rims.
			if outer>pad*2.0 and r>0.0:factor=maxf(factor,(r+pad)/outer)
	return clampf(factor,1.0,1.24)

## Clearance must be measured on the body, not on the source suit.
## Project only the penetrating part of the hard shell beyond its local skin
## contour. Outer sculpted features stay untouched.
static func plate_clearance(groups:Dictionary,data:Array,slot:String,height:float)->void:
	for g in groups:
		var t:Dictionary=groups[g]
		var box:AABB=t.bounds
		var samples:=PackedVector3Array()
		var side:=side_for(g)
		var inv:Transform3D=t.frame.affine_inverse()
		for d in data:
			for i in d.vertices.size():
				if d.hair[i]:continue
				var name:String=d.names[i]
				var part:=name.trim_prefix("Left").trim_prefix("Right")
				if slot=="Peitoral" or slot=="Cinto":
					if part not in ["Hips","Spine","Chest","UpperChest"]:continue
				else:
					if side_for(name)!=side:continue
					match slot:
						"Ombreiras":
							if part not in ["Shoulder","UpperArm"]:continue
						"Calças":
							if part not in ["UpperLeg","LowerLeg"]:continue
						"Luvas":
							if part!="Hand":continue
						"Munhequeiras":
							if part!="LowerArm":continue
				var p:Vector3=inv*(d.to_rig*d.vertices[i])
				if p.y<box.position.y-height*0.008 or p.y>box.end.y+height*0.008:continue
				samples.append(p)
		if samples.size()>3:
			t.clearance=envelope(samples,box)

# Interpolate the measured contour instead of moving adjacent vertices to
# unrelated grid steps. One displacement per section preserves metal relief.
static func inner_envelope(values:PackedVector3Array,box:AABB)->PackedFloat32Array:
	var radii:=PackedFloat32Array()
	radii.resize(LEVELS*SECTORS)
	var center:=box.get_center()
	for p in values:
		var d:=Vector2(p.x-center.x,p.z-center.z)
		var y:=clampi(roundi((p.y-box.position.y)/maxf(box.size.y,0.0001)*(LEVELS-1)),0,LEVELS-1)
		var a:=posmod(roundi((atan2(d.y,d.x)+PI)/TAU*SECTORS),SECTORS)
		var index:=y*SECTORS+a
		if radii[index]==0.0:radii[index]=d.length()
		else:radii[index]=minf(radii[index],d.length())
	return radii

static func smooth_radius(p:Vector3,box:AABB,radii:PackedFloat32Array,inner:bool=false)->float:
	var center:=box.get_center()
	var d:=Vector2(p.x-center.x,p.z-center.z)
	var y:=clampf((p.y-box.position.y)/maxf(box.size.y,0.0001)*(LEVELS-1),0.0,float(LEVELS-1))
	var a:=(atan2(d.y,d.x)+PI)/TAU*SECTORS
	var yi:=floori(y);var ai:=floori(a)
	var samples:=PackedFloat32Array()
	for dy in 2:
		for da in 2:
			var value:=0.0
			for ky in range(-1,2):
				for ka in range(-1,2):
					var index:=clampi(yi+dy+ky,0,LEVELS-1)*SECTORS+posmod(ai+da+ka,SECTORS)
					var r:=radii[index]
					if inner:
						if r>0.0:value=r if value==0.0 else minf(value,r)
					else:value=maxf(value,r)
			samples.append(value)
	return lerpf(lerpf(samples[0],samples[1],a-ai),lerpf(samples[2],samples[3],a-ai),y-yi)

static func clear_plate(p:Vector3,target:AABB,t:Dictionary,height:float,slot:String)->Vector3:
	if not t.has("clearance") or not t.has("source_envelope"):return p
	var center:=target.get_center()
	var offset:=Vector2(p.x-center.x,p.z-center.z)
	var radius:=offset.length()
	if radius<height*0.001:return p
	var body:=smooth_radius(p,target,t.clearance)
	var shell:=smooth_radius(p,target,t.source_envelope,slot in ["Peitoral","Cinto"])
	if body<=0.0 or shell<=0.0:return p
	var gap:=height*(0.013 if slot in ["Peitoral","Calças","Cinto"] else 0.006)
	# Move the whole section together. The embossed details and thickness
	# remain relative to the same smooth outer contour.
	var shift:=clampf(body+gap-shell*0.91,0.0,height*(0.070 if slot=="Peitoral" else 0.055))
	var expanded:=offset*(1.0+shift/radius)
	if slot in ["Peitoral","Cinto"]:
		# Avoid ballooning the waist or shoulders while clearing the torso.
		var margin:=height*(0.020 if slot=="Peitoral" else 0.012)
		expanded.x=clampf(expanded.x,-target.size.x*0.5-margin,target.size.x*0.5+margin)
		expanded.y=clampf(expanded.y,-target.size.z*0.5-margin,target.size.z*0.5+margin)
	p.x=center.x+expanded.x;p.z=center.z+expanded.y
	return p

static func stable_bind(rig:Skeleton3D,skin:Skin,name:String)->int:
	var bone:=Shared.target_bone(rig,name)
	if bone<0:return -1
	for i in skin.get_bind_count():
		if skin.get_bind_bone(i)==bone or skin.get_bind_name(i)==rig.get_bone_name(bone):return i
	return -1

static func plate_bind_name(slot:String,g:String)->String:
	match slot:
		"Peitoral":return "Chest"
		"Cinto":return "Hips"
		"Botas":return side_for(g)+"LowerLeg"
	return g

static func fit(rig:Skeleton3D,actor:MeshInstance3D,holder:Node3D,data:Array,slot:String,item:Dictionary,style:String,race:String,bit:int,detail:String="") -> MeshInstance3D:
	var key:=source_key(slot,item,race,style)
	var exotic:=(race in EXOTIC and not (slot=="Capacete" and race=="kitsune")) or detail=="greave_only"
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
			if (int(d.masks[i]) & bit)==0 and slot!="Capacete" and not (slot=="Botas" and d.names[i].ends_with("LowerLeg")) and not (detail in ["glove_cuff","bracer_upper"] and d.names[i].ends_with("LowerArm")):continue
			if race=="elfa_noturna" and slot=="Botas":
				var side:="Left" if d.names[i].begins_with("Left") else "Right"
				var foot:Vector3=points.get(side+"Foot",Vector3.ZERO)
				var knee:Vector3=points.get(side+"LowerLeg",foot+Vector3.UP*height*0.25)
				if (to_rig*d.vertices[i]).y>lerpf(foot.y,knee.y,0.88):continue
			var g:=target_group(slot,d.names[i],exotic)
			if g.is_empty():continue
			if detail in ["glove_cuff","bracer_upper"]:
				var side:=side_for(g)
				var elbow:Vector3=points.get(side+"LowerArm",Vector3.ZERO)
				var wrist:Vector3=points.get(side+"Hand",elbow+Vector3.DOWN)
				var p:Vector3=to_rig*d.vertices[i]
				var along:float=(p-elbow).dot(wrist-elbow)/maxf((wrist-elbow).length_squared(),0.00001)
				var lo:=0.73 if detail=="glove_cuff" else 0.20
				var hi:=1.02 if detail=="glove_cuff" else 0.73
				if along<lo or along>hi:continue
			if slot=="Capacete" and race=="minotauro":
				# Open crown: use only the central skull above the eyes,
				# excluding the wide horns, muzzle and side ears.
				var p:Vector3=to_rig*d.vertices[i]
				var head:Vector3=points.get("Head",Vector3.ZERO)
				if absf(p.x-head.x)>height*0.082 or p.y<head.y+height*0.024:continue
			if slot=="Ombreiras" and race=="minotauro":
				# Shoulder skin weights extend into the neck on this rig.
				# Restrict the fit to the actual outer deltoid.
				var p:Vector3=to_rig*d.vertices[i]
				var pivot:Vector3=points.get(g,Vector3.ZERO)
				if absf(p.x)<absf(pivot.x)*0.68 or p.y<pivot.y-height*0.08:continue
			if not groups.has(g):
				groups[g]={"frame":axes(points,g,forward),"v":PackedVector3Array(),"j":[],"w":[]}
			var t:Dictionary=groups[g]
			var local:Vector3=t.frame.affine_inverse()*(to_rig*d.vertices[i])
			t.v.append(local)

	for g in groups.keys():
		var t:Dictionary=groups[g]
		if t.v.size()<3:groups.erase(g);continue
		t.bounds=bounds(t.v)
		if minf(t.bounds.size.x,minf(t.bounds.size.y,t.bounds.size.z))<height*0.005:groups.erase(g);continue
		t.envelope=envelope(t.v,t.bounds)

	# A reusable bone-based attachment layer, independent of paint masks.
	var profiled:=(slot=="Ombreiras" or (race=="elfa_noturna" and slot in ["Calças","Luvas","Munhequeiras","Peitoral","Cinto"])) and detail.is_empty()
	if profiled and slot in ["Ombreiras","Calças","Luvas","Munhequeiras"]:
		var anchors:=Anchors.limbs(rig,slot,forward,height,key,data)
		if not anchors.is_empty():groups=anchors
		else:profiled=false
	elif profiled:
		# Body contour remains the reference for the torso; do not include
		# shoulders, hair, arms or hips in the chest shell.
		var xf:=axes(points,"Torso",forward)
		var samples:=PackedVector3Array()
		var hip:Vector3=points.get("Hips",Vector3.ZERO)
		var neck:Vector3=points.get("Neck",hip+Vector3.UP*height*0.28)
		for d in data:
			for i in d.vertices.size():
				if d.names[i] not in ["Hips","Spine","Chest","UpperChest"] or d.hair[i]:continue
				var p:Vector3=d.to_rig*d.vertices[i]
				var lo:=hip.y+height*(0.075 if slot=="Peitoral" else 0.053)
				var hi:=neck.y-height*0.025 if slot=="Peitoral" else hip.y+height*0.092
				if p.y<lo or p.y>hi or absf(p.x-hip.x)>height*0.108:continue
				samples.append(xf.affine_inverse()*p)
		if samples.size()>3:
			var b:=bounds(samples)
			groups={"Torso":{"frame":xf,"bounds":b.grow(height*0.008),"binding":"UpperChest" if slot=="Peitoral" else "Hips"}}
		else:profiled=false
	if profiled and slot!="Ombreiras" and not data[0].vertices.is_empty():plate_clearance(groups,data,slot,height)
	# Compute ONE source bounding box per region across every material.
	# Fitting each material surface to its own box stretches small ornaments
	# into giant plates and makes the model appear folded or exploded.
	var common_bounds:Dictionary={}
	var common_points:Dictionary={}
	if profiled or slot=="Ombreiras":
		for surface in src.surfaces:
			var vv:PackedVector3Array=surface.v
			var ii:PackedInt32Array=surface.indices
			for i in range(0,ii.size()-2,3):
				var a:int=ii[i];var b:int=ii[i+1];var c:int=ii[i+2]
				var center:Vector3=(vv[a]+vv[b]+vv[c])/3.0
				var g:=anatomical_source_group(slot,center,src.box,key,exotic) if profiled else source_group(slot,center,src.box,key,exotic)
				if not groups.has(g):continue
				var sf:=Transform3D.IDENTITY if profiled and slot=="Luvas" else source_frame(g)
				for j in [a,b,c]:
					var raw:Vector3=clamp_profile_vertex(vv[j],slot,g,src.box,key) if profiled else vv[j]
					var point:Vector3=sf.affine_inverse()*raw
					if common_bounds.has(g):common_bounds[g]=(common_bounds[g] as AABB).expand(point)
					else:common_bounds[g]=AABB(point,Vector3.ZERO)
					if profiled and groups[g].has("clearance"):
						if not common_points.has(g):common_points[g]=PackedVector3Array()
						common_points[g].append(point)
		for g in common_points:
			var t:Dictionary=groups[g]
			var b:AABB=common_bounds[g]
			if minf(b.size.x,minf(b.size.y,b.size.z))<0.0001:continue
			var target:AABB=t.bounds
			var ratio:=target.size/b.size
			var mapped:=PackedVector3Array()
			for point in common_points[g]:mapped.append(target.position+(point-b.position)*ratio)
			t.source_envelope=inner_envelope(mapped,target) if slot in ["Peitoral","Cinto"] else envelope(mapped,target)
	var out:=ArrayMesh.new()
	for surface in src.surfaces:
		var source_groups:Dictionary={}
		var v:PackedVector3Array=surface.v
		var indices:PackedInt32Array=surface.indices
		for i in range(0,indices.size()-2,3):
			var a:=indices[i];var b:=indices[i+1];var c:=indices[i+2]
			var center:Vector3=(v[a]+v[b]+v[c])/3.0
			if slot=="Botas" and race=="elfa_noturna" and minf(v[a].y,minf(v[b].y,v[c].y))>src.box.position.y+src.box.size.y*0.47:continue
			var g:=anatomical_source_group(slot,center,src.box,key,exotic) if profiled else source_group(slot,center,src.box,key,exotic)
			if detail=="glove_cuff":
				var h:float=(center.y-src.box.position.y)/maxf(src.box.size.y,0.00001)
				if h<0.34 or h>0.52:continue
			if detail=="bracer_upper":
				var h:float=(center.y-src.box.position.y)/maxf(src.box.size.y,0.00001)
				if h<0.52:continue
			if not groups.has(g):continue
			if not source_groups.has(g):
				source_groups[g]={"frame":Transform3D.IDENTITY if profiled and slot=="Luvas" else source_frame(g),"indices":PackedInt32Array(),"map":{},"picked":PackedInt32Array(),"v":PackedVector3Array()}
			var sg:Dictionary=source_groups[g]
			for index in [a,b,c]:
				if not sg.map.has(index):
					sg.map[index]=sg.picked.size()
					sg.picked.append(index)
					var source_vertex:Vector3=clamp_profile_vertex(v[index],slot,g,src.box,key) if profiled else v[index]
					if slot=="Botas" and race=="elfa_noturna":source_vertex.y=minf(source_vertex.y,src.box.position.y+src.box.size.y*0.47)
					sg.v.append(sg.frame.affine_inverse()*source_vertex)
				sg.indices.append(sg.map[index])
		for g in source_groups:
			var sg:Dictionary=source_groups[g]
			var t:Dictionary=groups[g]
			var sbox:AABB=common_bounds.get(g,bounds(sg.v))
			if minf(sbox.size.x,minf(sbox.size.y,sbox.size.z))<0.0001:continue
			var target:AABB=t.bounds
			var padding:=height*(0.018 if slot in ["Calças","Cinto"] else 0.025)
			if race=="minotauro":
				if slot=="Luvas":padding=height*0.032
				elif slot in ["Peitoral","Calças","Botas"]:padding=height*0.026
			if detail in ["glove_cuff","bracer_upper"]:padding=height*0.014
			if slot=="Capacete" and race=="minotauro":padding=height*0.009
			if slot=="Botas" and race=="elfa_noturna":padding=height*0.003
			if not profiled:target=target.grow(padding)
			if slot=="Botas" and race=="elfa_noturna":
				target.size.y=minf(target.size.y,height*0.265)
			if slot=="Capacete" and race=="elfa_noturna":
				# Fit the skull instead of ears and braided hair.
				var shell:=Vector3(0.155,0.191,0.165)*height
				target=AABB(Vector3(0,0.018,0.013)*height-shell*0.5,shell)
			if slot=="Capacete" and race=="kitsune":
				var shell:=Vector3(0.164,0.186,0.177)*height
				target=AABB(Vector3(0,0.027,-0.021)*height-shell*0.5,shell)
			if slot=="Capacete" and race=="minotauro":
				# Keep the helmet above the forehead and between the horns.
				target.size.x=minf(target.size.x,height*0.175)
				target.size.z*=0.91
				target.position.z+=height*0.006
				target.position.x=-target.size.x*0.5
			if slot=="Ombreiras" and not profiled:
				# Give ornate pauldrons volume without distorting the hero.
				target=target.grow(height*0.014)
				if race=="minotauro":
					# In the upper-arm frame x points toward the outside on
					# one side and inward on the other; use world lateral.
					var lateral:=Vector3.RIGHT if g.begins_with("Left") else Vector3.LEFT
					var shift:Vector3=t.frame.basis.inverse()*(lateral*height*0.029+Vector3.UP*height*0.022)
					target.position+=shift
			if slot=="Botas" and exotic:
				# No closed sabatons over hoof or paw geometry.
				target.position.y=maxf(target.position.y,0.06*height)
				target.size.y=maxf(target.size.y-0.06*height,0.03*height)
			if race=="minotauro":
				var side:=side_for(g)
				if slot=="Calças":
					# A fixed thigh plate must stop before the bending knee.
					var length:float=points[g].distance_to(points.get(side+"LowerLeg",points[g]+Vector3.DOWN*height*0.22))
					target.size.y=maxf(height*0.10,minf(target.end.y,length*0.86)-target.position.y)
				elif slot=="Botas":
					# Leave a controlled seam at the knee, not two bulky
					# plates fighting for the same space.
					var length:float=points[g].distance_to(points.get(side+"LowerLeg",points[g]+Vector3.UP*height*0.22))
					target.size.y=maxf(height*0.09,minf(target.end.y,length+height*0.014)-target.position.y)
				elif slot=="Cinto":
					var center_y:=target.get_center().y
					target.size.y=minf(target.size.y,height*0.085)
					target.position.y=center_y-target.size.y*0.5
			var binding:String=t.get("binding",plate_bind_name(slot,g))
			if slot=="Ombreiras":binding=Anchors.shoulder_bone(rig,side_for(g))
			if slot=="Botas" and race=="elfa_noturna":binding=side_for(g)+"LowerLeg"
			var bind:=stable_bind(rig,actor.skin,binding)
			if bind<0:continue
			var ratio:=target.size/sbox.size
			if not profiled and slot in ["Peitoral","Calças","Cinto","Botas","Luvas"]:
				var mapped:=PackedVector3Array()
				for p in sg.v:mapped.append(target.position+(p-sbox.position)*ratio)
				var expansion:=shell_scale(mapped,target,t.bounds,t.envelope,height*0.012)
				if race=="minotauro" and slot in ["Calças","Botas","Cinto"]:expansion=minf(expansion,1.12)
				if race=="elfa_noturna" and slot=="Botas":expansion=clampf(expansion,1.015,1.065)
				var center:=target.get_center()
				target.size.x*=expansion;target.size.z*=expansion
				target.position.x=center.x-target.size.x*0.5
				target.position.z=center.z-target.size.z*0.5
				ratio=target.size/sbox.size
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
				if profiled:p=clear_plate(p,target,t,height,slot)
				if slot=="Botas" and race=="elfa_noturna":
					var portion:=clampf((sg.v[i].y-sbox.position.y)/sbox.size.y,0.0,1.0)
					var mapped_y:=portion*0.68 if portion<0.34 else lerpf(0.34*0.68,1.0,(portion-0.34)/0.66)
					p.y=target.position.y+target.size.y*mapped_y
					# Flare the upper boot opening around the calf, leaving the
					# original lower foot and greave proportions intact.
					var flare:=1.0+0.16*smoothstep(0.78,1.0,portion)
					var mid:=target.get_center()
					p.x=mid.x+(p.x-mid.x)*flare
					p.z=mid.z+(p.z-mid.z)*flare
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
				# Hard metal must not stretch with neighboring joints. Four
				# weights work reliably in the Compatibility renderer.
				var joint:=bind
				if slot=="Botas" and not exotic and (p.y<t.bounds.position.y+t.bounds.size.y*0.19 or (race=="elfa_noturna" and p.y<target.position.y+target.size.y*0.30)):
					var foot_bind:=stable_bind(rig,actor.skin,g)
					if foot_bind>=0:joint=foot_bind
				if race=="elfa_noturna" and slot=="Botas":
					var local_y:float=(t.frame*p).y/height
					var calf_mix:=smoothstep(0.061,0.105,local_y)
					var foot_bind:=stable_bind(rig,actor.skin,g)
					var toe_bind:=stable_bind(rig,actor.skin,side_for(g)+"Toes")
					var toe_mix:float=(1.0-calf_mix)*smoothstep(0.035,0.078,(t.frame*p).z*forward.z/height)
					if foot_bind<0:foot_bind=bind
					if toe_bind<0:toe_bind=foot_bind
					jout.append_array(PackedInt32Array([bind,foot_bind,toe_bind,0]))
					wout.append_array(PackedFloat32Array([calf_mix,1.0-calf_mix-toe_mix,toe_mix,0.0]))
				else:
					jout.append_array(PackedInt32Array([joint,0,0,0]))
					wout.append_array(PackedFloat32Array([1,0,0,0]))
			var arrays:=[];arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX]=vout;arrays[Mesh.ARRAY_NORMAL]=nout;arrays[Mesh.ARRAY_TEX_UV]=uvout
			arrays[Mesh.ARRAY_BONES]=jout;arrays[Mesh.ARRAY_WEIGHTS]=wout;arrays[Mesh.ARRAY_INDEX]=sg.indices
			if tout.size()==vout.size()*4:arrays[Mesh.ARRAY_TANGENT]=tout
			var previous:=out.get_surface_count()
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
			if out.get_surface_count()==previous:continue
			var mat:=surface.material.duplicate() as StandardMaterial3D if surface.material is StandardMaterial3D else StandardMaterial3D.new()
			mat.cull_mode=BaseMaterial3D.CULL_DISABLED
			mat.roughness=maxf(mat.roughness,0.52)
			mat.metallic=minf(mat.metallic,0.72)
			mat.normal_scale=0.35
			# The same geometry looks clean in the isolated studio but gets
			# polygon-shaped self-shadow artifacts under the world sun.
			# Keep shadow casting, disable receiving on thin cut metal shells.
			mat.disable_receive_shadows=true
			mat.metallic=minf(mat.metallic,0.42)
			mat.roughness=maxf(mat.roughness,0.64)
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
	if profiled:
		node.set_meta("anatomical_plate",true)
		node.set_meta("armor_anchor_groups",common_bounds.keys())
	if slot=="Botas" and race=="elfa_noturna":
		node.set_meta("elf_closed_boots",true);node.set_meta("elf_replacement_boots",true)
		node.set_meta("elf_boot_cover_y",0.425);node.set_meta("elf_knee_guard_removed",true)
	if slot=="Capacete" and race in ["minotauro","kitsune","elfa_noturna"]:
		node.set_meta("horn_clearance",true)
		node.set_meta("closed_helm",race=="elfa_noturna" or (race=="kitsune" and key!="dwarven-helmet-hammered"))
	return node

## Renderable unskinned item geometry for weapon attachments and item thumbnails.
## For armor only triangles belonging to that slot are included (never a whole suit).
static func display_mesh(key:String,slot:String="")->MeshInstance3D:
	var src:=source(key)
	if src.is_empty():return null
	var mesh:=ArrayMesh.new()
	for surface in src.surfaces:
		var v:PackedVector3Array=surface.v
		var indices:PackedInt32Array=surface.indices
		if not slot.is_empty():
			var selected:=PackedInt32Array()
			for i in range(0,indices.size()-2,3):
				var a:=indices[i];var b:=indices[i+1];var c:=indices[i+2]
				if not anatomical_source_group(slot,(v[a]+v[b]+v[c])/3.0,src.box,key,false).is_empty():
					selected.append_array(PackedInt32Array([a,b,c]))
			indices=selected
		if indices.is_empty():continue
		# Compact indices so the bounding box only contains the actual slot.
		var remap:Dictionary={}
		var verts:=PackedVector3Array();var normals:=PackedVector3Array();var uvs:=PackedVector2Array();var tangents:=PackedFloat32Array()
		var out:=PackedInt32Array()
		for i in indices:
			if not remap.has(i):
				remap[i]=verts.size()
				verts.append(v[i]);normals.append(surface.n[i]);uvs.append(surface.uv[i])
				if surface.tangents.size()==v.size()*4:
					for k in 4:tangents.append(surface.tangents[i*4+k])
			out.append(remap[i])
		var arrays:=[];arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX]=verts;arrays[Mesh.ARRAY_NORMAL]=normals;arrays[Mesh.ARRAY_TEX_UV]=uvs;arrays[Mesh.ARRAY_INDEX]=out
		if tangents.size()==verts.size()*4:arrays[Mesh.ARRAY_TANGENT]=tangents
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		mesh.surface_set_material(mesh.get_surface_count()-1,surface.material)
	if mesh.get_surface_count()==0:return null
	var node:=MeshInstance3D.new()
	node.mesh=mesh
	return node

