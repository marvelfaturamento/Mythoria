extends RefCounted
const ElfFit=preload("res://scripts/characters/elf_body_fit.gd")
## Derive a smooth fitted garment surface from the skinned body. The covered
## skin is replaced, not drawn under the clothing. Keep the existing rig.
const Catalog=preload("res://scripts/characters/item_catalog.gd")
const Materials=preload("res://scripts/characters/armor_materials.gd")
const Gear=preload("res://scripts/characters/gear_art.gd")
const PAINTED=["Botas","Luvas","Cinto","Tabardo","Peitoral","Camisa","Calças"]
const HOOFED=["velyriano","minotauro","draenei","draenei_like","draenei_feminina"]
const DIGITIGRADE=HOOFED+["dragonide","corvo","kitsune","lupareo","felino"]
const METALS=[Color("575e65"),Color("68727c"),Color("73828a"),Color("576e87"),Color("52636f"),Color("a28a59"),Color("766a90")]
const ACCENTS=[Color("82745a"),Color("a08a5c"),Color("ad995b"),Color("c2a873"),Color("c5a45e"),Color("dcc18a"),Color("b7a7d5")]

static func anatomy(name:String)->String:
	return name.trim_prefix("Left").trim_prefix("Right")

static func material(slot:String,item:Dictionary,style:String,height:float)->StandardMaterial3D:
	var kind:="steel" if style=="Placas" else ("mail" if style=="Malha" else ("leather" if style=="Couro" else "cloth"))
	if slot in ["Camisa","Tabardo"]:kind="cloth"
	if slot=="Cinto":kind="leather"
	if slot=="Calças" and style=="Placas":kind="steel"
	if slot=="Luvas" and style=="Placas":kind="steel"
	var finish:=Materials.finish(kind,Color.WHITE,9.0/maxf(height,0.1),true)
	if Gear.layered(item) and slot in ["Peitoral","Calças","Luvas","Botas"]:
		finish=Materials.finish(("mail" if slot=="Peitoral" else "leather") if style in ["Placas","Malha"] else ("leather" if slot in ["Luvas","Botas"] or style=="Couro" else "cloth"),Color.WHITE,9.0/maxf(height,0.1),true)
	# Imported fur triangles have abrupt and occasionally reversed normals.
	# Garment surfaces must be opaque and continuous on both sides.
	finish.cull_mode=BaseMaterial3D.CULL_DISABLED
	finish.metallic=minf(finish.metallic,0.42)
	finish.roughness=maxf(finish.roughness,0.57)
	finish.normal_enabled=false if kind=="steel" or slot in ["Luvas","Cinto","Camisa","Peitoral"] else true
	finish.normal_scale=0.075
	Gear.suit_material(finish,item,slot)
	return finish

static func glove_color(item:Dictionary,style:String)->Color:
	var rank:=clampi(int(item.get("rarity",1)),0,METALS.size()-1)
	if Gear.layered(item):return Gear.lining(item,style,3)
	if Gear.is_ours(item):return Gear.tint(item,METALS[rank].darkened(0.30) if style=="Placas" else Color("5a4335")).darkened(0.12)
	if style=="Placas":return METALS[rank].lerp(Color("303945"),0.40)
	if style=="Malha":return Color("727b79")
	if style=="Tecido":return Color("384d74")
	return Color("685442")

