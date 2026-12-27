extends RefCounted
## Equipment is a separate, skinned layer. No changes to the imported body or
## animation library. Items without a wearable asset use fitted original meshes.
const Shared = preload("res://scripts/characters/shared_animations.gd")
const Materials = preload("res://scripts/characters/armor_materials.gd")
const Forge = preload("res://scripts/characters/forged_weapons.gd")
const Stuffin = preload("res://scripts/characters/stuffin3d_armor.gd")
const SLOTS := ["Capacete","Ombreiras","Peitoral","Camisa","Munhequeiras","Tabardo","Luvas","Cinto","Calças","Botas","Colar","Amuleto 1","Amuleto 2","Anel 1","Anel 2"]
const WEAPONS := ["Arma principal","Arma secundária","Arma à distância"]
const PALETTES := [Color("343b3d"),Color("545b5c"),Color("68706a"),Color("596b79"),Color("6b626f"),Color("9a8461")]

static func bone(rig: Skeleton3D, name: String) -> int:
	return Shared.target_bone(rig,name)

static func at(rig: Skeleton3D, name: String, fallback: Vector3) -> Vector3:
	var b:=bone(rig,name)
	return rig.get_bone_global_rest(b).origin if b>=0 else fallback

static func apply(model: Node3D, items: Dictionary, armor_type: String, race: String = "") -> void:
	if not is_instance_valid(model): return
	var rig: Skeleton3D=model.skeleton
	var actor: MeshInstance3D=model.model_mesh
	if not is_instance_valid(rig) or not is_instance_valid(actor) or not actor.mesh or not actor.skin: return
	# Prototype's full suit was only used as character-creation preview.
	for name in ["Regalia","Cota"]:
		var preview:=rig.get_node_or_null(name) as Node3D
		if preview: preview.hide()
	var holder:=actor.get_node_or_null("EquippedArmor") as Node3D
	if not holder:
		holder=Node3D.new()
		holder.name="EquippedArmor"
		actor.add_child(holder)
	var attachments:=rig.get_node_or_null("EquippedAttachments") as Node3D
	if not attachments:
		attachments=Node3D.new()
		attachments.name="EquippedAttachments"
		rig.add_child(attachments)
	var keys: Dictionary={}
	for slot in items:
		if slot not in SLOTS and slot not in WEAPONS and slot!="Capa": continue
		var item=items[slot]
		if not item is Dictionary: continue
		keys[slot]=JSON.stringify(["stuffin3d_v1",armor_type,race,item])
	for group in [holder,attachments]:
		for child in group.get_children():
			var slot: String=child.get_meta("slot","")
			if not keys.has(slot) or child.get_meta("signature","")!=keys[slot]:
				group.remove_child(child)
				child.queue_free()
	var data: Array=[]
	for slot in keys:
		var group: Node3D=attachments if slot in WEAPONS else holder
		var unchanged:=false
		for child in group.get_children():
			if child.get_meta("slot","")==slot: unchanged=true; break
		if unchanged: continue
		var item: Dictionary=items[slot]
		var piece: Node3D
		if slot in WEAPONS:
			piece=weapon(rig,attachments,slot,item)
		else:
			if data.is_empty(): data=geometry(rig,actor)
			# Prefer the textured CC0 armor for plate items; unsupported styles or
			# missing files retain the original fitted fallback.
			if slot!="Capa":
				piece=Stuffin.fit(rig,actor,holder,data,slot,item,armor_type,race,mask(slot))
			if not piece:
				piece=cape(rig,actor,holder,item,armor_type) if slot=="Capa" else fitted(rig,actor,holder,data,slot,item,armor_type,race)
			if piece and not piece.has_meta("stuffin3d_asset") and slot=="Calças" and armor_type in ["Placas","Malha"]:
				var guards:=fitted(rig,actor,piece,data,slot,item,armor_type,race,true)
				if guards:guards.name="ForgedLegGuards"
		if piece:
			piece.set_meta("slot",slot)
			piece.set_meta("signature",keys[slot])

