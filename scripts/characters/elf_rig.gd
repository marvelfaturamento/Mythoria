extends RefCounted
## Runtime calibration of the 22-bone night-elf mesh. Preserve neutral
## coordinates and compensate inverse binds; no changes to the imported GLB.
const Shared=preload("res://scripts/characters/shared_animations.gd")

static func is_hair(p:Vector3,uv:Vector2,tex:Image,h:float)->bool:
	if not tex or p.y<h*0.622 or p.y>h*0.99 or absf(p.x)>h*0.115:return false
	var c:=tex.get_pixel(clampi(int(uv.x*tex.get_width()),0,tex.get_width()-1),clampi(int(uv.y*tex.get_height()),0,tex.get_height()-1))
	return c.g>0.40 and c.g>c.r*0.86 and c.g>c.b*0.82

static func install(rig:Skeleton3D,actor:MeshInstance3D)->bool:
	if not actor.skin or not actor.mesh is ArrayMesh or rig.get_bone_count()!=22:return false
	var h:=actor.mesh.get_aabb().size.y
	if h<0.1:return false
	var scale:=h/1.8
	var skin:=actor.skin.duplicate(true) as Skin
	var old:Array[Transform3D]=[];var corrected:Array[Transform3D]=[]
	for b in rig.get_bone_count():
		old.append(rig.get_bone_global_rest(b));corrected.append(old[b])
	var bind_for:Dictionary={}
	for i in skin.get_bind_count():
		var b:=skin.get_bind_bone(i)
		if b<0:b=rig.find_bone(skin.get_bind_name(i))
		if b>=0:bind_for[b]=i
	var hip:=Shared.target_bone(rig,"Hips")
	if hip<0 or not bind_for.has(hip):return false
	var to_rig:Transform3D=old[hip]*skin.get_bind_pose(bind_for[hip])
	var center:Vector3=old[hip].origin-Vector3(0,0.978227,-0.021386)*scale
	for side in ["Left","Right"]:
		var sign_side:=1.0 if side=="Left" else -1.0
		# Joint positions measured on the original 1.8 m elf mesh.
		for spec in [["Shoulder",0.045,1.405,-0.035],["UpperArm",0.172,1.378,-0.061],["LowerArm",0.252,1.171,-0.081],["Hand",0.334,0.995,-0.045]]:
			var b:=Shared.target_bone(rig,side+str(spec[0]))
			if b<0:return false
			corrected[b].origin=center+Vector3(sign_side*float(spec[1]),spec[2],spec[3])*scale
	for b in old.size():
		var parent:=rig.get_bone_parent(b)
		var rest:Transform3D=corrected[parent].affine_inverse()*corrected[b] if parent>=0 else corrected[b]
		rig.set_bone_rest(b,rest);rig.reset_bone_pose(b)
		if bind_for.has(b):
			var i:int=bind_for[b]
			skin.set_bind_pose(i,corrected[b].affine_inverse()*old[b]*skin.get_bind_pose(i))
	var fingers:Dictionary={}
	var side_bones:Dictionary={}
	for side in ["Left","Right"]:
		var sign_side:=1.0 if side=="Left" else -1.0
		var hand:=Shared.target_bone(rig,side+"Hand")
		side_bones[side]=[hand,Shared.target_bone(rig,side+"UpperArm"),Shared.target_bone(rig,side+"LowerArm"),Shared.target_bone(rig,side+"Shoulder")]
		var chains:Array=[]
		var specs=[["Index",0.358,0.920,0.036,0.367,0.830,0.057],["Middle",0.365,0.919,0.012,0.359,0.806,0.016],["Ring",0.369,0.917,-0.012,0.353,0.812,-0.004],["Pinky",0.368,0.923,-0.033,0.348,0.842,-0.029],["Thumb",0.331,0.967,0.025,0.327,0.882,0.079]]
		for spec in specs:
			var a:=center+Vector3(sign_side*float(spec[1]),spec[2],spec[3])*scale
			var c:=center+Vector3(sign_side*float(spec[4]),spec[5],spec[6])*scale
			var parent:=hand;var parent_rest:=corrected[hand]
			var binds:Array[int]=[]
			for k in 3:
				var pos:=a.lerp(c,[0.0,0.43,0.76][k])
				var global_rest:=Transform3D(Basis.IDENTITY,pos)
				rig.add_bone(side+"Hand"+str(spec[0])+str(k+1))
				var b:=rig.get_bone_count()-1
				rig.set_bone_parent(b,parent);rig.set_bone_rest(b,parent_rest.affine_inverse()*global_rest);rig.reset_bone_pose(b)
				binds.append(skin.get_bind_count());skin.add_bind(b,global_rest.affine_inverse()*to_rig)
				parent=b;parent_rest=global_rest
			chains.append({"a":a,"c":c,"binds":binds})
		fingers[side]=chains
	var torso_bones:Array[int]=[]
	for name in ["Hips","Spine","Chest","UpperChest"]:torso_bones.append(Shared.target_bone(rig,name))
	var head_bind:int=bind_for[Shared.target_bone(rig,"Head")]
	var source:=actor.mesh as ArrayMesh
	var out:=ArrayMesh.new()
	for b in source.get_blend_shape_count():out.add_blend_shape(source.get_blend_shape_name(b))
	out.blend_shape_mode=source.blend_shape_mode
	var finger_vertices:=0
	for surf in source.get_surface_count():
		var a:=source.surface_get_arrays(surf)
		var verts:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
		var bones:PackedInt32Array=a[Mesh.ARRAY_BONES]
		var weights:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS]
		var stride:=int(bones.size()/maxi(1,verts.size()))
		var uv:PackedVector2Array=a[Mesh.ARRAY_TEX_UV] if a[Mesh.ARRAY_TEX_UV]!=null else PackedVector2Array()
		var texture:Image
		var material:=source.surface_get_material(surf) as StandardMaterial3D
		if material and material.albedo_texture:
			texture=material.albedo_texture.get_image()
			if texture and texture.is_compressed():texture.decompress()
		if stride>=4:
			for i in verts.size():
				var p:Vector3=to_rig*verts[i]
				var q:Vector3=(p-center)/scale
				var side:="Left" if q.x>0 else "Right"
				var hand:int=side_bones[side][0]
				var shoulder:int=side_bones[side][1]
				var elbow:int=side_bones[side][2]
				var part:=absf(q.x)
				if uv.size()==verts.size() and q.y<1.57 and is_hair(q,uv[i],texture,1.8):
					var blend:=smoothstep(1.31,1.55,q.y)
					var chest_bind:int=bind_for[torso_bones[3]]
					_set_weights(bones,weights,i,stride,[head_bind,chest_bind],[blend,1.0-blend])
					continue
				if part>0.255 and q.y<1.04 and q.y>0.77:
					var best:=INF;var winner:Dictionary={};var along:=0.0
					for ch in fingers[side]:
						var axis:Vector3=ch.c-ch.a
						var t:float=(p-ch.a).dot(axis)/axis.length_squared()
						var distance:=p.distance_squared_to(ch.a+axis*clampf(t,0,1))
						if distance<best:best=distance;winner=ch;along=t
					if winner.is_empty() or along< -0.16:continue
					var blend:=smoothstep(-0.16,0.18,along)
					var step:=clampf(along,0.0,1.0)*2.65
					var idx:=mini(1,int(floor(step)));var mix:=clampf(step-idx,0,1)
					_set_weights(bones,weights,i,stride,[bind_for[hand],winner.binds[idx],winner.binds[idx+1]],[1.0-blend,blend*(1.0-mix),blend*mix])
					finger_vertices+=1
				elif part>0.148 and q.y>0.99 and q.y<1.45 and (part>0.19 or q.z<0.045):
					var a0:Vector3=corrected[shoulder].origin
					var b0:Vector3=corrected[elbow].origin
					var c0:Vector3=corrected[hand].origin
					var upper:=Geometry3D.get_closest_point_to_segment(p,a0,b0)
					var lower:=Geometry3D.get_closest_point_to_segment(p,b0,c0)
					if minf(p.distance_to(upper),p.distance_to(lower))>scale*0.095:continue
					var upper_l:=smoothstep(1.075,1.265,q.y)
					var wrist_l:=1.0-smoothstep(0.973,1.045,q.y)
					var shoulder_l:=smoothstep(1.30,1.45,q.y)*0.72
					var clavicle:int=side_bones[side][3]
					_set_weights(bones,weights,i,stride,[bind_for[clavicle],bind_for[shoulder],bind_for[elbow],bind_for[hand]],[upper_l*shoulder_l,upper_l*(1.0-shoulder_l),(1.0-upper_l)*(1.0-wrist_l),(1.0-upper_l)*wrist_l])
				elif part<0.25 and q.y>0.33 and q.y<1.055:
					# A continuous thigh -> pelvis -> spine transition. The previous
					# hard cutoff reassigned the top of the thigh to the torso.
					var upper_leg:=Shared.target_bone(rig,side+"UpperLeg")
					var lower_leg:=Shared.target_bone(rig,side+"LowerLeg")
					if not bind_for.has(upper_leg) or not bind_for.has(lower_leg):continue
					var upper_mix:=smoothstep(0.47,0.64,q.y)
					var body_mix:=smoothstep(0.85,1.045,q.y)
					var hip_mix:=1.0-smoothstep(0.93,1.066,q.y)
					_set_weights(bones,weights,i,stride,[bind_for[lower_leg],bind_for[upper_leg],bind_for[torso_bones[0]],bind_for[torso_bones[1]]],[(1-body_mix)*(1-upper_mix),(1-body_mix)*upper_mix,body_mix*hip_mix,body_mix*(1-hip_mix)])
				elif part<0.185 and q.y>0.92 and q.y<1.45:
					# Match the tunic: the bust follows upper chest rather than
					# independent clavicle and arm rotations.
					var low:=smoothstep(1.067,1.247,q.y)
					var upper_mix:=smoothstep(1.196,1.325,q.y)
					var hip_mix:=1.0-smoothstep(0.93,1.066,q.y)
					_set_weights(bones,weights,i,stride,[bind_for[torso_bones[0]],bind_for[torso_bones[1]],bind_for[torso_bones[2]],bind_for[torso_bones[3]]],[hip_mix,(1.0-hip_mix)*(1.0-low),(1.0-hip_mix)*low*(1.0-upper_mix),(1.0-hip_mix)*low*upper_mix])
			_weld_weights(verts,bones,weights,stride)
			a[Mesh.ARRAY_BONES]=bones;a[Mesh.ARRAY_WEIGHTS]=weights
		out.add_surface_from_arrays(source.surface_get_primitive_type(surf),a,source.surface_get_blend_shape_arrays(surf),{},source.surface_get_format(surf)&Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
		if material:
			var skin_mat:=material.duplicate() as StandardMaterial3D
			skin_mat.metallic=0.0;skin_mat.metallic_texture=null
			skin_mat.roughness=0.82;skin_mat.roughness_texture=null
			skin_mat.normal_scale=0.22
			out.surface_set_material(surf,skin_mat)
		else:out.surface_set_material(surf,source.surface_get_material(surf))
		out.surface_set_name(surf,source.surface_get_name(surf))
	actor.mesh=out;actor.skin=skin
	rig.force_update_all_bone_transforms()
	actor.set_meta("elf_finger_vertices",finger_vertices)
	return true

static func _set_weights(bones:PackedInt32Array,weights:PackedFloat32Array,i:int,stride:int,ids:Array,values:Array)->void:
	for k in stride:
		bones[i*stride+k]=ids[k] if k<ids.size() else 0
		weights[i*stride+k]=values[k] if k<values.size() else 0.0


# UV/material seam duplicates must move as a single point. Otherwise retargeted
# shoulders and hair split open when their independent weights diverge.
static func _weld_weights(verts:PackedVector3Array,bones:PackedInt32Array,weights:PackedFloat32Array,stride:int)->void:
	var groups:Dictionary={}
	for i in verts.size():
		var key:=Vector3i((verts[i]*20000.0).round())
		if not groups.has(key):groups[key]=[]
		groups[key].append(i)
	for group in groups.values():
		if group.size()<2:continue
		var totals:Dictionary={}
		for i in group:
			for k in stride:
				var b:=bones[i*stride+k]
				if weights[i*stride+k]>0.00001:totals[b]=float(totals.get(b,0.0))+weights[i*stride+k]
		var ids:=totals.keys()
		ids.sort_custom(func(a,b):return totals[a]>totals[b])
		ids.resize(mini(ids.size(),stride))
		var vals:Array=[]
		var sum:=0.0
		for id in ids:sum+=float(totals[id])
		if sum<=0.0:continue
		for id in ids:vals.append(float(totals[id])/sum)
		for i in group:_set_weights(bones,weights,i,stride,ids,vals)