static func design(slot:String,item:Dictionary,style:String,p:Vector3,n:Vector3,hips:Vector3,height:float,forward:float,region:String="")->Color:
	var rank:=clampi(int(item.get("rarity",1)),0,METALS.size()-1)
	var cls:=int(item.get("class",0))
	var metal:Color=METALS[rank].lerp(Color("303945"),0.48)
	var trim:Color=ACCENTS[rank].lerp(Color("c5a36a"),0.45)
	var dark:=metal.darkened(0.48)
	if style=="Tecido":
		metal=Color("384d74") if cls==2 else (Color("675183") if cls==6 else Color("8a8277"))
		dark=metal.darkened(0.42);trim=Color("d0b57f")
	elif style=="Couro":
		metal=Color("685442");dark=Color("302822");trim=Color("b69a69")
	elif style=="Malha":
		metal=Color("727b79");dark=Color("39433f")
	if Gear.is_ours(item):
		metal=Gear.tint(item,metal);dark=metal.darkened(0.45);trim=trim.lerp(Gear.trim(item),0.6)
	var x:=absf(p.x-hips.x)/height
	var y:=(p.y-hips.y)/height
	var front:=maxf(0.0,n.z*forward)
	var rear:=maxf(0.0,-n.z*forward)
	var c:=metal
	if Gear.layered(item) and slot in ["Peitoral","Calças","Botas","Luvas","Camisa"]:
		var limb:=anatomy(region) in ["Shoulder","UpperArm","LowerArm"]
		var base:=Gear.lining(item,style,1 if slot=="Camisa" or (slot=="Peitoral" and limb) else {"Peitoral":0,"Calças":2}.get(slot,3))
		return base.darkened(0.16*rear).lightened(0.05*front)
	if Gear.suit_texture(item,slot,"cor"):
		# O relevo pintado traz o desenho; por baixo fica so o forro da roupa.
		return metal.lerp(dark,0.55).lerp(metal,front*0.45)
	if slot in ["Peitoral","Camisa"] and anatomy(region) in ["UpperArm","LowerArm"]:
		# Sleeve fabric or flexible metal uses the same palette as the
		# breastplate, without the torso's lateral darkening or insignia.
		return metal.lerp(metal.lightened(0.18),front*0.55)
	if slot in ["Peitoral","Camisa","Tabardo"]:
		# Original breastplate with a broad center panel and a clean
		# symmetrical border. The sleeves use the same finish.
		var shoulder:=smoothstep(0.075,0.125,x)
		var rim:=absf(x-(0.070+0.16*clampf(y,0.0,0.24)))
		var collar:=absf(y-(0.256-0.58*x))
		var lower:=absf(y-(0.065+0.36*x))
		if style=="Placas" and slot=="Peitoral":
			c=metal.lerp(dark,shoulder*0.68)
			c=c.lerp(metal.lightened(0.22),front*(1.0-shoulder)*0.76)
			if y>0.065 and y<0.25:
				c=c.lerp(trim,(1.0-smoothstep(0.0025,0.007,rim))*front)
			if y>0.17:c=c.lerp(trim,(1.0-smoothstep(0.002,0.006,collar))*front*0.85)
			if y<0.14:c=c.lerp(trim,(1.0-smoothstep(0.003,0.007,lower))*front)
			var ridge:=absf(x-0.013)
			if y>0.11 and y<0.225:c=c.lerp(metal.lightened(0.32),(1.0-smoothstep(0.002,0.007,ridge))*front*0.7)
		else:
			var piping:=minf(collar,lower)
			c=metal.lerp(dark,shoulder*0.45)
			c=c.lerp(trim,(1.0-smoothstep(0.0025,0.006,piping))*front)
		c=c.lerp(dark,rear*0.12)

	elif slot=="Cinto":
		var integrated:=bool(item.get("integrated",false))
		c=Color("20242d").lerp(metal,0.30) if integrated else Color("382423").lerp(METALS[rank],0.28+0.06*rank)
		if not integrated:
			var dye=item.get("belt_color",item.get("color",null))
			if dye is Color:c=dye
			elif dye is String:c=Color.from_string(dye,c)
		var edge:=absf(y-0.012)
		if edge>0.015:c=c.lerp(dark,0.55)
		elif edge>0.012:c=c.lerp(trim,0.18 if integrated else 0.58)
	elif slot=="Calças":
		c=Color("20242d").lerp(metal,0.22+front*0.22)
		var seam:=absf(x-0.115-0.012*cos(y*20.0))
		c=c.lerp(dark,1.0-smoothstep(0.006,0.02,seam))
		if seam<0.003:c=c.lerp(trim,0.55)
		if rank>=2 and front>0.20:
			var diamond:=absf(x-0.079)/0.043+absf(y+0.173)/0.083
			if diamond<1.1:c=c.lerp(metal,0.52)
			if absf(diamond-1.0)<0.095 or absf(diamond-0.4)<0.065:c=trim
			if absf(y+0.065-0.45*absf(x-0.075))<0.005:c=trim.darkened(0.22)
	elif slot=="Luvas":
		# Painted fingers and palms retain their exact original geometry.
		c=glove_color(item,style)
	elif slot=="Botas":
		c=dark.lerp(metal,0.42+front*0.30)
		if absf(sin(y*PI*18.0))<0.08:c=trim.darkened(0.18)
	return c