static func mask(slot: String) -> int:
	return 1 << SLOTS.find(slot)

static func anatomy(rig: Skeleton3D, b: int) -> String:
	while b>=0:
		var name:=Shared.source_bone(rig.get_bone_name(b),rig)
		var part:=name.trim_prefix("Left").trim_prefix("Right")
		if part in ["Hips","Spine","Chest","UpperChest","Neck","Head","Shoulder","UpperArm","LowerArm","Hand","UpperLeg","LowerLeg","Foot","Toes"]: return name
		b=rig.get_bone_parent(b)
	return ""

static func vertex_mask(name: String,p: Vector3,rig: Skeleton3D,hips: Vector3,height: float,limits: Dictionary) -> int:
	var part:=name.trim_prefix("Left").trim_prefix("Right")
	var side: String="Left" if name.begins_with("Left") else "Right"
	var y: float=(p.y-hips.y)/height
	var result:=0
	if part in ["Hips","Spine","Chest","UpperChest"]:
		if y>=-0.035:
			result|=mask("Camisa")|mask("Peitoral")
			if absf(p.x-hips.x)<height*0.12: result|=mask("Tabardo")
		if y>=-0.045 and y<=0.045: result|=mask("Cinto")
		if y<0.035: result|=mask("Calças")
	elif part in ["UpperLeg","LowerLeg"]:
		result|=mask("Calças")
		if part=="LowerLeg":
			var knee:Vector3=limits[side+"LowerLeg"]
			var foot:Vector3=limits[side+"Foot"]
			if p.y<lerpf(knee.y,foot.y,0.46): result|=mask("Botas")
	elif part in ["Foot","Toes"]:
		result|=mask("Botas")
	elif part in ["Shoulder","UpperArm"]:
		result|=mask("Camisa")
		var shoulder:Vector3=limits[side+"UpperArm"]
		var elbow:Vector3=limits[side+"LowerArm"]
		if part=="Shoulder" or p.distance_to(shoulder)<shoulder.distance_to(elbow)*0.57: result|=mask("Ombreiras")
	elif part=="LowerArm":
		result|=mask("Camisa")
		var wrist:Vector3=limits[side+"Hand"]
		var elbow:Vector3=limits[side+"LowerArm"]
		if p.distance_to(wrist)<wrist.distance_to(elbow)*0.64: result|=mask("Munhequeiras")
	elif part=="Hand":
		result|=mask("Luvas")
		if p.distance_to(limits[side+"Hand"])<height*0.042:
			result|=mask("Anel 1" if side=="Left" else "Anel 2")
	elif part in ["Neck","Head"]:
		var head:Vector3=limits["Head"]
		if part=="Head" and p.y>head.y+height*0.035 and absf(p.x-head.x)<height*0.125 and p.y<head.y+height*0.19:
			result|=mask("Capacete")
		if part=="Neck":
			result|=mask("Colar")|mask("Amuleto 1")|mask("Amuleto 2")
	return result

