extends RefCounted
## Equipment is a separate, skinned layer. No changes to the imported body or
## animation library. Items without a wearable asset use fitted original meshes.
const Volume=preload("res://scripts/characters/armor_volume.gd")
const Shared = preload("res://scripts/characters/shared_animations.gd")
const Materials = preload("res://scripts/characters/armor_materials.gd")
const Forge = preload("res://scripts/characters/forged_weapons.gd")
const Catalog = preload("res://scripts/characters/item_catalog.gd")
const Occlusion = preload("res://scripts/characters/armor_occlusion.gd")
const CapeMotion = preload("res://scripts/characters/cape_motion.gd")
const Fist = preload("res://scripts/characters/fist.gd")
const Grip = preload("res://scripts/characters/hand_grip.gd")
const Shapes = preload("res://scripts/characters/armor_shapes.gd")
const SkinWear = preload("res://scripts/characters/skin_wear.gd")
const Stuffin = preload("res://scripts/characters/stuffin3d_armor.gd")
const Sea=preload("res://scripts/characters/seahill_armor.gd")
const Magic=preload("res://scripts/effects/magic_fx.gd")
const CombatFX=preload("res://scripts/effects/combat_fx.gd")
const Gear=preload("res://scripts/characters/gear_art.gd")
const SLOTS := ["Capacete","Ombreiras","Peitoral","Camisa","Munhequeiras","Tabardo","Luvas","Cinto","Calças","Botas","Colar","Amuleto 1","Amuleto 2","Anel 1","Anel 2"]
const WEAPONS := ["Arma principal","Arma secundária","Arma à distância"]
const PALETTES := [Color("343b3d"),Color("545b5c"),Color("68706a"),Color("596b79"),Color("6b626f"),Color("9a8461")]

static func bone(rig: Skeleton3D, name: String) -> int:
	return Shared.target_bone(rig,name)

static func at(rig: Skeleton3D, name: String, fallback: Vector3) -> Vector3:
	var b:=bone(rig,name)
	return rig.get_bone_global_rest(b).origin if b>=0 else fallback

