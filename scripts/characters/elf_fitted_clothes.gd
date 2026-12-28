extends RefCounted
## Separate skinned cloth meshes from the actual elf profile. Original
## vertex positions, normals and skin weights survive; only boundaries are cut.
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
		var rad:=size*1.24 if broad else size*0.62
		for x in range(-1,2):
			for y in range(-1,2):
				for z in range(-1,2):
					for j in grid.get(cell+Vector3i(x,y,z),[]):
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
	var relief:=0.0055*scale
	var col:=navy
	if section=="pants":
		var outer:=smoothstep(0.085,0.18,absf(q.x))
		var leg_panel:=smoothstep(0.45,0.63,q.y)*(1.0-smoothstep(0.86,0.92,q.y))*maxf(nr.z,0.0)
		var stripe:=1.0-smoothstep(0.005,0.014,absf(absf(q.x)-0.169))
		stripe*=smoothstep(0.57,0.66,q.y)*(1.0-smoothstep(0.86,0.92,q.y))*smoothstep(0.035,0.07,q.z)
		col=navy.lerp(panel,leg_panel*0.48+outer*0.09).lerp(trim,stripe*0.6)
		var band:=1.0-smoothstep(0.007,0.022,1.107-q.y)
		col=col.lerp(navy.lightened(0.11),band)
		var piping:=1.0-smoothstep(0.0017,0.0048,absf(1.107-q.y-0.009))
		col=col.lerp(trim,piping*0.8);relief+=0.0018*scale*piping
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
static func collar(mesh:ArrayMesh,rig:Skeleton3D,actor:MeshInstance3D,data:Array,style:String)->void:
	var neck:=Shared.target_bone(rig,"Neck");var neck_bind:=Stuffin.stable_bind(rig,actor.skin,"Neck");var chest_bind:=Stuffin.stable_bind(rig,actor.skin,"UpperChest")
	if mini(neck,mini(neck_bind,chest_bind))<0:return
	var h:float=data[0].height
	var scale:=h/1.716336
	var center:=rig.get_bone_global_rest(neck).origin
	var inv:Transform3D=data[0].to_rig.affine_inverse()
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var dark:=Color("263444") if style in ["Placas","Malha"] else Color("433436")
	var seam:=dark.lightened(0.22)
	for row in 4:
		var t:=float(row)/3.0
		var y:float=center.y+lerpf(0.011,0.039,t)*scale
		var rad:=lerpf(0.068,0.058,t)*scale
		for j in 48:
			var a:=TAU*float(j)/48.0
			var p:=Vector3(center.x+cos(a)*rad,y,center.z+sin(a)*rad*0.77)
			st.set_bones(PackedInt32Array([chest_bind,neck_bind,0,0]));st.set_weights(PackedFloat32Array([1.0-t*0.8,t*0.8,0,0]))
			st.set_color(seam if row==3 else dark);st.set_uv(Vector2(float(j)/48.0,t));st.add_vertex(inv*p)
	for row in 3:
		for j in 48:
			var a:=row*48+j;var b:=row*48+(j+1)%48
			for i in [a,b,a+48,b,b+48,a+48]:st.add_index(i)
	st.generate_normals()
	var mat:=Wear.material("Camisa",{},style,h);mat.roughness=0.84;mat.metallic=0.02;mat.normal_enabled=false;mat.transparency=BaseMaterial3D.TRANSPARENCY_DISABLED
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
	if section=="torso":node.set_meta("opaque_tunic",true);collar(node.mesh,rig,actor,data,style)
	else:
		node.set_meta("elf_replacement_pants",true)
		node.set_meta("waist_y",1.107*data[0].height/1.716336)
		node.set_meta("bottom_y",(0.28 if boots else 0.105)*data[0].height/1.716336)
	return node
