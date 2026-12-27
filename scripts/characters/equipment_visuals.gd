extends RefCounted
## Equipment is a separate, skinned layer. No changes to the imported body or
## animation library. Items without a wearable asset use fitted original meshes.
const Shared = preload("res://scripts/characters/shared_animations.gd")
const Materials = preload("res://scripts/characters/armor_materials.gd")
const Forge = preload("res://scripts/characters/forged_weapons.gd")
const Catalog = preload("res://scripts/characters/item_catalog.gd")
const Occlusion = preload("res://scripts/characters/armor_occlusion.gd")
const CapeMotion = preload("res://scripts/characters/cape_motion.gd")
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
		keys[slot]=JSON.stringify(["stuffin3d_v5",armor_type,race,item])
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
			if data.is_empty():data=geometry(rig,actor)
			piece=weapon(rig,attachments,slot,item,data,race)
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
			if race=="minotauro" and piece.has_meta("stuffin3d_asset") and slot in ["Peitoral","Calças"]:
				# A continuous fitted leather liner closes plate seams at the
				# neck, waist and knees. It bends with the original body rig.
				var liner:=fitted(rig,actor,piece,data,slot,item,"Couro",race,false,true)
				if liner:
					liner.name="FlexibleLining"
					liner.set_meta("equipment_lining",true)
	# Shirt/tabard shells hug the same body as the plate; do not draw them
	# through the breastplate. They remain equipped and visible in the UI.
	var chest_plate:=false
	for part in holder.get_children():
		if part.get_meta("slot","")=="Peitoral" and part.has_meta("stuffin3d_asset"):chest_plate=true
	for part in holder.get_children():
		if part.get_meta("slot","") in ["Camisa","Tabardo"]:part.visible=not chest_plate
	# Occlusion is initially validated only against the real minotaur rig.
	# The unmodified, original body is recovered when plates are removed.
	if race=="minotauro":
		if data.is_empty():data=geometry(rig,actor)
		Occlusion.apply(actor,holder,data,true)
	for part in holder.get_children():
		if part.get_meta("dynamic_cape",false):
			if data.is_empty():data=geometry(rig,actor)
			part.set_obstacles(actor,holder,data)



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
	var body:=Occlusion.original(actor)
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
	for i in body.get_surface_count():
		var a:=body.surface_get_arrays(i)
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
		if body is ArrayMesh and body.get_blend_shape_count()>0:
			var shapes: Array=body.surface_get_blend_shape_arrays(i)
			for shape in mini(shapes.size(),body.get_blend_shape_count()):
				var weight:=actor.get_blend_shape_value(shape)
				if absf(weight)<0.00001: continue
				var shape_verts:PackedVector3Array=shapes[shape][Mesh.ARRAY_VERTEX]
				if shape_verts.size()!=verts.size(): continue
				var original:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
				for v in verts.size():
					verts[v]+=(shape_verts[v]-original[v] if body.blend_shape_mode==Mesh.BLEND_SHAPE_MODE_NORMALIZED else shape_verts[v])*weight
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

static func fitted(rig: Skeleton3D,actor: MeshInstance3D,holder: Node3D,data: Array,slot: String,item: Dictionary,style: String,race: String="",panel: bool=false,lining: bool=false) -> MeshInstance3D:
	if slot=="Capacete" and race in ["minotauro","corvo","dragonide","kitsune","lupareo","felino"]:return null
	var bit:=mask(slot)
	var mesh:=ArrayMesh.new()
	var rarity:=clampi(int(item.get("rarity",1)),0,PALETTES.size()-1)
	var color:=PALETTES[rarity] as Color if panel else garment_color(slot,style,rarity)
	var thickness:float={"Camisa":0.006,"Calças":0.010,"Peitoral":0.018,"Ombreiras":0.023,"Munhequeiras":0.014,"Luvas":0.009,"Botas":0.012,"Cinto":0.018,"Tabardo":0.022,"Capacete":0.012}.get(slot,0.015)
	if style=="Tecido": thickness*=0.65
	if panel:thickness=0.021
	if lining:thickness=0.005
	for d in data:
		var indices:PackedInt32Array=d.indices
		var masks:PackedInt32Array=d.masks.duplicate()
		if lining and slot=="Peitoral":
			# Continue through the collar, abdomen and shoulder roots, without
			# covering the exposed upper arms or the face.
			for i in masks.size():
				var name:String=d.names[i]
				var anatomy:=name.trim_prefix("Left").trim_prefix("Right")
				var p:Vector3=d.to_rig*d.vertices[i]
				var axis:=at(rig,"Neck",Vector3.UP)
				if anatomy=="Shoulder" and absf(p.x-axis.x)<d.height*0.15:masks[i]|=bit
				if anatomy=="Neck" and p.y<axis.y+d.height*0.012:masks[i]|=bit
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
			var tint:=Color("686b6c") if lining and slot=="Peitoral" else (Color("393536") if lining else color)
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
		var finish:=material("Peitoral" if panel else slot,item,style,d.height)
		if lining:
			# Mail is visible between rigid chest pieces. Legs use dark
			# leather so the bending knee looks like an articulated seam.
			finish=Materials.finish("mail" if slot=="Peitoral" else "leather",Color.WHITE,22.0 if slot=="Peitoral" else 8.0,true)
			finish.cull_mode=BaseMaterial3D.CULL_BACK
		mesh.surface_set_material(mesh.get_surface_count()-1,finish)
	if mesh.get_surface_count()==0:return null
	var part:=MeshInstance3D.new()
	part.name="Armor_"+str(SLOTS.find(slot))
	part.mesh=mesh
	part.skin=actor.skin
	holder.add_child(part)
	part.skeleton=part.get_path_to(rig)
	part.custom_aabb=actor.custom_aabb
	return part

