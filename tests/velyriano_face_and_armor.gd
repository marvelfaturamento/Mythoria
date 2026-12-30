extends SceneTree
const Model=preload("res://scripts/characters/character_model.gd")
const Visual=preload("res://scripts/characters/equipment_visuals.gd")
const Anchors=preload("res://scripts/characters/armor_anchors.gd")
func _initialize()->void:call_deferred("run")
func bind_bone(rig:Skeleton3D,skin:Skin,id:int)->int:
	var b:=skin.get_bind_bone(id)
	return b if b>=0 else rig.find_bone(skin.get_bind_name(id))
func run()->void:
	var model:=Model.new();root.add_child(model)
	assert(model.setup("velyriano","F"))
	var rig:=model.skeleton
	var actor:=model.model_mesh
	var head:=rig.find_bone("Head")
	var reference:Dictionary={}
	var seams:=0
	var face_points:=0
	for s in actor.mesh.get_surface_count():
		var a:=actor.mesh.surface_get_arrays(s)
		var vertices:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
		var joints:PackedInt32Array=a[Mesh.ARRAY_BONES]
		var weights:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS]
		var stride:=int(joints.size()/vertices.size())
		var material:=actor.mesh.surface_get_material(s) as StandardMaterial3D
		assert(material and material.metallic<0.01 and material.roughness>=0.8)
		for i in vertices.size():
			var p:=vertices[i]
			var key:=Vector3i((p*100000.0).round())
			var weight_signature:Dictionary={}
			var head_weight:=0.0
			for k in stride:
				var w:=weights[i*stride+k]
				if w<0.00001:continue
				var b:=bind_bone(rig,actor.skin,joints[i*stride+k])
				weight_signature[b]=w
				if b==head:head_weight+=w
			if reference.has(key):
				seams+=1
				var old:Dictionary=reference[key]
				assert(old.size()==weight_signature.size())
				for b in old:assert(absf(float(old[b])-float(weight_signature.get(b,0.0)))<0.0001)
			else:reference[key]=weight_signature
			if p.y>1.56 and p.z>0.005 and absf(p.x)<0.10:
				assert(head_weight>0.95)
				face_points+=1
	assert(seams>100 and face_points>100)
	print("WELDED UV SEAMS ",seams,"; protected face samples ",face_points)
	var items:Dictionary={"Ombreiras":{"name":"Ombreiras","kind":"equip","slot":"Ombreiras","class":0,"rarity":3,"model_source":"Stuffin3D","model_asset":"boss-knight-pauldrons"}}
	Visual.apply(model,items,"Placas","velyriano")
	var holder:=actor.get_node("EquippedArmor")
	var part:=holder.get_child(0) as MeshInstance3D
	assert(part.get_meta("anatomical_plate",false))
	var points:Dictionary={}
	for s in part.mesh.get_surface_count():
		var a:=part.mesh.surface_get_arrays(s)
		var verts:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
		var ids:PackedInt32Array=a[Mesh.ARRAY_BONES]
		var b:=bind_bone(rig,part.skin,ids[0])
		var name:=rig.get_bone_name(b)
		assert(name.ends_with("Shoulder"))
		var side:="Left" if name.begins_with("Left") else "Right"
		var box:=AABB(verts[0],Vector3.ZERO)
		for p in verts:box=box.expand(p)
		if points.has(side):points[side]=(points[side] as AABB).merge(box)
		else:points[side]=box
	for side in ["Left","Right"]:
		var b:AABB=points[side]
		var pivot:=Anchors.joint(rig,side+"UpperArm")
		var length:=pivot.distance_to(Anchors.joint(rig,side+"LowerArm"))
		assert((b.get_center().x-pivot.x)*signf(pivot.x)>length*0.15)
		assert(b.size.x<length*1.35)
		print("SHOULDER ",side," ",b," STEP OUT ",absf(b.get_center().x-pivot.x))
	for clip in [&"Idle",&"Walk",&"Run",&"Jump",&"Cast_Spell"]:
		model.play(clip,0.0)
		model.anim.advance(0.18)
		rig.force_update_all_bone_transforms()
		for b in rig.get_bone_count():assert(rig.get_bone_global_pose(b).origin.is_finite())
	print("VELYRIANO FACE AND ARMOR OK")
	model.free()
	quit()