static func apply(model: Node3D, items: Dictionary, armor_type: String, race: String = "", sheathed: bool = false) -> void:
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
		keys[slot]=JSON.stringify(["tailored_v28",armor_type,race,item,items.get("Luvas",{}) if slot=="Munhequeiras" else ([items.get("Cinto",{}),items.get("Peitoral",{}),items.get("Botas",{})] if slot=="Calças" else (items.get("Peitoral",{}) if slot=="Camisa" else {}))])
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
			if data.is_empty():data=geometry(rig,actor,race)
			piece=weapon(rig,attachments,slot,item,data,race)
		else:
			if data.is_empty(): data=geometry(rig,actor,race)
			# Smooth articulated body garments replace the covered skin below.
			# Rigid accessories are fitted independently.
			match slot:
				"Peitoral":
					if race=="elfa_noturna":
						piece=preload("res://scripts/characters/elf_tunic.gd").make(rig,actor,holder,data,item,slot,armor_type)
					elif armor_type=="Tecido" and bool(item.get("robe",int(item.get("class",2)) in [2,5,6])):
						piece=robe(rig,actor,holder,data,item)
				"Camisa":
					if race=="elfa_noturna" and not items.has("Peitoral"):
						piece=preload("res://scripts/characters/elf_tunic.gd").make(rig,actor,holder,data,item,slot,armor_type)
				"Calças":
					if race=="elfa_noturna":piece=preload("res://scripts/characters/elf_pants.gd").make(rig,actor,holder,data,item,armor_type,items.has("Botas"))
				"Tabardo":
					pass
				"Colar","Amuleto 1","Amuleto 2","Anel 1","Anel 2":
					# Accessories retain their stats and icon. Never wrap a
					# copy of the neck/fingers as a jewelry model.
					pass
				"Luvas","Munhequeiras":
					piece=Shapes.make(rig,actor,holder,data,slot,items.get("Luvas",item) if slot=="Munhequeiras" else item,armor_type,race)
				"Botas":
					if race=="elfa_noturna":
						piece=Stuffin.fit(rig,actor,holder,data,slot,item,armor_type,race,mask(slot))
						if not piece:piece=preload("res://scripts/characters/elf_boots.gd").make(rig,actor,holder,data,item,armor_type)
						if not piece:piece=fitted(rig,actor,holder,data,slot,item,armor_type,race)
					if not piece:piece=Shapes.make(rig,actor,holder,data,slot,item,armor_type,race)
					if not piece:piece=fitted(rig,actor,holder,data,slot,item,armor_type,race,false,false,"greave_only")
				"Ombreiras","Cinto":
					piece=Shapes.make(rig,actor,holder,data,slot,item,armor_type,race)
				"Capacete":
					piece=Shapes.make(rig,actor,holder,data,slot,item,armor_type,race) if item.get("helmet_mode","")=="open" or (race not in ["kitsune","elfa_noturna"] and item.has("helmet_mode")) else Stuffin.fit(rig,actor,holder,data,slot,item,armor_type,race,mask(slot))
					if not piece:piece=Shapes.make(rig,actor,holder,data,slot,item,armor_type,race)
					
				"Capa":
					piece=cape(rig,actor,holder,item,armor_type,race)
				_:
					piece=Stuffin.fit(rig,actor,holder,data,slot,item,armor_type,race,mask(slot))
					if not piece:piece=fitted(rig,actor,holder,data,slot,item,armor_type,race)
		if slot not in WEAPONS and not Volume.set_of(item,armor_type).is_empty():
			var robed:=armor_type=="Tecido" and items.has("Peitoral") and bool(items.Peitoral.get("robe",int(items.Peitoral.get("class",2)) in [2,5,6])) and race!="elfa_noturna"
			var covered:bool=slot=="Munhequeiras" and not Volume.set_of(items.get("Luvas",{}),armor_type).is_empty()
			var shell:MeshInstance3D=null if covered else Volume.make(rig,actor,holder,data,slot,item,armor_type,race,robed)
			if shell or covered:
				if piece and (slot in ["Peitoral","Calças"] or piece.get_meta("elf_replacement_boots",false)):
					# A roupa por baixo fica; a chapa e a camada de fora.
					if shell:shell.reparent(piece);shell.skeleton=shell.get_path_to(rig)
				else:
					if piece:holder.remove_child(piece);piece.queue_free()
					piece=shell
		if slot not in WEAPONS and item.has("model_source"):
			var explicit:MeshInstance3D
			if item.model_source=="Stuffin3D" and slot in Catalog.STUFFIN_ARMOR.get(item.get("model_asset",""),[]):
				if not (piece and piece.get_meta("stuffin3d_asset","")==item.model_asset):
					explicit=Stuffin.fit(rig,actor,holder,data,slot,item,armor_type,race,mask(slot))
			elif item.model_source==Gear.SOURCE and slot=="Ombreiras":
				explicit=Gear.shoulders(rig,actor,holder,data,str(item.get("model_asset","")))
				if explicit and item.has("legendary"):_presence(rig,explicit,data,str(item.model_asset))
			elif item.model_source=="Seahill":
				explicit=Sea.fit(rig,actor,holder,data,slot,item,armor_type,race,mask(slot))
			if explicit:
				if piece and race=="elfa_noturna" and slot in ["Peitoral","Calças"]:
					# Keep the opaque, flexible undergarment; imported armor is the outer shell.
					explicit.reparent(piece)
					explicit.skeleton=explicit.get_path_to(rig)
					piece.set_meta("library_model",item.model_asset)
				else:
					if piece:holder.remove_child(piece);piece.queue_free()
					piece=explicit
			elif piece and (piece.get_meta("stuffin3d_asset","")==item.get("model_asset","")):
				piece.set_meta("library_model",item.model_asset)
		if piece and slot=="Capacete" and piece.get_meta("closed_helm",false):
			if race=="elfa_noturna":helmet_eyes(piece,rig,data)
			helmet_guard(piece,rig,actor,data,item,armor_type)
		if piece:
			if slot=="Luvas":piece.name="Stuffin3D_GloveCuff" if piece.has_meta("stuffin3d_asset") else "GloveCuff"
			piece.set_meta("slot",slot)
			piece.set_meta("signature",keys[slot])
	var grip:=rig.get_node_or_null("EquipmentGrip")
	if not grip:
		grip=Grip.new();grip.name="EquipmentGrip";rig.add_child(grip)
	set_weapons_sheathed(model,sheathed)
	# Replace covered regions with smoothed and relieved garment surfaces.
	# The underlying original is retained for unequip and body customization.
	if data.is_empty():data=geometry(rig,actor,race)
	var forward:=1.0 if at(rig,"LeftToes",Vector3.BACK).z>=at(rig,"LeftFoot",Vector3.ZERO).z else -1.0
	var closed:=false
	var elf_shell:=false
	var elf_pants:=false
	var elf_boots:=false
	var elf_boot_top:=0.352
	for part in holder.get_children():
		if part.get_meta("opaque_tunic",false):elf_shell=true
		if part.get_meta("elf_replacement_pants",false):elf_pants=true
		if part.get_meta("elf_replacement_boots",false):
			elf_boots=true
			elf_boot_top=float(part.get_meta("elf_boot_cover_y",0.352))
		if part.get_meta("slot","")=="Capacete":closed=part.get_meta("closed_helm",false)
	var garment_hips:=at(rig,"Hips",Vector3.ZERO)
	if race=="elfa_noturna" and not data.is_empty():garment_hips.y+=float(data[0].height)*0.060
	SkinWear.apply(actor,Occlusion.original(actor) as ArrayMesh,data,items,armor_type,race,garment_hips,forward,SLOTS,closed,elf_shell,elf_pants,elf_boots,elf_boot_top)
	for part in holder.get_children():
		if part.get_meta("dynamic_cape",false):part.set_obstacles(actor,holder,data)



static func mask(slot: String) -> int:
	return 1 << SLOTS.find(slot)

static func anatomy(rig: Skeleton3D, b: int) -> String:
	while b>=0:
		var raw:=str(rig.get_bone_name(b)).to_lower()
		if "tail" in raw or "cauda" in raw: return "Tail"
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
		if y>=-0.008:
			result|=mask("Camisa")|mask("Peitoral")
			if absf(p.x-hips.x)<height*0.12: result|=mask("Tabardo")
		if y>=-0.007 and y<=0.031: result|=mask("Cinto")
		if y<=0.031: result|=mask("Calças")
	elif part in ["UpperLeg","LowerLeg"]:
		if y<=0.031 or part=="LowerLeg":result|=mask("Calças")
		if part=="UpperLeg":
			if y>=-0.007 and y<=0.031:result|=mask("Cinto")
			if y>=-0.008:result|=mask("Camisa")|mask("Peitoral")
		if part=="LowerLeg":
			var knee:Vector3=limits[side+"LowerLeg"]
			var foot:Vector3=limits[side+"Foot"]
			if p.y<lerpf(knee.y,foot.y,0.46): result|=mask("Botas")
	elif part in ["Foot","Toes"]:
		result|=mask("Botas")
	elif part in ["Shoulder","UpperArm"]:
		var shoulder:Vector3=limits[side+"UpperArm"]
		var elbow:Vector3=limits[side+"LowerArm"]
		var arm:=elbow-shoulder
		var along:float=(p-shoulder).dot(arm)/maxf(arm.length_squared(),0.000001)
		result|=mask("Camisa")
		if along<=0.34:
			result|=mask("Peitoral")|mask("Ombreiras")
	elif part=="LowerArm":
		result|=mask("Camisa")
		var wrist:Vector3=limits[side+"Hand"]
		var elbow:Vector3=limits[side+"LowerArm"]
		var arm:=elbow-wrist
		var along:float=(p-wrist).dot(arm)/maxf(arm.length_squared(),0.000001)
		if along<0.20:result|=mask("Luvas")
		if along<0.64:result|=mask("Munhequeiras")
	elif part=="Hand":
		result|=mask("Luvas")
		if p.distance_to(limits[side+"Hand"])<height*0.042:
			result|=mask("Anel 1" if side=="Left" else "Anel 2")
	elif part in ["Neck","Head"]:
		var head:Vector3=limits["Head"]
		if part=="Head" and p.y>head.y+height*0.035 and absf(p.x-head.x)<height*0.125 and p.y<head.y+height*0.19:
			result|=mask("Capacete")
		if part=="Neck":
			var neck:Vector3=limits["Neck"]
			if p.y<neck.y-height*0.008:result|=mask("Camisa")|mask("Peitoral")
	return result