# Repack only referenced vertices per material. This is important when a
# character has tens of thousands of vertices and several equipped garments.
static func compact(arrays:Array,shapes:Array,indices:PackedInt32Array)->Dictionary:
	var count:int=arrays[Mesh.ARRAY_VERTEX].size()
	var map:=PackedInt32Array();map.resize(count);map.fill(-1)
	var selected:=PackedInt32Array()
	var remapped:=PackedInt32Array();remapped.resize(indices.size())
	for i in indices.size():
		var v:=indices[i]
		if map[v]<0:
			map[v]=selected.size();selected.append(v)
		remapped[i]=map[v]
	var result:=compact_fields(arrays,selected,count)
	result[Mesh.ARRAY_INDEX]=remapped
	var morphs:Array=[]
	for shape in shapes:morphs.append(compact_fields(shape,selected,count))
	return {"arrays":result,"shapes":morphs}

static func compact_fields(arrays:Array,selected:PackedInt32Array,count:int)->Array:
	var result:=arrays.duplicate()
	for field in range(Mesh.ARRAY_MAX):
		if field==Mesh.ARRAY_INDEX or arrays[field]==null:continue
		var src=arrays[field]
		if src.is_empty():continue
		var stride:=int(src.size()/count)
		if stride<1 or src.size()!=stride*count:continue
		var dest=src.duplicate()
		dest.resize(selected.size()*stride)
		for i in selected.size():
			for k in stride:dest[i*stride+k]=src[selected[i]*stride+k]
		result[field]=dest
	return result

