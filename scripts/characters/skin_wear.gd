extends RefCounted
## Derive a smooth fitted garment surface from the skinned body. The covered
## skin is replaced, not drawn under the clothing. Keep the existing rig.
const Materials=preload("res://scripts/characters/armor_materials.gd")
const PAINTED=["Botas","Luvas","Cinto","Tabardo","Peitoral","Camisa","Calças"]
const HOOFED=["minotauro","draenei","draenei_like","draenei_feminina"]
const DIGITIGRADE=HOOFED+["dragonide","corvo","kitsune","lupareo","felino"]
const METALS=[Color("575e65"),Color("68727c"),Color("73828a"),Color("576e87"),Color("52636f"),Color("a28a59"),Color("766a90")]
const ACCENTS=[Color("82745a"),Color("a08a5c"),Color("ad995b"),Color("c2a873"),Color("c5a45e"),Color("dcc18a"),Color("b7a7d5")]

static func anatomy(name:String)->String:
	return name.trim_prefix("Left").trim_prefix("Right")

static func material(slot:String,item:Dictionary,style:String,height:float)->StandardMaterial3D:
	var kind:="steel" if style=="Placas" else ("mail" if style=="Malha" else ("leather" if style=="Couro" else "cloth"))
	if slot in ["Camisa","Tabardo"]:kind="cloth"
	if slot=="Calças" and style=="Placas":kind="steel"
	if slot=="Luvas" and style=="Placas":kind="steel"
	var finish:=Materials.finish(kind,Color.WHITE,9.0/maxf(height,0.1),true)
	finish.cull_mode=BaseMaterial3D.CULL_BACK
	finish.metallic=minf(finish.metallic,0.42)
	finish.roughness=maxf(finish.roughness,0.57)
	finish.normal_scale=0.12 if kind=="steel" else 0.25
	return finish

static func glove_color(item:Dictionary,style:String)->Color:
	var rank:=clampi(int(item.get("rarity",1)),0,METALS.size()-1)
	if style=="Placas":return METALS[rank].lerp(Color("303945"),0.40)
	if style=="Malha":return Color("727b79")
	if style=="Tecido":return Color("384d74")
	return Color("685442")

static func design(slot:String,item:Dictionary,style:String,p:Vector3,n:Vector3,hips:Vector3,height:float,forward:float)->Color:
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
	var x:=absf(p.x-hips.x)/height
	var y:=(p.y-hips.y)/height
	var front:=maxf(0.0,n.z*forward)
	var rear:=maxf(0.0,-n.z*forward)
	var c:=metal
	if slot in ["Peitoral","Camisa","Tabardo"]:
		# Broad chest panels separated by a narrow engraved seam;
		# a small central diamond and curved metallic piping.
		var seam:=absf(y-(0.18-0.30*x))
		var collar:=absf(y-(0.265-0.28*x))
		var waist:=absf(y-0.035)
		if style=="Placas":
			# A large coherent plate, dark side panels and raised edges:
			# fewer, wider shapes than the original noisy painted stripes.
			var edge:=x-(0.092+0.14*clampf(y,0.0,0.25))
			c=metal.lerp(Color("252c37"),smoothstep(-0.012,0.018,edge))
			var edging:=1.0-smoothstep(0.004,0.012,absf(edge))
			c=c.lerp(trim,edging*0.86)
			if y<0.16:
				var rib:=absf(sin((y+0.055*x)*PI*12.0))
				c=c.lerp(Color("26303b"),(1.0-smoothstep(0.08,0.28,rib))*0.74)
			var band:=1.0-smoothstep(0.004,0.011,seam)
			c=c.lerp(trim,band*front*0.85)
			var diamond:=x/0.044+absf(y-0.205)/0.050
			if front>0.35 and diamond<1.1:
				c=c.lerp(trim,1.0-smoothstep(0.08,0.24,absf(diamond-0.85)))
		else:
			if x<0.012 or seam<0.004 or waist<0.005:c=trim
			elif x<0.025:c=dark
		c=c.lerp(dark,rear*0.13)

	elif slot=="Cinto":
		var integrated:=bool(item.get("integrated",false))
		c=Color("20242d").lerp(metal,0.30) if integrated else Color("382423").lerp(METALS[rank],0.28+0.06*rank)
		if not integrated:
			var dye=item.get("belt_color",item.get("color",null))
			if dye is Color:c=dye
			elif dye is String:c=Color.from_string(dye,c)
		var edge:=absf(y-0.012)
		if edge>0.013:c=c.lerp(trim,0.38 if integrated else 0.92)
		elif absf(y-0.012)<0.004 and absf(fposmod(x+0.02,0.04)-0.02)<0.004:c=trim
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