static func geometry(rig: Skeleton3D,actor: MeshInstance3D,race:String="") -> Array:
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
	if race=="elfa_noturna":hips.y+=height*0.060
	var limits:Dictionary={"Head":at(rig,"Head",hips+Vector3.UP*height*0.4),"Neck":at(rig,"Neck",hips+Vector3.UP*height*0.30)}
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
		var hair:=PackedByteArray();hair.resize(verts.size())
		var texture:Image
		var uv:PackedVector2Array=a[Mesh.ARRAY_TEX_UV] if a[Mesh.ARRAY_TEX_UV]!=null else PackedVector2Array()
		if race=="elfa_noturna" and body.surface_get_material(i) is StandardMaterial3D:
			var m:=body.surface_get_material(i) as StandardMaterial3D
			if m.albedo_texture:
				texture=m.albedo_texture.get_image()
				if texture and texture.is_compressed():texture.decompress()
		var protected:=PackedByteArray();protected.resize(verts.size())
		var tail_regions:Dictionary=actor.get_meta("tail_region_masks",{})
		var tail_region:PackedByteArray=tail_regions.get(i,PackedByteArray())
		var forward_sign:=1.0 if at(rig,"LeftToes",Vector3.BACK).z>=at(rig,"LeftFoot",Vector3.ZERO).z else -1.0
		for v in verts.size():
			var principal:=-1
			if tail_region.size()==verts.size() and tail_region[v]:protected[v]=1
			var best:=0.0
			for k in stride:
				var index:=v*stride+k
				if joints[index]>=0 and joints[index]<bind_names.size() and bind_names[joints[index]]=="Tail" and weights[index]>0.025:protected[v]=1
				if weights[index]>best and joints[index]>=0 and joints[index]<bind_names.size():
					best=weights[index]
					principal=joints[index]
			names.append(bind_names[principal] if principal>=0 else "")
			if principal>=0:
				var p:Vector3=to_rig*verts[v]
				var name:String=bind_names[principal]
				if race=="elfa_noturna" and uv.size()==verts.size() and preload("res://scripts/characters/elf_rig.gd").is_hair(p,uv[v],texture,height*1.8/1.716336):
					hair[v]=1;protected[v]=1
				if protected[v] or name=="Tail" or (race in ["kitsune","lupareo","felino","dragonide"] and (name=="Hips" or name.ends_with("UpperLeg")) and (p.z-hips.z)*forward_sign < -height*0.135):
					protected[v]=1
				else:
					masks[v]=vertex_mask(name,p,rig,hips,height,limits)
					if race=="elfa_noturna":
						var neck:Vector3=limits.Neck
						var x:=absf(p.x-hips.x)
						if p.y>=hips.y-height*0.008 and p.y<neck.y-height*0.011 and x<height*0.105:
							masks[v]|=mask("Peitoral")|mask("Camisa")
						if p.y<height*0.173 and (name.ends_with("Foot") or name.ends_with("Toes") or name.ends_with("LowerLeg")):
							masks[v]|=mask("Botas")
		result.append({"surface":i,"vertices":verts,"normals":normals,"joints":joints,"weights":weights,"stride":stride,"indices":indices,"masks":masks,"height":height,"names":names,"protected":protected,"hair":hair,"to_rig":to_rig,"limits":limits})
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

static func fitted(rig: Skeleton3D,actor: MeshInstance3D,holder: Node3D,data: Array,slot: String,item: Dictionary,style: String,race: String="",panel: bool=false,lining: bool=false,detail:String="") -> MeshInstance3D:
	if slot=="Capacete" and race in ["velyriano","minotauro","corvo","dragonide","kitsune","lupareo","felino"]:return null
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
		if slot=="Botas" and (detail=="greave_only" or race in SkinWear.DIGITIGRADE):
			for v in masks.size():
				if d.names[v].ends_with("Foot") or d.names[v].ends_with("Toes"):masks[v]&=~bit
		var verts:PackedVector3Array=d.vertices
		var normals:PackedVector3Array=d.normals
		if detail in ["glove_cuff","bracer_upper"]:
			for v in masks.size():
				var name:String=d.names[v]
				var side:="Left" if name.begins_with("Left") else "Right"
				var wrist:=at(rig,side+"Hand",Vector3.ZERO)
				var elbow:=at(rig,side+"LowerArm",wrist+Vector3.UP)
				var along:float=((d.to_rig*verts[v])-elbow).dot(wrist-elbow)/maxf((wrist-elbow).length_squared(),0.00001)
				var lo:=0.75 if detail=="glove_cuff" else 0.20
				var hi:=1.04 if detail=="glove_cuff" else 0.73
				if name.ends_with("LowerArm") and along>=lo and along<=hi:masks[v]|=bit
				else:masks[v]&=~bit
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