static func cape(rig:Skeleton3D,actor:MeshInstance3D,holder:Node3D,item:Dictionary,style:String)->MeshInstance3D:
	var chest:=bone(rig,"UpperChest")
	if chest<0:chest=bone(rig,"Chest")
	var hips:=bone(rig,"Hips")
	if chest<0 or hips<0:return null
	var start:=rig.get_bone_global_rest(chest).origin
	var height:=maxf(0.1,at(rig,"Head",Vector3.UP*1.5).y-at(rig,"LeftFoot",Vector3.ZERO).y)*1.16
	var back:=Vector3.FORWARD if at(rig,"LeftToes",Vector3.BACK).z>=at(rig,"LeftFoot",Vector3.ZERO).z else Vector3.BACK
	var width:=absf(at(rig,"LeftUpperArm",start+Vector3.LEFT*height).x-at(rig,"RightUpperArm",start+Vector3.RIGHT*height).x)*0.46
	var n:=CapeMotion.new()
	n.name="Cape"
	holder.add_child(n)
	var mat:=material("Capa",item,style)
	mat.disable_receive_shadows=true
	mat.roughness=0.93
	n.setup(rig,chest,hips,bone(rig,"LeftLowerLeg"),bone(rig,"RightLowerLeg"),height,width,back,mat,garment_color("Capa",style,clampi(int(item.get("rarity",1)),0,PALETTES.size()-1)))
	n.custom_aabb=actor.custom_aabb
	n.set_meta("dynamic_cape",true)
	return n

# Find the handle's local centre in two narrow cross-sections. Generated
# meshes are often tilted and their overall bounding boxes are not grip pivots.
static func handle_section(mesh:Mesh,b:AABB,fraction:float)->Vector3:
	var sample:=PackedVector3Array()
	var y:=b.position.y+b.size.y*fraction
	for i in mesh.get_surface_count():
		var vertices:PackedVector3Array=mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
		for v in vertices:
			if absf(v.y-y)<b.size.y*0.045:sample.append(v)
	if sample.is_empty():return Vector3(b.get_center().x,y,b.get_center().z)
	var box:=AABB(sample[0],Vector3.ZERO)
	for v in sample:box=box.expand(v)
	return Vector3(box.get_center().x,y,box.get_center().z)

static func weapon_model(key:String,rarity:int)->Node3D:
	var asset:String=Catalog.WEAPON_ASSETS.get(key,"")
	var mesh:=Stuffin.display_mesh(asset)
	if mesh:
		var root:=Node3D.new()
		root.add_child(mesh)
		var b:=mesh.mesh.get_aabb()
		var amount:=1.0/maxf(b.size.y,maxf(b.size.x,b.size.z))
		var grip:=b.get_center()
		var rotation:=Basis.IDENTITY
		if key.begins_with("shield"):
			# The rear strap sits above the centre of the shield.
			grip.y=b.position.y+b.size.y*0.57
			grip.z=b.position.z+b.size.z*0.32
		else:
			var f:=0.20 if key.begins_with("hammer") else 0.12
			grip=handle_section(mesh.mesh,b,f)
			var upper:=handle_section(mesh.mesh,b,0.37 if key.begins_with("hammer") else 0.21)
			var axis:=(upper-grip).normalized()
			if axis.length_squared()>0.01:rotation=Basis(Quaternion(axis,Vector3.UP))
		mesh.transform=Transform3D(rotation.scaled(Vector3.ONE*amount),-(rotation*grip)*amount)
		root.set_meta("grip_source",grip)
		return root
	return Forge.create(key,rarity)

