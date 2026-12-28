extends RefCounted
## Separate skinned cloth meshes from the actual elf profile. Original
## vertex positions, normals and skin weights survive; only boundaries are cut.
const WeightTransfer=preload("res://scripts/characters/elf_garment_weights.gd")
const Fit=preload("res://scripts/characters/elf_body_fit.gd")
const Wear=preload("res://scripts/characters/skin_wear.gd")
const Catalog=preload("res://scripts/characters/item_catalog.gd")
const Stuffin=preload("res://scripts/characters/stuffin3d_armor.gd")
const Shared=preload("res://scripts/characters/shared_animations.gd")
# Weld-aware local smoothing removes the shallow underwear ridges while
# retaining the real profile (waist, hips, bust, knees and calf).
static func cloth_surface(d:Dictionary,dist:PackedFloat32Array,section:String)->Dictionary:
	var v:PackedVector3Array=d.vertices.duplicate()
	var n:PackedVector3Array=d.normals.duplicate()
	var grid:Dictionary={}
	var unique:Dictionary={}
	var size:float=d.height*0.023
	for i in v.size():
		if dist[i]< -size:continue
		var k:=Vector3i((v[i]/(size*0.09)).round())
		if unique.has(k):continue
		unique[k]=i
		var cell:=Vector3i((v[i]/size).floor())
		if not grid.has(cell):grid[cell]=[]
		grid[cell].append(i)
	var cache:Dictionary={}
	for i in v.size():
		if dist[i]< -0.006:continue
		var p:Vector3=d.vertices[i];var key:=Vector3i((p*20000.0).round())
		if cache.has(key):
			v[i]=cache[key][0];n[i]=cache[key][1];continue
		var cell:=Vector3i((p/size).floor())
		var sum:=Vector3.ZERO;var normal:=Vector3.ZERO;var total:=0.0
		var q:Vector3=d.to_rig*p
		# Only broad torso/hips need more smoothing than limbs.
		var broad:bool=(section=="torso" and absf(q.x)<d.height*0.092) or (section=="pants" and q.y>d.height*0.47)
		var rad:=size*1.45 if broad else size*0.75
		for x in range(-1,2):
			for y in range(-1,2):
				for z in range(-1,2):
					for j in grid.get(cell+Vector3i(x,y,z),[]):
						if section=="pants" and q.y/d.height<0.56 and signf(q.x)!=signf((d.to_rig*d.vertices[j]).x):continue
						var delta:Vector3=d.vertices[j]-p
						var ds:=delta.length_squared()
						if ds>rad*rad:continue
						var align:float=d.normals[i].dot(d.normals[j])
						if align<(-0.25 if broad else 0.22):continue
						var w:=pow(1.0-ds/(rad*rad),2.0)*(0.8+0.2*maxf(align,0.0) if broad else 0.25+0.75*maxf(align,0.0))
						sum+=d.vertices[j]*w;normal+=d.normals[j]*w;total+=w
		if total>0:
			var edge:=smoothstep(0.0,size*0.35,dist[i])
			var factor:float=(0.96 if broad else 0.72)*edge
			v[i]=p.lerp(sum/total,factor)
			n[i]=d.normals[i].lerp(normal.normalized(),factor).normalized()
		cache[key]=[v[i],n[i]]
	return {"v":v,"n":n}