# A smooth, flexible torso panel constructed with fresh topology. The
# original shoulder and sleeve mesh remains intact. This covers the fine
# fur triangles on the main breastplate without narrowing the limbs.
# A small flexible gorget closes the underside of a full helmet. It belongs
# to the helmet itself, so equipping/unequipping cannot leave a dark neck.
static func helmet_guard(piece:MeshInstance3D,rig:Skeleton3D,actor:MeshInstance3D,data:Array,item:Dictionary,style:String)->void:
	if data.is_empty():return
	var d:Dictionary=data[0]
	var h:float=d.height
	var neck:=at(rig,"Neck",Vector3.ZERO)
	var head:=at(rig,"Head",neck+Vector3.UP*h*0.08)
	var low:=neck.y-h*(0.070 if piece.get_meta("stuffin3d_asset","")=="knight-great-helm" else 0.025)
	var high:=head.y-h*0.025
	if high<=low:return
	var neck_bind:=Stuffin.stable_bind(rig,actor.skin,"Neck")
	var head_bind:=Stuffin.stable_bind(rig,actor.skin,"Head")
	if neck_bind<0 or head_bind<0:return
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var inv:Transform3D=d.to_rig.affine_inverse()
	const R:=9
	const C:=40
	var samples:Array[Vector3]=[]
	for surf in data:
		for i in surf.vertices.size():
			if surf.names[i] not in ["Neck","Head","Chest","UpperChest"]:continue
			var p:Vector3=surf.to_rig*surf.vertices[i]
			if p.y<low-h*0.02 or p.y>high+h*0.02:continue
			samples.append(p)
	if samples.size()<20:return
	for row in R:
		var t:=float(row)/(R-1)
		var y:=lerpf(low,high,t)
		var origin:=neck.lerp(head,t);origin.y=y
		for c in C+1:
			var angle:=TAU*c/C
			var dir:=Vector3(sin(angle),0,cos(angle))
			var radius:=h*0.027
			for sample in samples:
				var q:Vector3=sample-origin;q.y=0
				if absf(sample.y-y)<h*0.017 and q.normalized().dot(dir)>0.92:radius=maxf(radius,q.length()+h*0.003)
			radius=minf(radius,h*0.068)
			st.set_bones(PackedInt32Array([neck_bind,head_bind,0,0]))
			var blend:=smoothstep(0.1,1.0,t)
			st.set_weights(PackedFloat32Array([1.0-blend,blend,0,0]))
			st.set_uv(Vector2(float(c)/C,t))
			st.set_color(Color("38444f").lightened(0.10 if row in [0,R-1] else 0.0))
			st.add_vertex(inv*(origin+dir*radius))
	for row in R-1:
		for c in C:
			var i:=row*(C+1)+c
			for index in [i,i+C+1,i+1,i+1,i+C+1,i+C+2]:st.add_index(index)
	st.generate_normals();st.generate_tangents()
	var liner:=StandardMaterial3D.new();liner.albedo_color=Color("172027");liner.roughness=0.98;liner.cull_mode=BaseMaterial3D.CULL_DISABLED
	st.set_material(liner)
	st.commit(piece.mesh as ArrayMesh)
	piece.set_meta("flexible_panel",true)

static func helmet_eyes(piece:MeshInstance3D,rig:Skeleton3D,data:Array)->void:
	var h:float=data[0].height
	var head:=bone(rig,"Head")
	if head<0:return
	var rest:=rig.get_bone_global_rest(head)
	var direction:=1.0 if at(rig,"LeftToes",Vector3.BACK).z>=at(rig,"LeftFoot",Vector3.ZERO).z else -1.0
	var eyes:=Node3D.new();eyes.name="HelmetEyes"
	piece.add_child(eyes)
	# Attach to the real head joint rather than the mesh origin.
	var att:=BoneAttachment3D.new();att.name="EyeAnchor";att.use_external_skeleton=true;eyes.add_child(att);att.external_skeleton=att.get_path_to(rig);att.bone_name=rig.get_bone_name(head)
	# Use topological bounds to place the wisps behind the visor, not outside it.
	var bounds:AABB=data[0].to_rig*piece.mesh.get_aabb()
	var front:=bounds.end.z if direction>0 else bounds.position.z
	var eye_y:=bounds.position.y+bounds.size.y*0.625
	# Dark fitted interior prevents daylight showing through the bottom or visor.
	var inner:=MeshInstance3D.new();inner.name="HelmetLining"
	var core:=SphereMesh.new();core.radius=0.5;core.height=1.0;inner.mesh=core
	var lining:=StandardMaterial3D.new();lining.albedo_color=Color("111219");lining.roughness=1.0;inner.material_override=lining;inner.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	att.add_child(inner)
	var dimensions:=bounds.size*Vector3(0.72,0.70,0.66)
	inner.transform=Transform3D(rest.basis.inverse()*Basis.from_scale(dimensions),rest.affine_inverse()*Vector3(bounds.get_center().x,bounds.position.y+bounds.size.y*0.50,bounds.get_center().z-direction*h*0.015))
	for side in [-1.0,1.0]:
		var node:=Magic.flame(att,Color("a28aff"),h*0.028,false)
		node.position=rest.affine_inverse()*Vector3(bounds.get_center().x+side*h*0.029,eye_y-h*0.007,front-direction*h*0.028)
		var glow:=Magic.glow(att,Color("c9b9ff"),h*0.034)
		glow.position=rest.affine_inverse()*Vector3(bounds.get_center().x+side*h*0.029,eye_y,front-direction*h*0.028)
	piece.set_meta("helmet_eye_flames",true)