static func grip_center(rig:Skeleton3D,side:String,data:Array,height:float)->Vector3:
	var wrist:=at(rig,side+"Hand",Vector3.ZERO)
	var elbow:=at(rig,side+"LowerArm",wrist+Vector3.UP)
	var direction:=(wrist-elbow).normalized()
	var sum:=Vector3.ZERO
	var count:=0
	for d in data:
		for i in d.vertices.size():
			if d.names[i]!=side+"Hand":continue
			var p:Vector3=d.to_rig*d.vertices[i]
			var along:float=(p-wrist).dot(direction)
			if along>0 and along<height*0.12:
				sum+=p;count+=1
	var center:=sum/float(count) if count>0 else wrist+direction*height*0.045
	# Keep the grasp close to the base of the fingers rather than the tips.
	return wrist.lerp(center,1.0)

static func weapon(rig:Skeleton3D,group:Node3D,slot:String,item:Dictionary,data:Array=[],race:String="")->Node3D:
	var key:=Catalog.weapon_key(item)
	var side:="Left" if slot!="Arma principal" else "Right"
	var is_shield:=key.begins_with("shield")
	var hand:=bone(rig,side+"Hand")
	var forearm:=bone(rig,side+"LowerArm")
	if hand<0:return null
	var anchor:=forearm if is_shield and forearm>=0 else hand
	var attachment:=BoneAttachment3D.new()
	attachment.name="Weapon_"+str(WEAPONS.find(slot))
	attachment.use_external_skeleton=true
	group.add_child(attachment)
	attachment.external_skeleton=attachment.get_path_to(rig)
	attachment.bone_name=rig.get_bone_name(anchor)
	var scene:=weapon_model(key,int(item.get("rarity",1)))
	attachment.add_child(scene)
	var height:=maxf(0.1,at(rig,"Head",Vector3.UP*1.5).y-at(rig,"LeftFoot",Vector3.ZERO).y)*1.16
	var rest:=rig.get_bone_global_rest(anchor)
	var center:=grip_center(rig,side,data,height)
	var forward:=Vector3.BACK if at(rig,"LeftToes",Vector3.BACK).z>=at(rig,"LeftFoot",Vector3.ZERO).z else Vector3.FORWARD
	var shaft:=(Vector3.UP*0.65+forward*0.76).normalized()
	if race=="minotauro" and key.begins_with("hammer"):
		# The closed hand has no individual finger bones. Place the grip at
		# the front of the palm crease, not in the hand's volume centroid.
		var wrist:=at(rig,side+"Hand",rest.origin)
		var elbow:=at(rig,side+"LowerArm",wrist+Vector3.UP)
		center=wrist+(wrist-elbow).normalized()*height*0.053+forward*height*0.047
		shaft=(Vector3.UP*0.30+forward*0.95).normalized()
	# A heavy hammer sits upright/forward; its head no longer points across
	# the character's body. The calibrated local origin is the actual grip.
	var x:=shaft.cross(forward).normalized()
	if x.length_squared()<0.01:x=Vector3.RIGHT
	var orientation:=Basis(x,shaft,x.cross(shaft).normalized())
	var amount:=height*0.48
	if key.begins_with("staff"):amount=height*0.69
	elif key.begins_with("bow"):
		orientation=Basis.IDENTITY;amount=height*0.47
	elif is_shield:
		var elbow:=at(rig,side+"LowerArm",rest.origin)
		var wrist:=at(rig,side+"Hand",elbow+Vector3.DOWN)
		var up:=(elbow-wrist).normalized()
		var outward:=Vector3.RIGHT if side=="Left" else Vector3.LEFT
		var normal:=(outward-up*up.dot(outward)).normalized()
		if normal.length_squared()<0.01:normal=forward
		orientation=Basis(up.cross(normal).normalized(),up,normal)
		# Attach the rear strap flush to the outside of the arm, not to
		# the fist. Measure the forearm radius along the shield normal.
		center=elbow.lerp(wrist,0.54)
		var radius:=height*0.027
		for d in data:
			for i in d.vertices.size():
				if d.names[i]!=side+"LowerArm":continue
				var p:Vector3=d.to_rig*d.vertices[i]
				var delta:Vector3=p-center
				if absf(delta.dot(up))<(elbow-wrist).length()*0.28:
					radius=maxf(radius,delta.dot(normal))
		# For the bulky Tauren, nest the straps into the vambrace so
		# the shield's back rests against metal instead of hanging in air.
		center+=normal*(minf(radius,height*0.085)+(height*-0.016 if race=="minotauro" else height*0.004))
		amount=height*0.34
	elif key.begins_with("dagger"):amount=height*0.30
	elif key.begins_with("wand"):amount=height*0.30
	scene.transform=Transform3D(rest.basis.inverse()*orientation.scaled(Vector3.ONE*amount),rest.basis.inverse()*(center-rest.origin))
	attachment.set_meta("weapon_key",key)
	attachment.set_meta("anchor_bone",rig.get_bone_name(anchor))
	return attachment