static func emit(st:SurfaceTool,d:Dictionary,smoothed:Dictionary,a:int,b:int,t:float,section:String,item:Dictionary,style:String,edge:float)->void:
	var scale:float=d.height/1.716336
	var p:Vector3=smoothed.v[a].lerp(smoothed.v[b],t)
	var n:Vector3=smoothed.n[a].lerp(smoothed.n[b],t).normalized()
	var q:Vector3=d.to_rig*p/scale
	var nr:Vector3=(d.to_rig.basis.inverse().transposed()*n).normalized()
	var navy:=Color("263444");var panel:=Color("405268")
	var trim:=Color("bca079") if int(item.get("rarity",1))>=2 else Color("83929c")
	if style in ["Tecido","Couro"]:navy=Color("433436");panel=Color("69534f");trim=Color("a98c6b")
	var relief:=0.0085*scale if section=="pants" else 0.010*scale
	var col:=navy
	if section=="pants":
		var outer:=smoothstep(0.085,0.18,absf(q.x))
		var leg_panel:=smoothstep(0.45,0.63,q.y)*(1.0-smoothstep(0.86,0.92,q.y))*maxf(nr.z,0.0)
		var stripe:=1.0-smoothstep(0.005,0.014,absf(absf(q.x)-0.169))
		stripe*=smoothstep(0.57,0.66,q.y)*(1.0-smoothstep(0.86,0.92,q.y))*smoothstep(0.035,0.07,q.z)
		col=navy.lerp(panel,leg_panel*0.48+outer*0.09).lerp(trim,stripe*0.6)
		var band:=1.0-smoothstep(0.013,0.04,1.119-q.y)
		col=col.lerp(navy.darkened(0.10),band)
	else:
		var front:=maxf(0.0,nr.z)
		var x:=absf(q.x)
		var torso:=1.0-smoothstep(0.11,0.19,x)
		var mid:=smoothstep(1.11,1.17,q.y)*(1.0-smoothstep(1.39,1.45,q.y))
		var design:=front*torso*mid
		col=navy.lerp(panel,design*0.75)
		# Subtle vertical tailored seams; avoid outlining the bust with a
		# bright line that reads as the original bra.
		var seam:=(1.0-smoothstep(0.003,0.009,absf(x-0.105)))*smoothstep(0.035,0.07,q.z)*mid*(1.0-smoothstep(1.23,1.27,q.y))
		col=col.lerp(panel.lightened(0.12),seam*0.65);relief+=0.0015*scale*seam
		var emblem:=(1.0-smoothstep(0.002,0.005,absf(x+absf(q.y-1.372)*0.75-0.023)))*smoothstep(0.04,0.08,q.z)*torso
		col=col.lerp(trim,emblem*0.85)
	var piping:=1.0-smoothstep(0.0015,0.008,edge)
	col=col.lerp(navy.darkened(0.18),piping*0.55)
	if section=="torso" and q.y>1.445:col=col.lerp(trim,piping*0.74)
	relief+=piping*0.0016*scale
	var totals:Dictionary={}
	for pair in [[a,1.0-t],[b,t]]:
		for k in d.stride:
			var ix:int=pair[0]*d.stride+k
			var joint:int=d.joints[ix]
			totals[joint]=float(totals.get(joint,0.0))+float(pair[1])*d.weights[ix]
	var keys:=totals.keys();keys.sort_custom(func(x,y):return totals[x]>totals[y])
	var bones:=PackedInt32Array([0,0,0,0]);var ws:=PackedFloat32Array([0,0,0,0])
	var sum:=0.0
	for i in mini(keys.size(),4):
		bones[i]=keys[i];ws[i]=totals[keys[i]];sum+=ws[i]
	if sum>0:
		for i in 4:ws[i]/=sum
	else:ws[0]=1.0
	st.set_bones(bones);st.set_weights(ws);st.set_normal(n);st.set_color(col)
	st.set_uv(Vector2(q.x,q.y))
	st.add_vertex(p+n*relief)
# A continuous collar and waistband have their own clean topology and
# inherit the body deformation. Sample the body's cross section instead of
# drawing gold highlights on irregular triangles.
static func tailored_band(mesh:ArrayMesh,rig:Skeleton3D,actor:MeshInstance3D,data:Array,style:String,section:String,item:Dictionary)->void:
	var h:float=data[0].height
	var scale:=h/1.716336
	var inv:Transform3D=data[0].to_rig.affine_inverse()
	var neck:Vector3=rig.get_bone_global_rest(Shared.target_bone(rig,"Neck")).origin
	var hips:Vector3=rig.get_bone_global_rest(Shared.target_bone(rig,"Hips")).origin
	var is_collar:=section=="torso"
	var is_core:=section=="torso_shell"
	var center:=neck if is_collar else hips
	var low:=1.448 if is_collar else (1.19 if is_core else 1.078)
	var high:=1.495 if is_collar else (1.445 if is_core else 1.120)
	var samples:Array[Vector3]=[]
	for d in data:
		for i in d.vertices.size():
			var p:Vector3=d.to_rig*d.vertices[i]
			if p.y/scale<low-0.028 or p.y/scale>high+0.028 or d.hair[i]:continue
			if d.names[i].trim_prefix("Left").trim_prefix("Right") in ["Hand","UpperArm","LowerArm","Shoulder"]:continue
			if is_collar and absf(p.x-center.x)>0.13*scale:continue
			if not is_collar and absf(p.x-center.x)>(0.182 if is_core else 0.22)*scale:continue
			samples.append(p)
	const C:=72
	var R:=24 if is_core else 8
	var weights:=WeightTransfer.new(data,"torso" if is_core else section)
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var dark:=Color("263444") if style in ["Placas","Malha"] else Color("433436")
	var line:=Color("a58b62") if int(item.get("rarity",1))>=2 else Color("71828f")
	for row in R:
		var t:=float(row)/(R-1)
		var y:=lerpf(low,high,t)*scale
		var rad:=PackedFloat32Array();rad.resize(C)
		for j in C:
			var angle:=TAU*float(j)/C
			var dir:=Vector3(cos(angle),0,sin(angle))
			var radius:=0.047*scale if is_collar else 0.09*scale
			for sample in samples:
				if absf(sample.y-y)>(0.013 if is_core else 0.016)*scale:continue
				var delta:=sample-Vector3(center.x,y,center.z)
				var flat:=Vector3(delta.x,0,delta.z)
				if flat.normalized().dot(dir)>0.985:radius=maxf(radius,flat.length())
			rad[j]=minf(radius,0.116*scale if is_collar else (0.185 if is_core else 0.20)*scale)
		for j in C+1:
			var angle:=TAU*float(j)/C
			var dir:=Vector3(cos(angle),0,sin(angle))
			var offset:=lerpf(0.003,0.009,t) if is_collar else 0.012
			if is_core:offset=lerpf(-0.008,0.022,pow(maxf(0.0,sin(PI*t)),0.50)*smoothstep(0.10,0.60,dir.z))
			var radius:float=(rad[(j+C-1)%C]+rad[j%C]*2.0+rad[(j+1)%C])*0.25+scale*offset
			var p:=Vector3(center.x,y,center.z)+dir*radius
			weights.apply(st,p)
			if is_core:
				var front:=maxf(0.0,dir.z)
				var pigment:=dark.lerp(Color("405268") if style in ["Placas","Malha"] else Color("69534f"),front*0.42)
				var seam:float=(1.0-smoothstep(0.004,0.010,absf(absf(p.x)-0.106*scale)))*front*(1.0-smoothstep(1.22,1.28,y/scale))
				st.set_color(pigment.lerp(dark.lightened(0.17),seam))
			else:st.set_color(line if row==R-2 else (dark.lightened(0.09) if row in [0,R-1] else dark))
			st.set_uv(Vector2(float(j)/C,t));st.add_vertex(inv*p)
	for row in R-1:
		for j in C:
			if is_core and sin(TAU*(float(j)+0.5)/C)<0.12:continue
			var a:=row*(C+1)+j;var b:=a+1;var c:=a+C+1
			for i in [a,b,c,b,c+1,c]:st.add_index(i)
	st.generate_normals()
	var mat:=Wear.material("Camisa",item,style,h);mat.roughness=0.90;mat.metallic=0.0;mat.normal_enabled=false;mat.transparency=BaseMaterial3D.TRANSPARENCY_DISABLED
	st.set_material(mat);st.commit(mesh)