static func robe(rig:Skeleton3D,actor:MeshInstance3D,holder:Node3D,data:Array,item:Dictionary)->MeshInstance3D:
	if data.is_empty():return null
	var height:float=data[0].height
	var hip:=at(rig,"Hips",Vector3.UP)
	var waist:=Vector2(height*0.11,height*0.085)
	for d in data:
		for i in d.vertices.size():
			var p:Vector3=d.to_rig*d.vertices[i]
			if absf(p.y-hip.y)>height*0.045:continue
			if d.names[i] not in ["Hips","Spine","LeftUpperLeg","RightUpperLeg"]:continue
			waist.x=maxf(waist.x,absf(p.x-hip.x))
			waist.y=maxf(waist.y,absf(p.z-hip.z))
	waist+=Vector2.ONE*height*0.015
	var hip_bind:=Stuffin.stable_bind(rig,actor.skin,"Hips")
	var left:=Stuffin.stable_bind(rig,actor.skin,"LeftUpperLeg")
	var right:=Stuffin.stable_bind(rig,actor.skin,"RightUpperLeg")
	if hip_bind<0 or left<0 or right<0:return null
	var from_rig:Transform3D=data[0].to_rig.affine_inverse()
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var front:=1.0 if at(rig,"LeftToes",Vector3.BACK).z>=at(rig,"LeftFoot",Vector3.ZERO).z else -1.0
	var warlock:=int(item.get("class",2))==6
	var color:=Color("501632") if warlock else Color("30235c")
	var braid:=Color("ef9450") if warlock else Color("dcc287")
	var ours:=Gear.is_ours(item)
	var rich:=Gear.tier(int(item.get("rarity",1)))
	if ours:
		color=Gear.tint(item,Color("5a4a3c")).darkened(0.22);braid=Gear.trim(item)
	const ROWS:=81
	const COLS:=129
	for row in ROWS:
		var t:=float(row)/(ROWS-1)
		for column in COLS:
			# Open front hem for a natural stride. The waist is a continuous
			# ring and the outer cloth widens gradually toward the shins.
			var u:=float(column)/(COLS-1)
			var gap:=0.30*smoothstep(0.35,1.0,t)
			var angle:=gap+(TAU-2.0*gap)*u
			var fold:=1.0+0.045*sin(angle*9.0)*t
			var x:=sin(angle)*(waist.x+height*0.13*t*t)*fold
			var z:=cos(angle)*(waist.y+height*0.10*t*t)*fold*front
			var p:=hip+Vector3(x,height*(-0.007-0.448*t),z)
			var leg:=left if x>=0 else right
			# Tapered influence: hips anchor the waist; the outer hem
			# travels partly with each leg instead of staying rigid.
			var influence:=0.60*smoothstep(0.15,1.0,t)
			st.set_bones(PackedInt32Array([hip_bind,leg,0,0]))
			st.set_weights(PackedFloat32Array([1.0-influence,influence,0,0]))
			st.set_uv(Vector2(u,t))
			if ours:
				# Barras alinhadas ao tecido: simples tem so a bainha, as ricas
				# ganham galoes e um painel frontal da cor da classe.
				var cloth:=color.lerp(color.darkened(0.45),0.5+0.5*cos(angle*9.0)).lightened(0.10*(1.0-t))
				if rich>0 and (column<14 or column>COLS-15):cloth=cloth.lightened(0.16)
				if row>=ROWS-3 or (rich>0 and (row in [ROWS-9,ROWS-10] or column in [0,1,COLS-2,COLS-1])) or (rich==2 and (row in [ROWS-16,2,3] or column in [13,14,COLS-15,COLS-14])):cloth=braid if rich>0 else color.darkened(0.55)
				elif rich==2 and row>ROWS-16 and row<ROWS-10:cloth=color.darkened(0.5)
				st.set_color(cloth);st.add_vertex(from_rig*p);continue
			var chevron:=t-0.14*absf(cos(angle*2.0))
			var ink:=color.lerp(color.darkened(0.62),0.5+0.5*cos(angle*8.0))
			var filigree:=absf(sin(angle*(6.0 if warlock else 8.0)))
			var sigil:=filigree+absf(t-0.73)*6.0
			if sigil<0.85:ink=color.lightened(0.18)
			if sigil<0.37:ink=Color("ff6c29") if warlock else Color("a986f9")
			if absf(sigil-0.86)<0.09 or (t<0.54 and absf(sin(chevron*PI*6.0))<0.16):ink=braid
			if absf(t-0.92-0.027*filigree)<0.009 or row in [0,ROWS-2,ROWS-1] or column in [0,COLS-1]:ink=braid
			st.set_color(ink)
			st.add_vertex(from_rig*p)
	for row in ROWS-1:
		for column in COLS-1:
			var i:=row*COLS+column
			for index in [i,i+1,i+COLS,i+1,i+COLS+1,i+COLS]:st.add_index(index)
	st.generate_normals();st.generate_tangents()
	var finish:=Materials.finish("cloth",Color.WHITE,6.0,true)
	finish.cull_mode=BaseMaterial3D.CULL_DISABLED
	st.set_material(finish)
	var part:=MeshInstance3D.new();part.name="RobedHem";part.mesh=st.commit();part.skin=actor.skin
	holder.add_child(part);part.skeleton=part.get_path_to(rig);part.custom_aabb=actor.custom_aabb
	part.set_meta("robe_hem",true)
	return part

static func cape(rig:Skeleton3D,actor:MeshInstance3D,holder:Node3D,item:Dictionary,style:String,race:String="")->MeshInstance3D:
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
	Gear.cape_material(mat,item)
	n.setup(rig,chest,hips,bone(rig,"LeftLowerLeg"),bone(rig,"RightLowerLeg"),height,width,back,mat,(Gear.tint(item,Color("5c5348")).darkened(0.15) if Gear.is_ours(item) else garment_color("Capa",style,clampi(int(item.get("rarity",1)),0,PALETTES.size()-1))),0.32 if race=="kitsune" else 0.54,actor,race=="elfa_noturna")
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