static func apply(actor:MeshInstance3D,base:ArrayMesh,data:Array,items:Dictionary,style:String,race:String,hips:Vector3,forward:float,slots:Array,closed_helm:bool=false,elf_shell:bool=false,elf_pants:bool=false,elf_boots:bool=false,elf_boot_top:float=0.352)->void:
	if items.has("Calças") and not items.has("Cinto"):
		items=items.duplicate()
		items["Cinto"]=items["Calças"].duplicate()
		items["Cinto"]["integrated"]=true
	var sigs:Array=[]
	for slot in PAINTED:
		if items.has(slot):sigs.append([slot,items[slot]])
	var signature:=JSON.stringify(["fitted_v22",style,race,sigs,closed_helm,elf_shell,elf_pants,elf_boots,elf_boot_top])
	if actor.get_meta("skin_wear_signature","")==signature:return
	if not base:return
	var blend_values:=PackedFloat32Array()
	for i in actor.get_blend_shape_count():blend_values.append(actor.get_blend_shape_value(i))
	if sigs.is_empty() and not closed_helm:
		actor.mesh=base
		actor.remove_meta("equipment_original_mesh")
		actor.set_meta("skin_wear_signature",signature)
		actor.set_meta("skin_wear_faces",{})
		actor.set_meta("hidden_head_triangles",0)
		actor.set_meta("hidden_torso_triangles",0)
		actor.set_meta("hidden_pants_triangles",0)
		actor.set_meta("hidden_boot_triangles",0)
		for i in blend_values.size():actor.set_blend_shape_value(i,blend_values[i])
		return
	var out:=ArrayMesh.new()
	for i in base.get_blend_shape_count():out.add_blend_shape(base.get_blend_shape_name(i))
	out.blend_shape_mode=base.blend_shape_mode
	var counts:Dictionary={}
	var hidden:=0
	var hidden_torso:=0
	var hidden_pants:=0
	var hidden_boots:=0
	var by_surface:Dictionary={}
	for d in data:by_surface[d.surface]=d
	for i in base.get_surface_count():
		var arrays:Array=base.surface_get_arrays(i)
		var shapes:Array=base.surface_get_blend_shape_arrays(i)
		var flags:int=base.surface_get_format(i)&Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
		var original_mat:=base.surface_get_material(i)
		if not by_surface.has(i) or base.surface_get_primitive_type(i)!=Mesh.PRIMITIVE_TRIANGLES:
			out.add_surface_from_arrays(base.surface_get_primitive_type(i),arrays,shapes,{},flags)
			out.surface_set_material(out.get_surface_count()-1,original_mat)
			continue
		var d:Dictionary=by_surface[i]
		var idx:PackedInt32Array=d.indices
		var tunic_dist:=PackedFloat32Array()
		var pants_dist:=PackedFloat32Array()
		if elf_shell:tunic_dist=ElfFit.distances(d,"torso",Catalog.sleeve_mode(items.get("Peitoral",items.get("Camisa",{})))=="long",elf_boots)
		if elf_pants:pants_dist=ElfFit.distances(d,"pants",false,elf_boots)
		var buckets:Dictionary={"":PackedInt32Array()}
		for slot in PAINTED:
			if items.has(slot):buckets[slot]=PackedInt32Array()
		for k in range(0,idx.size()-2,3):
			var a:=idx[k];var b:=idx[k+1];var c:=idx[k+2]
			var chosen:=""
			var covered:=0
			if closed_helm:
				for v in [a,b,c]:
					var pos:Vector3=d.to_rig*d.vertices[v]
					if (d.names[v]=="Head" and (race!="elfa_noturna" or pos.y>=d.limits.Head.y-d.height*0.045)) or (race=="elfa_noturna" and d.hair[v] and pos.y>=d.limits.Neck.y+d.height*0.008) or (race=="kitsune" and d.names[v]=="Neck" and pos.y>=d.limits.Head.y-d.height*0.082):covered+=1
			if covered>=2:
				hidden+=1
				continue
			if elf_shell and int(tunic_dist[a]>=0)+int(tunic_dist[b]>=0)+int(tunic_dist[c]>=0)>=2:
				hidden_torso+=1
				continue
			if elf_boots:
				var boot_votes:=0
				for v in [a,b,c]:
					var p:Vector3=d.to_rig*d.vertices[v]
					if anatomy(d.names[v]) in ["Foot","Toes","LowerLeg"] and p.y<elf_boot_top*d.height/1.716336:boot_votes+=1
				if boot_votes>=2:
					hidden_boots+=1
					continue
			if elf_pants and int(pants_dist[a]>=0)+int(pants_dist[b]>=0)+int(pants_dist[c]>=0)>=2:
				hidden_pants+=1
				continue


			var hoof_face:=false
			for v in [a,b,c]:
				if d.names[v]=="Tail" or (d.has("protected") and d.protected[v]):hoof_face=true
			if race in DIGITIGRADE:
				for v in [a,b,c]:
					if anatomy(d.names[v]) in ["Foot","Toes"]:hoof_face=true
			if not hoof_face:
				for slot in PAINTED:
					if not buckets.has(slot) or (slot=="Botas" and (race in DIGITIGRADE or elf_boots)) or (elf_pants and slot in ["Calças","Cinto"]) or (elf_shell and slot in ["Camisa","Peitoral"]):continue
					var bit:=1<<slots.find(slot)
					if slot in ["Peitoral","Camisa"]:
						var short_cut:=Catalog.sleeve_mode(items[slot])=="short"
						bit=1<<slots.find("Peitoral" if short_cut else "Camisa")
					var votes:=int((d.masks[a]&bit)!=0)+int((d.masks[b]&bit)!=0)+int((d.masks[c]&bit)!=0)
					if votes>=2:
						chosen=slot;break
			buckets[chosen].append(a);buckets[chosen].append(b);buckets[chosen].append(c)
		# The elf is already a smooth mesh. Seam snapping and spatial smoothing
		# deform its original overlapping ornamental surfaces and create cracks.
		var tailored:Dictionary={"vertices":arrays[Mesh.ARRAY_VERTEX],"normals":arrays[Mesh.ARRAY_NORMAL]} if race=="elfa_noturna" else tailor(arrays,d,buckets,style,hips,forward,items)
		for slot in buckets:
			var indices:PackedInt32Array=buckets[slot]
			if indices.is_empty():continue
			var assigned:=arrays.duplicate()
			assigned[Mesh.ARRAY_INDEX]=indices
			assigned[Mesh.ARRAY_VERTEX]=tailored.vertices
			assigned[Mesh.ARRAY_NORMAL]=tailored.normals
			if not slot.is_empty():
				var colors:=PackedColorArray();colors.resize(d.vertices.size())
				var used:=PackedByteArray();used.resize(d.vertices.size())
				var relief:=PackedVector2Array()
				if Gear.suit_texture(items[slot],slot,"cor"):relief.resize(d.vertices.size())
				for v in indices:
					if used[v]:continue
					used[v]=1
					var p:Vector3=d.to_rig*tailored.vertices[v]
					var n:Vector3=(d.to_rig.basis.inverse().transposed()*tailored.normals[v]).normalized()
					if not relief.is_empty():relief[v]=Gear.suit_uv(slot,d.names[v],p,hips,d,n.z*forward,Gear.layered(items[slot]))
					var pigment:=design(slot,items[slot],style,p,n,hips,d.height,forward,d.names[v])
					if slot in ["Camisa","Peitoral"] and Catalog.sleeve_mode(items[slot])=="short" and anatomy(d.names[v]) in ["UpperArm","Shoulder"]:
						var side:="Left" if d.names[v].begins_with("Left") else "Right"
						var start:Vector3=d.limits[side+"UpperArm"]
						var axis:Vector3=d.limits[side+"LowerArm"]-start
						var along:float=(p-start).dot(axis)/maxf(axis.length_squared(),0.000001)
						if absf(along-0.34)<0.035:pigment=pigment.darkened(0.34)
					colors[v]=pigment
				assigned[Mesh.ARRAY_COLOR]=colors
				if not relief.is_empty():assigned[Mesh.ARRAY_TEX_UV2]=relief
				if shapes.is_empty():assigned[Mesh.ARRAY_TANGENT]=null
				counts[slot]=int(counts.get(slot,0))+indices.size()/3
			var shifted_shapes:=shapes
			if base.blend_shape_mode==Mesh.BLEND_SHAPE_MODE_NORMALIZED:
				shifted_shapes=[]
				for shape in shapes:
					var sh:Array=shape.duplicate()
					# Copia: o vetor original e compartilhado, e cada vertice aparece em
					# varios triangulos. Somar nele acumulava o ajuste e rasgava a roupa.
					var before:PackedVector3Array=shape[Mesh.ARRAY_VERTEX]
					var sv:=before.duplicate()
					for v in indices:sv[v]=before[v]+tailored.vertices[v]-arrays[Mesh.ARRAY_VERTEX][v]
					sh[Mesh.ARRAY_VERTEX]=sv;shifted_shapes.append(sh)
			var packed:=compact(assigned,shifted_shapes,indices)
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,packed.arrays,packed.shapes,{},flags)
			out.surface_set_material(out.get_surface_count()-1,original_mat if slot.is_empty() else material(slot,items[slot],style,d.height))
			out.surface_set_name(out.get_surface_count()-1,"Body" if slot.is_empty() else "Wear_"+slot)
	if out.get_surface_count()==0:return
	actor.set_meta("equipment_original_mesh",base)
	actor.mesh=out
	for i in blend_values.size():actor.set_blend_shape_value(i,blend_values[i])
	actor.set_meta("skin_wear_signature",signature)
	actor.set_meta("skin_wear_faces",counts)
	actor.set_meta("hidden_head_triangles",hidden)
	actor.set_meta("hidden_torso_triangles",hidden_torso)
	actor.set_meta("hidden_pants_triangles",hidden_pants)
	actor.set_meta("hidden_boot_triangles",hidden_boots)