static func geometry(rig: Skeleton3D,actor: MeshInstance3D) -> Array:
	var result: Array=[]
	var bind_names: Array[String]=[]
	var to_rig:=Transform3D.IDENTITY
	var found:=false
	for i in actor.skin.get_bind_count():
		var b:=actor.skin.get_bind_bone(i)
		if b<0: b=rig.find_bone(actor.skin.get_bind_name(i))
		bind_names.append(anatomy(rig,b) if b>=0 else "")
		if b>=0 and not found:
			to_rig=rig.get_bone_global_rest(b)*actor.skin.get_bind_pose(i)
			found=true
	var hips:=at(rig,"Hips",Vector3.UP)
	var height:=maxf(0.1,at(rig,"Head",hips+Vector3.UP*0.6).y-at(rig,"LeftFoot",Vector3.ZERO).y)*1.16
	var limits:Dictionary={"Head":at(rig,"Head",hips+Vector3.UP*height*0.4)}
	for side in ["Left","Right"]:
		for part in ["UpperArm","LowerArm","Hand","LowerLeg","Foot"]:
			limits[side+part]=at(rig,side+part,hips)
	for i in actor.mesh.get_surface_count():
		var a:=actor.mesh.surface_get_arrays(i)
		if a[Mesh.ARRAY_VERTEX]==null or a[Mesh.ARRAY_NORMAL]==null or a[Mesh.ARRAY_BONES]==null or a[Mesh.ARRAY_WEIGHTS]==null: continue
		var verts:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
		var normals:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
		var joints:PackedInt32Array=a[Mesh.ARRAY_BONES]
		var weights:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS]
		if verts.is_empty() or normals.size()!=verts.size(): continue
		var stride:=int(joints.size()/verts.size())
		if stride not in [4,8] or weights.size()!=joints.size(): continue
		var indices:PackedInt32Array=a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX]!=null else PackedInt32Array()
		if indices.is_empty():
			indices.resize(verts.size())
			for v in verts.size(): indices[v]=v
		# Capture the already-selected body shape without changing its source mesh.
		if actor.mesh is ArrayMesh and actor.mesh.get_blend_shape_count()>0:
			var shapes: Array=actor.mesh.surface_get_blend_shape_arrays(i)
			for shape in mini(shapes.size(),actor.mesh.get_blend_shape_count()):
				var weight:=actor.get_blend_shape_value(shape)
				if absf(weight)<0.00001: continue
				var shape_verts:PackedVector3Array=shapes[shape][Mesh.ARRAY_VERTEX]
				if shape_verts.size()!=verts.size(): continue
				var original:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
				for v in verts.size():
					verts[v]+=(shape_verts[v]-original[v] if actor.mesh.blend_shape_mode==Mesh.BLEND_SHAPE_MODE_NORMALIZED else shape_verts[v])*weight
		var names:=PackedStringArray()
		var masks:=PackedInt32Array()
		masks.resize(verts.size())
		for v in verts.size():
			var principal:=-1
			var best:=0.0
			for k in stride:
				var index:=v*stride+k
				if weights[index]>best and joints[index]>=0 and joints[index]<bind_names.size():
					best=weights[index]
					principal=joints[index]
			names.append(bind_names[principal] if principal>=0 else "")
			if principal>=0: masks[v]=vertex_mask(bind_names[principal],to_rig*verts[v],rig,hips,height,limits)
		result.append({"vertices":verts,"normals":normals,"joints":joints,"weights":weights,"stride":stride,"indices":indices,"masks":masks,"height":height,"names":names,"to_rig":to_rig})
	return result

static func material(slot: String,item: Dictionary,style: String,height: float=1.8) -> StandardMaterial3D:
	var kind:="steel" if style=="Placas" else ("mail" if style=="Malha" else ("leather" if style=="Couro" else "cloth"))
	if slot in ["Cinto","Luvas"]:kind="leather"
	if slot in ["Camisa","Tabardo","Capa"]:kind="cloth"
	if slot=="Calças":kind="leather" if style!="Tecido" else "cloth"
	var mat:=Materials.finish(kind,Color.WHITE,7.5/maxf(height,0.1),true)
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	return mat

static func garment_color(slot:String,style:String,rarity:int) -> Color:
	var c:Color=PALETTES[rarity]
	if style=="Couro":c=Color("4b3025").lerp(c,0.18)
	elif style=="Tecido":c=Color("343d45").lerp(c,0.35)
	if slot in ["Calças","Cinto","Luvas"]:c=Color("302923").lerp(c,0.18)
	if slot in ["Camisa","Tabardo","Capa"]:c=Color("383343").lerp(c,0.30)
	return c