static func weapon_model(key:String,rarity:int,item:Dictionary={})->Node3D:
	var source:String=item.get("model_source","")
	if source==Gear.SOURCE:
		var painted:=Gear.weapon(str(item.get("model_asset","")))
		return painted if painted else Forge.create(key,rarity)
	var kay:=source=="KayKit"
	if source.is_empty() and (key.begins_with("hammer") or key.begins_with("shield")):return Forge.create(key,rarity)
	var asset:String=("kaykit/"+key) if kay else Catalog.LIBRARY_ASSETS.get(key,Catalog.WEAPON_ASSETS.get(key,""))
	var mesh:=Stuffin.display_mesh(asset)
	if mesh:
		var root:=Node3D.new()
		root.add_child(mesh)
		var b:=mesh.mesh.get_aabb()
		var amount:=1.0/maxf(b.size.y,maxf(b.size.x,b.size.z))
		var grip:=b.get_center()
		var rotation:=Basis.IDENTITY
		if kay:
			if key.begins_with("bow"):
				rotation=Basis(Vector3.BACK,PI/2)
				grip=Vector3(b.get_center().x,b.get_center().y,b.position.z+b.size.z*0.13)
			elif key.begins_with("shield"):
				grip=Vector3(b.get_center().x,b.get_center().y,b.position.z+b.size.z*0.12)
			elif key.begins_with("staff"):grip=handle_section(mesh.mesh,b,0.45)
			else:grip=handle_section(mesh.mesh,b,0.16)
		elif key.begins_with("shield"):
			# The rear strap sits above the centre of the shield.
			grip.y=b.position.y+b.size.y*0.52
			grip.z=b.position.z+b.size.z*0.20
		elif key.begins_with("sword") or key=="dagger_crossguard":
			# Both imported longswords are authored tip-down: the grip
			# occupies 75–91% of their height and the crossguard is at 70%.
			# Map the actual grip to the palm and the blade toward +Y,
			# matching the forged fallback and shared hand attachment.
			grip=handle_section(mesh.mesh,b,0.14 if key=="sword_viking" else 0.83)
			var toward_blade:=handle_section(mesh.mesh,b,0.28 if key=="sword_viking" else 0.72)
			var axis:=(toward_blade-grip).normalized()
			var flip:=Basis.IDENTITY if key=="sword_viking" else Basis(Vector3.RIGHT,PI)
			rotation=Basis(Quaternion(flip*axis,Vector3.UP))*flip if axis.length_squared()>0.01 else flip
		else:
			var f:=0.20 if key.begins_with("hammer") else 0.12
			grip=handle_section(mesh.mesh,b,f)
			var upper:=handle_section(mesh.mesh,b,0.37 if key.begins_with("hammer") else 0.21)
			var axis:=(upper-grip).normalized()
			if axis.length_squared()>0.01:rotation=Basis(Quaternion(axis,Vector3.UP))
		mesh.transform=Transform3D(rotation.scaled(Vector3.ONE*amount),-(rotation*grip)*amount)
		root.set_meta("grip_source",grip)
		root.set_meta("model_asset",asset)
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
	return wrist.lerp(center,0.68)

## Efeito unico da classe, preso ao tronco; some junto com a ombreira.
static func _presence(rig:Skeleton3D,piece:MeshInstance3D,data:Array,asset:String)->void:
	var chest:=bone(rig,"UpperChest")
	if chest<0:chest=bone(rig,"Chest")
	if chest<0:return
	var hold:=BoneAttachment3D.new();hold.name="Presence";hold.use_external_skeleton=true;piece.add_child(hold)
	hold.external_skeleton=hold.get_path_to(rig);hold.bone_name=rig.get_bone_name(chest)
	var rest:=rig.get_bone_global_rest(chest);var upright:=Node3D.new();hold.add_child(upright)
	# Espaco alinhado ao mundo na pose original, centrado entre os ombros.
	var left:=at(rig,"LeftUpperArm",rest.origin);var right:=at(rig,"RightUpperArm",rest.origin);var middle:=(left+right)*0.5
	upright.transform=rest.affine_inverse()*Transform3D(Basis.IDENTITY,middle)
	var behind:=Vector3.FORWARD if at(rig,"LeftToes",Vector3.BACK).z>=at(rig,"LeftFoot",Vector3.ZERO).z else Vector3.BACK
	var fx:=preload("res://scripts/effects/legend_presence.gd").new();upright.add_child(fx)
	fx.setup(asset,float(data[0].height),behind,[left-middle,right-middle])