static func apply(actor:MeshInstance3D,base:ArrayMesh,data:Array,items:Dictionary,style:String,race:String,hips:Vector3,forward:float,slots:Array,closed_helm:bool=false)->void:
	if items.has("Calças") and not items.has("Cinto"):
		items=items.duplicate()
		items["Cinto"]=items["Calças"].duplicate()
		items["Cinto"]["integrated"]=true
	var sigs:Array=[]
	for slot in PAINTED:
		if items.has(slot):sigs.append([slot,items[slot]])
	var signature:=JSON.stringify(["fitted_v9",style,race,sigs,closed_helm])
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
		for i in blend_values.size():actor.set_blend_shape_value(i,blend_values[i])
		return
	var out:=ArrayMesh.new()
	for i in base.get_blend_shape_count():out.add_blend_shape(base.get_blend_shape_name(i))
	out.blend_shape_mode=base.blend_shape_mode
	var counts:Dictionary={}
	var hidden:=0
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
		var buckets:Dictionary={"":PackedInt32Array()}
		for slot in PAINTED:
			if items.has(slot):buckets[slot]=PackedInt32Array()
		for k in range(0,idx.size()-2,3):
			var a:=idx[k];var b:=idx[k+1];var c:=idx[k+2]
			var chosen:=""
			if closed_helm and int(d.names[a]=="Head")+int(d.names[b]=="Head")+int(d.names[c]=="Head")>=2:
				hidden+=1
				continue
			var hoof_face:=false
			for v in [a,b,c]:
				if d.names[v]=="Tail" or (d.has("protected") and d.protected[v]):hoof_face=true
			if race in DIGITIGRADE:
				for v in [a,b,c]:
					if anatomy(d.names[v]) in ["Foot","Toes"]:hoof_face=true
			if not hoof_face:
				for slot in PAINTED:
					if not buckets.has(slot) or (slot=="Botas" and race in DIGITIGRADE):continue
					var bit:=1<<slots.find(slot)
					var votes:=int((d.masks[a]&bit)!=0)+int((d.masks[b]&bit)!=0)+int((d.masks[c]&bit)!=0)
					if votes>=2:
						chosen=slot;break
			buckets[chosen].append(a);buckets[chosen].append(b);buckets[chosen].append(c)
		var tailored:=tailor(arrays,d,buckets,style,hips,forward)
		for slot in buckets:
			var indices:PackedInt32Array=buckets[slot]
			if indices.is_empty():continue
			var assigned:=arrays.duplicate()
			assigned[Mesh.ARRAY_INDEX]=indices
			if not slot.is_empty():
				var colors:=PackedColorArray();colors.resize(d.vertices.size())
				var used:=PackedByteArray();used.resize(d.vertices.size())
				for v in indices:
					if used[v]:continue
					used[v]=1
					var p:Vector3=d.to_rig*tailored.vertices[v]
					var n:Vector3=(d.to_rig.basis.inverse().transposed()*tailored.normals[v]).normalized()
					colors[v]=design(slot,items[slot],style,p,n,hips,d.height,forward)
				assigned[Mesh.ARRAY_COLOR]=colors
				assigned[Mesh.ARRAY_VERTEX]=tailored.vertices
				assigned[Mesh.ARRAY_NORMAL]=tailored.normals
				if shapes.is_empty():assigned[Mesh.ARRAY_TANGENT]=null
				counts[slot]=int(counts.get(slot,0))+indices.size()/3
			var shifted_shapes:=shapes
			if not slot.is_empty() and base.blend_shape_mode==Mesh.BLEND_SHAPE_MODE_NORMALIZED:
				shifted_shapes=[]
				for shape in shapes:
					var sh:Array=shape.duplicate()
					var sv:PackedVector3Array=shape[Mesh.ARRAY_VERTEX]
					for v in indices:sv[v]=shape[Mesh.ARRAY_VERTEX][v]+tailored.vertices[v]-arrays[Mesh.ARRAY_VERTEX][v]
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