static func fitted(rig: Skeleton3D,actor: MeshInstance3D,holder: Node3D,data: Array,slot: String,item: Dictionary,style: String,race: String="",panel: bool=false) -> MeshInstance3D:
	if slot=="Capacete" and race in ["minotauro","corvo","dragonide","kitsune","lupareo","felino"]:return null
	var bit:=mask(slot)
	var mesh:=ArrayMesh.new()
	var rarity:=clampi(int(item.get("rarity",1)),0,PALETTES.size()-1)
	var color:=PALETTES[rarity] as Color if panel else garment_color(slot,style,rarity)
	var thickness:float={"Camisa":0.006,"Calças":0.010,"Peitoral":0.018,"Ombreiras":0.023,"Munhequeiras":0.014,"Luvas":0.009,"Botas":0.012,"Cinto":0.018,"Tabardo":0.022,"Capacete":0.012}.get(slot,0.015)
	if style=="Tecido": thickness*=0.65
	if panel:thickness=0.021
	for d in data:
		var indices:PackedInt32Array=d.indices
		var masks:PackedInt32Array=d.masks.duplicate()
		if slot=="Botas" and race in ["minotauro","corvo","dragonide","kitsune","lupareo","felino"]:
			for v in masks.size():
				if d.names[v].ends_with("Foot") or d.names[v].ends_with("Toes"):masks[v]&=~bit
		var verts:PackedVector3Array=d.vertices
		var normals:PackedVector3Array=d.normals
		if panel:
			var to_rig:Transform3D=d.to_rig
			var front_sign:=1.0 if at(rig,"LeftToes",Vector3.BACK).z>=at(rig,"LeftFoot",Vector3.ZERO).z else -1.0
			for v in masks.size():
				var name:String=d.names[v]
				var side:="Left" if name.begins_with("Left") else "Right"
				var upper:=name.ends_with("UpperLeg")
				var lower:=name.ends_with("LowerLeg")
				if not upper and not lower:masks[v]&=~bit;continue
				var p:Vector3=to_rig*verts[v]
				var a:=at(rig,side+("UpperLeg" if upper else "LowerLeg"),p)
				var b:=at(rig,side+("LowerLeg" if upper else "Foot"),p)
				var axis:=b-a
				var t:float=(p-a).dot(axis)/maxf(axis.length_squared(),0.000001)
				var n:Vector3=(to_rig.basis.inverse().transposed()*normals[v]).normalized()
				# Curved thigh and shin armor separate at the knee. Keep
				# leather at the groin and around articulating joints.
				if t<0.08 or t>0.89 or n.z*front_sign<0.15:masks[v]&=~bit
		var joints:PackedInt32Array=d.joints
		var weights:PackedFloat32Array=d.weights
		var stride:int=d.stride
		var new_indices:=PackedInt32Array()
		var picked:=PackedInt32Array()
		var remap:Dictionary={}
		var edge:Dictionary={}
		for i in range(0,indices.size()-2,3):
			var a:=indices[i];var b:=indices[i+1];var c:=indices[i+2]
			var count:=int((masks[a]&bit)!=0)+int((masks[b]&bit)!=0)+int((masks[c]&bit)!=0)
			if count<2:continue
			for v in [a,b,c]:
				if not remap.has(v):
					remap[v]=picked.size()
					picked.append(v)
				new_indices.append(remap[v])
				if count<3:edge[v]=true
		if new_indices.is_empty():continue
		var out_v:=PackedVector3Array();var out_n:=PackedVector3Array();var out_b:=PackedInt32Array();var out_w:=PackedFloat32Array();var out_c:=PackedColorArray()
		var amount:float=thickness*d.height
		var hips:=at(rig,"Hips",Vector3.ZERO)
		var height:float=d.height
		var to_rig:Transform3D=d.to_rig
		var from_rig:=to_rig.affine_inverse()
		var forward:=1.0
		if at(rig,"LeftToes",Vector3.BACK).z<at(rig,"LeftFoot",Vector3.ZERO).z:forward=-1.0
		for v in picked:
			var n:=normals[v].normalized()
			var p:Vector3=to_rig*verts[v]
			var y:float=(p.y-hips.y)/height
			var x:float=absf(p.x-hips.x)/height
			var normal_rig:Vector3=(to_rig.basis.inverse().transposed()*n).normalized()
			var front:float=normal_rig.z*forward
			var relief:=0.0
			var seam:=0.0
			var tint:=color
			# Shaped overlapping bands, muted iron and aged brass; no flat
			# saturated rarity paint or bulky blocks.
			if (style in ["Placas","Malha"] and slot in ["Peitoral","Ombreiras","Munhequeiras","Botas"]) or panel:
				if slot=="Peitoral":
					var line:=absf(sin((y+0.065*cos(x*13.0))*PI*15.0))
					if y<0.20:
						relief=0.0035*line
						seam=1.0-smoothstep(0.05,0.20,line)
					else:
						relief=0.006*maxf(0.0,front)*(1.0-smoothstep(0.0,0.23,x))
						seam=1.0-smoothstep(0.002,0.010,x)
				elif slot=="Ombreiras":
					var line:=absf(sin((y+x*0.4)*PI*19.0))
					relief=0.004*line
					seam=1.0-smoothstep(0.05,0.25,line)
				else:
					var line:=absf(sin(y*PI*22.0))
					relief=0.002*line
					seam=1.0-smoothstep(0.07,0.23,line)
				tint=tint.darkened(seam*0.32)
			if edge.has(v):
				tint=Color("8b7957").lerp(color,0.45) if style in ["Placas","Malha"] and rarity>=2 and slot not in ["Calças","Luvas"] else color.darkened(0.25)
			# Compute offset in rig-space so unusually scaled imports keep
			# the real shell distance rather than a huge local-space offset.
			out_v.append(from_rig*(p+normal_rig*(amount+height*relief)))
			out_n.append(n)
			out_c.append(tint)
			for k in stride:
				out_b.append(joints[v*stride+k])
				out_w.append(weights[v*stride+k])
		var arrays:=[];arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX]=out_v;arrays[Mesh.ARRAY_NORMAL]=out_n;arrays[Mesh.ARRAY_COLOR]=out_c;arrays[Mesh.ARRAY_BONES]=out_b;arrays[Mesh.ARRAY_WEIGHTS]=out_w;arrays[Mesh.ARRAY_INDEX]=new_indices
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if stride==8 else 0)
		mesh.surface_set_material(mesh.get_surface_count()-1,material("Peitoral" if panel else slot,item,style,d.height))
	if mesh.get_surface_count()==0:return null
	var part:=MeshInstance3D.new()
	part.name="Armor_"+str(SLOTS.find(slot))
	part.mesh=mesh
	part.skin=actor.skin
	holder.add_child(part)
	part.skeleton=part.get_path_to(rig)
	part.custom_aabb=actor.custom_aabb
	return part