static func make(rig:Skeleton3D,actor:MeshInstance3D,holder:Node3D,data:Array,item:Dictionary,slot:String,style:String,section:String,boots:bool=false)->MeshInstance3D:
	if data.is_empty():return null
	var long_sleeve:=Catalog.sleeve_mode(item)=="long"
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cursor:=0;var face_count:=0
	for d in data:
		var distances:=Fit.distances(d,section,long_sleeve,boots)
		var smoothed:=cloth_surface(d,distances,section)
		var map:Dictionary={}
		var edge_map:Dictionary={}
		for k in range(0,d.indices.size()-2,3):
			var a:int=d.indices[k];var b:int=d.indices[k+1];var c:int=d.indices[k+2]
			if maxf(distances[a],maxf(distances[b],distances[c]))<0:continue
			var poly:Array[int]=[]
			var tri:=[a,b,c]
			for j in 3:
				var v:int=tri[j];var previous:int=tri[(j+2)%3]
				var inside:=distances[v]>=0.0;var was_inside:=distances[previous]>=0.0
				if inside!=was_inside:
					var key:=Vector2i(mini(v,previous),maxi(v,previous))
					if not edge_map.has(key):
						var t:=clampf(distances[previous]/(distances[previous]-distances[v]),0.0,1.0)
						emit(st,d,smoothed,previous,v,t,section,item,style,0.0);edge_map[key]=cursor;cursor+=1
					poly.append(edge_map[key])
				if inside:
					if not map.has(v):
						emit(st,d,smoothed,v,v,0.0,section,item,style,distances[v]);map[v]=cursor;cursor+=1
					poly.append(map[v])
			for j in range(1,poly.size()-1):
				for index in [poly[0],poly[j],poly[j+1]]:st.add_index(index)
				face_count+=1
	if face_count==0:return null
	var mat:=Wear.material(slot,item,style,data[0].height)
	mat.transparency=BaseMaterial3D.TRANSPARENCY_DISABLED;mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.roughness=0.81 if section=="torso" else 0.89;mat.metallic=0.10 if style=="Placas" and section=="torso" else 0.015
	mat.normal_enabled=false
	st.set_material(mat)
	var node:=MeshInstance3D.new();node.name="Elf_FittedTunic" if section=="torso" else "Elf_FittedTrousers"
	node.mesh=st.commit();node.skin=actor.skin;holder.add_child(node);node.skeleton=node.get_path_to(rig);node.custom_aabb=actor.custom_aabb
	node.set_meta("elf_weight_transfer",true);node.set_meta("elf_body_topology",true)
	if section=="torso":
		node.set_meta("opaque_tunic",true)
		tailored_band(node.mesh,rig,actor,data,style,"torso_shell",item)
		tailored_band(node.mesh,rig,actor,data,style,section,item);node.set_meta("continuous_collar",true)
	else:
		node.set_meta("elf_replacement_pants",true)
		tailored_band(node.mesh,rig,actor,data,style,section,item);node.set_meta("continuous_waist",true)
		node.set_meta("waist_y",1.119*data[0].height/1.716336)
		node.set_meta("bottom_y",(0.28 if boots else 0.105)*data[0].height/1.716336)
	return node