# Smooth each painted region in rig coordinates, not in UV space. This also
# welds duplicated UV seam vertices into the same neighborhood. No body
# normals or normal-map fur are reused on the finished garment.
static func tailor(arrays:Array,d:Dictionary,buckets:Dictionary,style:String,hips:Vector3,forward:float,items:Dictionary)->Dictionary:
	var orig:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
	var count:=orig.size()
	var tags:=PackedStringArray();tags.resize(count)
	var border:=PackedByteArray();border.resize(count)
	for slot in buckets:
		for v in buckets[slot]:
			if slot.is_empty():border[v]=1
			else:tags[v]=slot
	var xf:Transform3D=d.to_rig
	var inv:=xf.affine_inverse()
	var positions:=PackedVector3Array();positions.resize(count)
	var ns:=PackedVector3Array();ns.resize(count)
	var normal_xf:=xf.basis.inverse().transposed()
	var spacing:float=d.height*0.021
	var shared:Dictionary={}
	var edge_flags:=PackedInt32Array();edge_flags.resize(count)
	const BODY:=1
	const BELT:=2
	const TROUSERS:=4
	const TOP:=8
	const GLOVE:=16
	for slot in buckets:
		var bit:=BODY if slot.is_empty() else (BELT if slot=="Cinto" else (TROUSERS if slot=="Calças" else (TOP if slot in ["Camisa","Peitoral","Tabardo"] else (GLOVE if slot=="Luvas" else 0))))
		if bit==0:continue
		for v in buckets[slot]:edge_flags[v]|=bit
	var welded:Dictionary={}
	for i in count:
		positions[i]=xf*orig[i]
		ns[i]=(normal_xf*normals[i]).normalized()
		var key:=Vector3i((positions[i]*10000.0).round())
		if border[i]:shared[key]=true
		welded[key]=int(welded.get(key,0))|edge_flags[i]
	var seam_positions:=positions.duplicate()
	var shirt:Dictionary=items.get("Peitoral",items.get("Camisa",{}))
	var short_sleeve:=not shirt.is_empty() and Catalog.sleeve_mode(shirt)=="short"
	for i in count:
		var key:=Vector3i((positions[i]*10000.0).round())
		if shared.has(key):border[i]=1
		if d.protected[i]:continue
		var f:int=welded.get(key,0)
		var p:=positions[i]
		var h:float=d.height
		var part:=anatomy(d.names[i])
		var waist_region:=part in ["Hips","Spine","Chest","UpperChest","UpperLeg"]
		var y:float=(p.y-hips.y)/h
		if waist_region and absf(y)<0.075:
			var plane:=INF
			if (f&BELT)!=0:
				if (f&TROUSERS)!=0:plane=-0.007
				elif (f&(TOP|BODY))!=0:plane=0.031 if y>0.012 else -0.007
			elif (f&TROUSERS)!=0 and (f&(TOP|BODY))!=0:plane=0.031
			elif (f&TOP)!=0 and (f&BODY)!=0:plane=-0.008
			if plane!=INF and absf(y-plane)<0.038:
				p.y=hips.y+plane*h
				border[i]=1
		if (f&TOP)!=0 and (f&(BODY|GLOVE))!=0:
			if short_sleeve and part in ["Shoulder","UpperArm"]:
				var side:="Left" if d.names[i].begins_with("Left") else "Right"
				var start:Vector3=d.limits[side+"UpperArm"]
				var end:Vector3=d.limits[side+"LowerArm"]
				var axis:Vector3=end-start
				var along:float=(p-start).dot(axis)/maxf(axis.length_squared(),0.000001)
				if absf(along-0.34)<0.18:
					p+=axis*(0.34-along)
					border[i]=1
			elif not short_sleeve and not shirt.is_empty() and part in ["LowerArm","Hand"]:
				var side:="Left" if d.names[i].begins_with("Left") else "Right"
				var wrist:Vector3=d.limits[side+"Hand"]
				var axis:Vector3=d.limits[side+"LowerArm"]-wrist
				var along:float=(p-wrist).dot(axis)/maxf(axis.length_squared(),0.000001)
				var cut:=0.20 if (f&GLOVE)!=0 else 0.0
				if absf(along-cut)<0.17:
					p+=axis*(cut-along)
					border[i]=1
			elif part=="Neck" and absf(p.y-d.limits.Neck.y)<h*0.045:
				p.y=d.limits.Neck.y-h*0.008
				border[i]=1
		seam_positions[i]=p
	positions=seam_positions.duplicate()
	# Use a spatial low-pass surface fit in rig coordinates. A local
	# plane removes fine fur spikes without contracting the silhouette
	# toward every voxel centroid. Separate hands from coarser body voxels.
	var base_positions:=positions.duplicate()
	for pass_id in 3:
		var grid:Dictionary={}
		for i in count:
			if tags[i].is_empty():continue
			var small:=tags[i] in ["Luvas","Botas"]
			var cell_size:=spacing*0.24 if small else spacing
			var cell:=Vector3i((positions[i]/cell_size).floor())
			var key:=Vector4i(cell.x,cell.y,cell.z,int(small))
			if not grid.has(key):grid[key]=[Vector3.ZERO,Vector3.ZERO,0]
			var entry:Array=grid[key];entry[0]+=positions[i];entry[1]+=ns[i];entry[2]+=1
		var changed:=positions.duplicate()
		for i in count:
			if tags[i].is_empty() or border[i]:continue
			var small:=tags[i] in ["Luvas","Botas"]
			var cell_size:=spacing*0.24 if small else spacing
			var p:=positions[i];var cell:=Vector3i((p/cell_size).floor())
			var sum:=Vector3.ZERO;var total:=0.0;var normal_sum:=Vector3.ZERO
			for x in range(-1,2):
				for y in range(-1,2):
					for z in range(-1,2):
						var c:=cell+Vector3i(x,y,z)
						var key:=Vector4i(c.x,c.y,c.z,int(small))
						if not grid.has(key):continue
						var entry:Array=grid[key]
						var q:Vector3=entry[0]/float(entry[2])
						var distance:=p.distance_to(q)
						if distance>cell_size*1.65:continue
						var avg_normal:Vector3=entry[1].normalized()
						if avg_normal.dot(ns[i]) < (-0.12 if small else -0.38):continue
						var w:=1.0-smoothstep(0.0,cell_size*1.65,distance)
						sum+=q*w;total+=w;normal_sum+=avg_normal*w
			if total>0.001:
				var smooth_normal:=normal_sum.normalized()
				if smooth_normal.length_squared()<0.001:smooth_normal=ns[i]
				var delta:Vector3=sum/total-p
				# Tangential motion is limited to avoid folding triangles
				# over each other as densely sampled fur is flattened.
				var name:String=d.names[i]
				var tailored_top:=tags[i] in ["Peitoral","Camisa","Cinto"]
				if tailored_top:
					# Smooth fur peaks directly on the original skinned surface,
					# including deltoids; no independent sleeve or corset.
					var shift:=clampf(delta.dot(smooth_normal)*0.76,-d.height*0.004,d.height*0.004)
					changed[i]=p+smooth_normal*shift
				elif tags[i]!="Luvas" and anatomy(name) not in ["Hand","Shoulder","UpperArm"]:
					var shift:=clampf(delta.dot(smooth_normal)*0.30,-d.height*0.0015,d.height*0.0015)
					changed[i]=p+smooth_normal*shift
				ns[i]=ns[i].lerp(smooth_normal,0.82).normalized()
		positions=changed
	# Keep the character's original volume. Finger and shoulder geometry
	# must never shrink. Small offsets only smooth the garment finish.
	var result:=orig.duplicate()
	for i in count:
		if not seam_positions[i].is_equal_approx(xf*orig[i]):result[i]=inv*seam_positions[i]
	for i in count:
		var slot:=tags[i]
		if slot.is_empty() or border[i]:continue
		var p:=base_positions[i]
		var n:=ns[i]
		var h:float=d.height
		var original_normal:Vector3=(normal_xf*normals[i]).normalized()
		var part:=anatomy(d.names[i])
		var sensitive:=slot=="Luvas" or part in ["Hand","UpperArm","Shoulder"]
		var thickness:=h*0.003
		if slot in ["Peitoral","Camisa","Cinto"]:thickness=h*0.0015
		if slot=="Luvas":thickness=h*0.0022
		# Cap displacement relative to the authored surface. Preserve bones
		# and exact finger/shoulder contour, smoothing lighting instead.
		if slot in ["Peitoral","Camisa","Cinto"]:
			var change:Vector3=positions[i]-p
			p+=change.limit_length(h*0.008)
		elif not sensitive:
			var shift:float=clampf((positions[i]-p).dot(original_normal),-h*0.002,h*0.003)
			p+=original_normal*shift
		# Garment is offset outward after the bounded torso-only fit.
		var outward:=original_normal.lerp(n,0.35).normalized()
		result[i]=inv*(p+outward*thickness)
	var accum:=PackedVector3Array();accum.resize(count)
	for slot in buckets:
		if slot.is_empty():continue
		var indices:PackedInt32Array=buckets[slot]
		for k in range(0,indices.size()-2,3):
			var a:=indices[k];var b:=indices[k+1];var c:=indices[k+2]
			var normal:Vector3=(result[c]-result[a]).cross(result[b]-result[a])
			if normal.dot(normals[a]+normals[b]+normals[c])<0:normal=-normal
			accum[a]+=normal;accum[b]+=normal;accum[c]+=normal
	# Weld the newly calculated normals at UV seams; retain source outside.
	var sums:Dictionary={}
	for i in count:
		if tags[i].is_empty():continue
		var key:=Vector3i((result[i]*10000.0).round())
		sums[key]=sums.get(key,Vector3.ZERO)+accum[i]
	var out_normals:=normals.duplicate()
	for i in count:
		if tags[i].is_empty() or border[i]:continue
		var smooth_local:Vector3=(xf.basis.transposed()*ns[i]).normalized()
		var n:Vector3=sums[Vector3i((result[i]*10000.0).round())]
		if n.length_squared()>0.000000001 and n.normalized().dot(smooth_local)>0.0:
			out_normals[i]=smooth_local.lerp(n.normalized(),0.12).normalized()
		else:out_normals[i]=smooth_local
	return {"vertices":result,"normals":out_normals}