static func cape(rig: Skeleton3D,actor: MeshInstance3D,holder: Node3D,item: Dictionary,style: String) -> MeshInstance3D:
	var chest:=bone(rig,"Chest")
	var hips:=bone(rig,"Hips")
	if chest<0 or hips<0:return null
	var start:=rig.get_bone_global_rest(chest).origin
	var end:=rig.get_bone_global_rest(hips).origin
	var height:=maxf(0.1,start.y-end.y)
	var width:=absf(at(rig,"LeftUpperArm",start+Vector3.LEFT*height).x-at(rig,"RightUpperArm",start+Vector3.RIGHT*height).x)*0.42
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var col:=garment_color("Capa",style,clampi(int(item.get("rarity",1)),0,PALETTES.size()-1))
	for row in range(9):
		var t:=float(row)/8.0
		for column in range(9):
			var u:float=float(column)/4.0-1.0
			var p:=Vector3(start.x+u*width*(0.9+t*0.4),start.y-height*2.2*t,start.z-height*(0.45+t*0.35)+cos(u*PI*3.0)*height*0.035)
			st.set_color(col.darkened(0.17) if column in [0,8] or row==8 else col)
			st.set_bones(PackedInt32Array([chest,hips,0,0]))
			st.set_weights(PackedFloat32Array([1.0-minf(t*1.6,1.0),minf(t*1.6,1.0),0,0]))
			st.add_vertex(p)
	for row in range(8):
		for column in range(8):
			var i:=row*9+column
			for index in [i,i+9,i+1,i+1,i+9,i+10]:st.add_index(index)
	st.generate_normals()
	st.set_material(material("Capa",item,style))
	var n:=MeshInstance3D.new()
	n.name="Cape"
	n.mesh=st.commit()
	n.skin=rig.create_skin_from_rest_transforms()
	rig.add_child(n)
	# Keep geometry in rig coordinates, even when the source mesh has a transform.
	n.reparent(holder,true)
	n.skeleton=n.get_path_to(rig)
	n.custom_aabb=actor.custom_aabb
	return n

