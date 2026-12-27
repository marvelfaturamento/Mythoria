extends RefCounted
## Painted garments use the avatar's actual triangles, bone weights and blend
## shapes. Each triangle is assigned to exactly one surface/material. No
## overlapping torso/leg/hand meshes, no fictitious rigid limbs.
const Materials=preload("res://scripts/characters/armor_materials.gd")
const PAINTED=["Botas","Luvas","Tabardo","Peitoral","Camisa","Calças"]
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
	finish.metallic=minf(finish.metallic,0.55)
	finish.roughness=maxf(finish.roughness,0.52)
	return finish

static func design(slot:String,item:Dictionary,style:String,p:Vector3,n:Vector3,hips:Vector3,height:float,forward:float)->Color:
	var rank:=clampi(int(item.get("rarity",1)),0,METALS.size()-1)
	var cls:=int(item.get("class",0))
	var metal:Color=METALS[rank]
	var trim:Color=ACCENTS[rank]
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
			c=metal.lerp(dark,smoothstep(0.12,0.19,x)*0.65)
			if y<0.14:
				var rib:=absf(sin((y+x*0.13)*PI*25.0))
				c=c.lerp(dark,1.0-smoothstep(0.07,0.29,rib))
			if seam<0.005 or collar<0.006 or waist<0.005:c=trim
			elif seam<0.011 or collar<0.012:c=dark
			var diamond:=x/0.038+absf(y-0.205)/0.048
			if front>0.45 and diamond<1.0:c=trim if diamond>0.77 else dark.lightened(0.16)
		else:
			if x<0.012 or seam<0.004 or waist<0.005:c=trim
			elif x<0.025:c=dark
		c=c.lerp(dark, rear*0.18)
	elif slot=="Calças":
		c=dark.lerp(metal,front*0.80)
		var line:=absf(sin((y+0.11*x)*PI*16.0))
		if style in ["Placas","Malha"] and front>0.20:
			if line<0.10:c=trim.darkened(0.12)
			elif line<0.24:c=dark
		elif x>0.12 and x<0.13:c=trim.darkened(0.22)
	elif slot=="Luvas":
		# Painted fingers and palms retain their exact original geometry.
		c=dark.lerp(metal,0.52+front*0.33)
		if style=="Placas" and absf(sin(y*PI*34.0))<0.11:c=dark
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

static func apply(actor:MeshInstance3D,base:ArrayMesh,data:Array,items:Dictionary,style:String,race:String,hips:Vector3,forward:float,slots:Array)->void:
	var sigs:Array=[]
	for slot in PAINTED:
		if items.has(slot):sigs.append([slot,items[slot]])
	var signature:=JSON.stringify([style,race,sigs])
	if actor.get_meta("skin_wear_signature","")==signature:return
	if not base:return
	var blend_values:=PackedFloat32Array()
	for i in actor.get_blend_shape_count():blend_values.append(actor.get_blend_shape_value(i))
	if sigs.is_empty():
		actor.mesh=base
		actor.remove_meta("equipment_original_mesh")
		actor.set_meta("skin_wear_signature",signature)
		actor.set_meta("skin_wear_faces",{})
		for i in blend_values.size():actor.set_blend_shape_value(i,blend_values[i])
		return
	var out:=ArrayMesh.new()
	for i in base.get_blend_shape_count():out.add_blend_shape(base.get_blend_shape_name(i))
	out.blend_shape_mode=base.blend_shape_mode
	var counts:Dictionary={}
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
			var hoof_face:=false
			if race in DIGITIGRADE:
				for v in [a,b,c]:
					if anatomy(d.names[v]) in ["Foot","Toes"]:hoof_face=true
			if not hoof_face:
				for slot in PAINTED:
					if not buckets.has(slot):continue
					var bit:=1<<slots.find(slot)
					var votes:=int((d.masks[a]&bit)!=0)+int((d.masks[b]&bit)!=0)+int((d.masks[c]&bit)!=0)
					if votes>=2:
						chosen=slot;break
			buckets[chosen].append(a);buckets[chosen].append(b);buckets[chosen].append(c)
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
					var p:Vector3=d.to_rig*d.vertices[v]
					var n:Vector3=(d.to_rig.basis.inverse().transposed()*d.normals[v]).normalized()
					colors[v]=design(slot,items[slot],style,p,n,hips,d.height,forward)
				assigned[Mesh.ARRAY_COLOR]=colors
				counts[slot]=int(counts.get(slot,0))+indices.size()/3
			var packed:=compact(assigned,shapes,indices)
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,packed.arrays,packed.shapes,{},flags)
			out.surface_set_material(out.get_surface_count()-1,original_mat if slot.is_empty() else material(slot,items[slot],style,d.height))
			out.surface_set_name(out.get_surface_count()-1,"Body" if slot.is_empty() else "Wear_"+slot)
	if out.get_surface_count()==0:return
	actor.set_meta("equipment_original_mesh",base)
	actor.mesh=out
	for i in blend_values.size():actor.set_blend_shape_value(i,blend_values[i])
	actor.set_meta("skin_wear_signature",signature)
	actor.set_meta("skin_wear_faces",counts)