static func _fists(rig:Skeleton3D)->Dictionary:
	for n in rig.find_children("*","MeshInstance3D",true,false):
		if n.has_meta("fists"):return n.get_meta("fists")
	var parent:=rig.get_parent()
	if parent:
		for n in parent.find_children("*","MeshInstance3D",true,false):
			if n.has_meta("fists"):return n.get_meta("fists")
	return {}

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
	var scene:=Forge.create(key,int(item.get("rarity",1))) if race=="elfa_noturna" and key.begins_with("bow") and not item.has("model_source") else weapon_model(key,int(item.get("rarity",1)),item)
	attachment.add_child(scene)
	if Gear.is_ours(item):CombatFX.charge(scene,item)
	var height:=maxf(0.1,at(rig,"Head",Vector3.UP*1.5).y-at(rig,"LeftFoot",Vector3.ZERO).y)*1.16
	var rest:=rig.get_bone_global_rest(anchor)
	var center:=grip_center(rig,side,data,height)
	var forward:=Vector3.BACK if at(rig,"LeftToes",Vector3.BACK).z>=at(rig,"LeftFoot",Vector3.ZERO).z else Vector3.FORWARD
	var shaft:=(Vector3.UP*0.65+forward*0.76).normalized()
	var palm:=Grip.palm(rig,side)
	if not is_shield and not palm.is_empty():
		center=palm.center
		shaft=palm.across
		if shaft.dot(Vector3.UP+forward)<0:shaft=-shaft
	var fists:Dictionary=_fists(rig)
	if not is_shield and fists.has(side):
		# O cabo passa por dentro dos dedos fechados.
		center=fists[side].center;shaft=(fists[side].across+Vector3.UP*0.38).normalized()
	elif race=="minotauro" and key.begins_with("hammer"):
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
	# As armas pintadas tem o fio em X: vira o fio para a frente do golpe.
	if Gear.is_ours(item) and not is_shield:orientation=orientation*Basis(Vector3.UP,-PI*0.5)
	var amount:=height*0.40 if key.begins_with("hammer") else height*0.48
	if key.begins_with("staff"):amount=height*0.69
	elif key.begins_with("bow"):
		orientation=Basis.IDENTITY;amount=height*0.47
		if race=="elfa_noturna" and not palm.is_empty():
			var y:Vector3=palm.across
			if y.dot(Vector3.UP)<0:y=-y
			var z:Vector3=(forward-y*forward.dot(y)).normalized()
			if z.length_squared()<0.01:z=palm.normal
			orientation=Basis(y.cross(z).normalized(),y,z)
			if not item.has("model_source"):center-=orientation*Vector3(0,0,0.18)*amount
	elif is_shield:
		var elbow:=at(rig,side+"LowerArm",rest.origin)
		var wrist:=at(rig,side+"Hand",elbow+Vector3.DOWN)
		var up:=(elbow-wrist).normalized()
		var outward:=Vector3.RIGHT if side=="Left" else Vector3.LEFT
		var normal:=(outward-up*up.dot(outward)).normalized()
		if normal.length_squared()<0.01:normal=forward
		orientation=Basis(up.cross(normal).normalized(),up,normal)
		if key in ["shield_tower","shield_bastion"]:
			orientation=orientation*Basis(Vector3.RIGHT,deg_to_rad(19.0 if key=="shield_tower" else 15.0))
		# Attach the rear strap flush to the outside of the arm, not to
		# the fist. Measure the forearm radius along the shield normal.
		center=elbow.lerp(wrist,0.64 if race=="elfa_noturna" else 0.54)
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
		center+=normal*(minf(radius,height*0.085)+height*(0.009 if race=="elfa_noturna" else 0.005))
		if race=="elfa_noturna":
			var tilted_up:Vector3=(Vector3.UP+outward*0.055).normalized()
			var face:Vector3=(forward*0.54+outward*0.84).normalized()
			var tilted_normal:Vector3=(face-tilted_up*face.dot(tilted_up)).normalized()
			orientation=Basis(tilted_up.cross(tilted_normal).normalized(),tilted_up,tilted_normal)
		amount=height*(0.40 if key=="shield_tower" else (0.38 if key in ["shield_bastion","shield_kite"] else 0.34))
	elif key.begins_with("dagger"):amount=height*0.30
	elif key.begins_with("wand"):amount=height*0.30
	scene.transform=Transform3D(rest.basis.inverse()*orientation.scaled(Vector3.ONE*amount),rest.basis.inverse()*(center-rest.origin))
	attachment.set_meta("weapon_key",key)
	attachment.set_meta("elf_carry",race=="elfa_noturna")
	if is_shield and race=="elfa_noturna":
		var box:=AABB();var found:=false
		for mesh_node in scene.find_children("*","MeshInstance3D",true,false):
			var local_xf:Transform3D=scene.global_transform.affine_inverse()*mesh_node.global_transform
			var bounds:AABB=local_xf*mesh_node.get_aabb()
			box=box.merge(bounds) if found else bounds;found=true
		if found:attachment.set_meta("shield_box",box)
	attachment.set_meta("anchor_bone",rig.get_bone_name(anchor))
	attachment.set_meta("drawn_transform",scene.transform)
	return attachment