static func weapon(rig: Skeleton3D,group: Node3D,slot: String,item: Dictionary) -> Node3D:
	var cls:=clampi(int(item.get("class",0)),0,7)
	var name:=str(item.get("name","")).to_lower()
	var key:String=["sword_A","hammer_A","staff_A","bow_A_withString","dagger_A","staff_B","wand_A","staff_A"][cls]
	if slot=="Arma secundária":key="shield_A" if cls in [0,1] else "dagger_A"
	elif slot=="Arma à distância":key="bow_A_withString"
	elif "espada" in name:key="sword_C" if int(item.get("rarity",1))>=3 else "sword_A"
	elif "machado" in name:key="axe_A"
	elif "adaga" in name:key="dagger_A"
	elif "cajado" in name:key="staff_B" if cls==5 else "staff_A"
	elif "escudo" in name:key="shield_A"
	var side:="Left" if slot!="Arma principal" else "Right"
	var hand:=bone(rig,side+"Hand")
	if hand<0:return null
	var attachment:=BoneAttachment3D.new()
	attachment.name="Weapon_"+str(WEAPONS.find(slot))
	# BoneAttachment must be a direct child of the rig or explicitly use it.
	attachment.use_external_skeleton=true
	group.add_child(attachment)
	attachment.external_skeleton=attachment.get_path_to(rig)
	attachment.bone_name=rig.get_bone_name(hand)
	var scene:=Forge.create(key,int(item.get("rarity",1)))
	attachment.add_child(scene)
	var head:=at(rig,"Head",Vector3.UP*1.5)
	var foot:=at(rig,"LeftFoot",Vector3.ZERO)
	var height:=maxf(0.1,head.y-foot.y)*1.16
	var rest:=rig.get_bone_global_rest(hand)
	var elbow:=at(rig,side+"LowerArm",rest.origin+Vector3.UP)
	var direction:=(rest.origin-elbow).normalized()
	var orientation:=Basis(Vector3.RIGHT,PI*0.5)
	var amount:=height*0.44
	if key.begins_with("staff"):orientation=Basis.IDENTITY;amount=height*0.64
	elif key.begins_with("bow"):orientation=Basis(Vector3.BACK,PI*0.5);amount=height*0.47
	elif key.begins_with("shield"):orientation=Basis.IDENTITY;amount=height*0.36
	elif key.begins_with("dagger"):amount=height*0.30
	elif key.begins_with("wand"):amount=height*0.30
	scene.transform=Transform3D(rest.basis.inverse()*orientation.scaled(Vector3.ONE*amount),rest.basis.inverse()*(direction*height*0.035))
	return attachment