# Smooth each painted region in rig coordinates, not in UV space. This also
# welds duplicated UV seam vertices into the same neighborhood. No body
# normals or normal-map fur are reused on the finished garment.
static func tailor(arrays:Array,d:Dictionary,buckets:Dictionary,style:String,hips:Vector3,forward:float)->Dictionary:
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
	var spacing:float=d.height*0.037
	var shared:Dictionary={}
	for i in count:
		positions[i]=xf*orig[i]
		ns[i]=(normal_xf*normals[i]).normalized()
		var key:=Vector3i((positions[i]*10000.0).round())
		if border[i]:shared[key]=true
	for i in count:
		if shared.has(Vector3i((positions[i]*10000.0).round())):border[i]=1
	# Area-scale smoothing rather than adjacency-only smoothing, which is
	# ineffective on densely tessellated fur. Separate opposite surfaces.
	var base_positions:=positions.duplicate()
	for pass_id in 3:
		var grid:Dictionary={}
		for i in count:
			if tags[i].is_empty():continue
			var cell:=Vector3i((positions[i]/spacing).floor())
			var normal:=ns[i]
			var key:=cell
			if not grid.has(key):grid[key]=[Vector3.ZERO,Vector3.ZERO,0]
			var entry:Array=grid[key];entry[0]+=positions[i];entry[1]+=normal;entry[2]+=1
		var changed:=positions.duplicate()
		for i in count:
			if tags[i].is_empty() or border[i]:continue
			# Small gloves and feet keep their individual digits.
			if tags[i] in ["Luvas","Botas"]:continue
			var p:=positions[i];var cell:=Vector3i((p/spacing).floor())
			var sum:=Vector3.ZERO;var total:=0.0;var normal_sum:=Vector3.ZERO
			for x in range(-1,2):
				for y in range(-1,2):
					for z in range(-1,2):
						var key:=cell+Vector3i(x,y,z)
						if not grid.has(key):continue
						var entry:Array=grid[key]
						var q:Vector3=entry[0]/float(entry[2])
						var distance:=p.distance_to(q)
						if distance>spacing*1.65:continue
						var avg_normal:Vector3=entry[1].normalized()
						if avg_normal.dot(ns[i]) < -0.2:continue
						var w:=1.0-smoothstep(0.0,spacing*1.65,distance)
						sum+=q*w;total+=w;normal_sum+=avg_normal*w
			if total>0.001:
				var delta:Vector3=sum/total-p
				changed[i]=p+delta*0.72
				if normal_sum.length_squared()>0.001:ns[i]=ns[i].lerp(normal_sum.normalized(),0.65).normalized()
		positions=changed
	# Smooth contour plus sculpted, rounded plating and independent cloth
	# waistband/cuffs. Thickness is in rig units, controlled by body height.
	var result:=orig.duplicate()
	for i in count:
		var slot:=tags[i]
		if slot.is_empty() or border[i]:continue
		var p:=positions[i];var n:=ns[i]
		var y:float=(p.y-hips.y)/d.height
		var x:float=absf(p.x-hips.x)/d.height
		var front:=maxf(0.0,n.z*forward)
		var height:float=d.height
		var thickness:=height*0.008
		if slot in ["Luvas","Botas"]:thickness=height*0.004
		elif slot=="Peitoral" and style=="Placas":
			var wave:=0.5+0.5*cos((y+0.045*cos(x*14.0))*TAU*6.0)
			thickness=height*(0.014+0.025*front*wave*wave)
		# Smoothed position replaces the fur; original vertex normal drives
		# only a small relief. Bounds protect narrow anatomy.
		var displacement:=p-base_positions[i]
		if displacement.length()>height*0.035:p=base_positions[i]+displacement.normalized()*height*0.035
		result[i]=inv*(p+n*thickness)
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
		if tags[i].is_empty():continue
		var n:Vector3=sums[Vector3i((result[i]*10000.0).round())]
		if n.length_squared()>0.000000001:out_normals[i]=n.normalized()
	return {"vertices":result,"normals":out_normals}