# Z changes attachment anchors without rebuilding armor or changing inventory.
static func set_weapons_sheathed(model:Node3D,sheathed:bool)->void:
	if not is_instance_valid(model) or not is_instance_valid(model.skeleton):return
	var rig:Skeleton3D=model.skeleton
	var attachments:=rig.get_node_or_null("EquippedAttachments")
	if not attachments:return
	var h:=maxf(0.1,at(rig,"Head",Vector3.UP*1.5).y-at(rig,"LeftFoot",Vector3.ZERO).y)*1.16
	var elf:bool=model.get("elf_profile")==true
	var forward:=Vector3.BACK if at(rig,"LeftToes",Vector3.BACK).z>=at(rig,"LeftFoot",Vector3.ZERO).z else Vector3.FORWARD
	var back:=-forward
	var chest:=bone(rig,"UpperChest")
	if chest<0:chest=bone(rig,"Chest")
	var hips:=bone(rig,"Hips")
	var gripping:Array[String]=[]
	for part in attachments.get_children():
		if not part is BoneAttachment3D or part.get_child_count()==0:continue
		var key:String=part.get_meta("weapon_key","")
		if key.is_empty():continue
		var scene:=part.get_child(0) as Node3D
		var drawn:Transform3D=part.get_meta("drawn_transform",scene.transform)
		var right_side:=signf(at(rig,"RightHand",Vector3.LEFT).x-at(rig,"Hips",Vector3.ZERO).x)
		if is_zero_approx(right_side):right_side=-1.0
		var main_hand:bool=part.get_meta("slot","")=="Arma principal"
		var side:=right_side if main_hand else -right_side
		var shield:=key.begins_with("shield")
		if not sheathed or chest<0 or hips<0:
			part.bone_name=part.get_meta("anchor_bone",part.bone_name)
			scene.transform=drawn
			if not shield:gripping.append("Right" if main_hand else "Left")
			part.set_meta("sheathed",false)
			continue
		var short:=key.begins_with("dagger") or key.begins_with("wand")
		var anchor:=hips if short else chest
		var rest:=rig.get_bone_global_rest(anchor)
		var amount:=drawn.basis.get_scale().y
		var pos:=rest.origin
		var y:=Vector3.DOWN
		var z:=back
		if short:
			pos+=Vector3.RIGHT*side*h*0.128+Vector3.UP*h*0.017+back*h*0.025
			y=(Vector3.DOWN+back*0.24).normalized()
			z=(back-y*back.dot(y)).normalized()
		elif shield:
			# Shield farther back than the sword, so the shield covers it.
			pos+=back*h*(0.132 if elf else 0.172)-Vector3.UP*h*0.065
			y=Vector3.UP
		else:
			pos+=Vector3.RIGHT*side*h*0.123+Vector3.UP*h*0.136+back*h*((0.075 if main_hand else 0.092) if elf else (0.105 if main_hand else 0.126))
			y=(Vector3.DOWN-Vector3.RIGHT*side*0.49).normalized()
		var orientation:=Basis(y.cross(z).normalized(),y,z)
		part.bone_name=rig.get_bone_name(anchor)
		scene.transform=Transform3D(rest.basis.inverse()*orientation.scaled(Vector3.ONE*amount),rest.affine_inverse()*pos)
		part.set_meta("sheathed",true)
	var grip:=rig.get_node_or_null("EquipmentGrip")
	if grip:grip.grip_sides=gripping
	var actor:MeshInstance3D=model.model_mesh
	if is_instance_valid(actor) and actor.has_meta("fists"):Fist.close(actor,gripping)

# Relax the carried sword to point forward/down rather than into the head.
# Always preserve the actual handle pivot; attacks keep their authored pose.
static func update_sword_carry(rig:Skeleton3D,moving:bool,dt:float)->void:
	if not is_instance_valid(rig):return
	var attachments:=rig.get_node_or_null("EquippedAttachments")
	if not attachments:return
	var forward:=Vector3.BACK if at(rig,"LeftToes",Vector3.BACK).z>=at(rig,"LeftFoot",Vector3.ZERO).z else Vector3.FORWARD
	var h:=maxf(0.1,at(rig,"Head",Vector3.UP*1.5).y-at(rig,"LeftFoot",Vector3.ZERO).y)*1.16
	for part in attachments.get_children():
		if not part is BoneAttachment3D or part.get_meta("sheathed",false) or part.get_child_count()==0:continue
		var key:String=part.get_meta("weapon_key","")
		var elf:bool=part.get_meta("elf_carry",false)
		var shield:=key.begins_with("shield")
		var melee:=key.begins_with("sword") or key.begins_with("hammer") or key.begins_with("axe") or key.begins_with("staff")
		if not key.begins_with("sword") and not (elf and (melee or shield)):continue
		var b:=rig.find_bone(part.bone_name)
		if b<0:continue
		var scene:=part.get_child(0) as Node3D
		var drawn:Transform3D=part.get_meta("drawn_transform",scene.transform)
		var wanted:=drawn
		if shield and elf:
			var pose:=rig.get_bone_global_pose(b)
			var hand:=bone(rig,"LeftHand")
			var upper:=bone(rig,"LeftUpperArm")
			var outward:=Vector3.RIGHT*signf(at(rig,"LeftUpperArm",Vector3.RIGHT).x)
			var wrist:=rig.get_bone_global_pose(hand).origin if hand>=0 else pose.origin+Vector3.DOWN*h*0.14
			var y:Vector3=(Vector3.UP+outward*0.045+forward*(0.10 if moving else 0.035)).normalized()
			var face:Vector3=(outward*0.82+forward*0.57).normalized()
			var z:Vector3=(face-y*y.dot(face)).normalized()
			var size:=drawn.basis.y.length()
			var basis:=Basis(y.cross(z).normalized(),y,z).scaled(Vector3.ONE*size)
			var center:=pose.origin.lerp(wrist,0.69)+z*h*0.039
			wanted=pose.affine_inverse()*Transform3D(basis,center)
			if upper>=0 and part.has_meta("shield_box"):
				var shoulder:=rig.get_bone_global_pose(upper).origin+outward*h*0.009
				var box:AABB=part.get_meta("shield_box")
				for i in 10:
					var world:Transform3D=pose*wanted
					var q:Vector3=world.affine_inverse()*shoulder
					var nearest:Vector3=world*q.clamp(box.position,box.end)
					var distance:=nearest.distance_to(shoulder)
					if distance>=h*0.109:break
					# Slide down the forearm before adding lateral clearance.
					wanted.origin+=pose.basis.inverse()*((Vector3.DOWN*0.75+outward*0.40+forward*0.18)*minf(h*0.022,h*0.109-distance+0.004))
		elif moving:
			var pose:=rig.get_bone_global_pose(b)
			var hand_basis:=pose.basis.orthonormalized()
			var direction:Vector3=(hand_basis*drawn.basis.y).normalized()
			var outward:=Vector3.LEFT if part.bone_name.begins_with("Right") else Vector3.RIGHT
			var aim:Vector3=(forward*0.91-Vector3.UP*0.40).normalized()
			if elf and not key.begins_with("sword"):
				aim=(forward*0.68-Vector3.UP*0.69+outward*0.24).normalized()
			var rotation:=Basis(Quaternion(direction,aim))
			wanted.basis=hand_basis.inverse()*rotation*hand_basis*drawn.basis
		scene.transform=scene.transform.interpolate_with(wanted,1.0-exp(-dt*(32.0 if moving else 19.0)))

