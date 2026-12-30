extends SceneTree
## Run: godot --headless --path . --script tests/armor_anchor_contract.gd
const Anchors=preload("res://scripts/characters/armor_anchors.gd")
const Stuffin=preload("res://scripts/characters/stuffin3d_armor.gd")

func _initialize()->void:
	call_deferred("run")

func add(rig:Skeleton3D,name:String,parent:int,p:Vector3)->int:
	rig.add_bone(name)
	var b:=rig.get_bone_count()-1
	rig.set_bone_parent(b,parent)
	var local:=p if parent<0 else p-rig.get_bone_global_rest(parent).origin
	rig.set_bone_rest(b,Transform3D(Basis.IDENTITY,local))
	rig.reset_bone_pose(b)
	return b

func run()->void:
	var rig:=Skeleton3D.new()
	root.add_child(rig)
	var hips:=add(rig,"Hips",-1,Vector3(0,0.978,-0.021))
	var chest:=add(rig,"Chest",hips,Vector3(0,1.24,0))
	var top:=add(rig,"UpperChest",chest,Vector3(0,1.307,-0.007))
	add(rig,"Neck",top,Vector3(0,1.462,-0.042))
	for side in ["Left","Right"]:
		var s:=1.0 if side=="Left" else -1.0
		var clav:=add(rig,side+"Shoulder",top,Vector3(s*0.045,1.405,-0.035))
		var arm:=add(rig,side+"UpperArm",clav,Vector3(s*0.172,1.378,-0.061))
		var elbow:=add(rig,side+"LowerArm",arm,Vector3(s*0.252,1.171,-0.081))
		var hand:=add(rig,side+"Hand",elbow,Vector3(s*0.334,0.995,-0.045))
		add(rig,side+"HandIndex1",hand,Vector3(s*0.358,0.920,0.036))
		add(rig,side+"HandPinky1",hand,Vector3(s*0.368,0.923,-0.033))
		var thigh:=add(rig,side+"UpperLeg",hips,Vector3(s*0.1345,0.987,-0.019))
		var knee:=add(rig,side+"LowerLeg",thigh,Vector3(s*0.1401,0.541,-0.041))
		var foot:=add(rig,side+"Foot",knee,Vector3(s*0.14,0.081,-0.041))
		add(rig,side+"Toes",foot,Vector3(s*0.14,0.06,0.06))
	rig.force_update_all_bone_transforms()
	var shoulders:=Anchors.limbs(rig,"Ombreiras",Vector3.BACK,1.716,"knight-pauldrons")
	var legs:=Anchors.limbs(rig,"Calças",Vector3.BACK,1.716,"knight-breastplate")
	var gloves:=Anchors.limbs(rig,"Luvas",Vector3.BACK,1.716,"knight-gauntlets")
	var bracers:=Anchors.limbs(rig,"Munhequeiras",Vector3.BACK,1.716,"knight-gauntlets")
	assert(shoulders.size()==2 and legs.size()==4 and gloves.size()==2 and bracers.size()==2)
	for side in ["Left","Right"]:
		var pa:Dictionary=shoulders[side+"UpperArm"]
		assert(pa.binding==side+"Shoulder")
		assert(pa.bounds.size.length()<0.36)
		var pivot:=Anchors.joint(rig,side+"UpperArm")
		var arm_length:=pivot.distance_to(Anchors.joint(rig,side+"LowerArm"))
		var offset:Vector3=pa.frame*pa.bounds.get_center()-pivot
		assert(offset.x*signf(pivot.x)>arm_length*0.25 and offset.length()<arm_length*0.40)
		assert(legs[side+"ThighPlate"].binding==side+"UpperLeg")
		assert(legs[side+"Knee"].binding==side+"LowerLeg")
		assert((legs[side+"Knee"].frame*legs[side+"Knee"].bounds.get_center()).distance_to(Anchors.joint(rig,side+"LowerLeg"))<0.045)
		assert(gloves[side+"Hand"].binding==side+"Hand")
		assert(gloves[side+"Hand"].bounds.size.y<0.14)
		assert(bracers[side+"LowerArm"].binding==side+"LowerArm")
	# Bend the upper arm; a pauldron sits on the clavicle, not its elbow.
	var clav:=rig.find_bone("LeftShoulder")
	var arm:=rig.find_bone("LeftUpperArm")
	var before:=rig.get_bone_global_pose(clav)
	rig.set_bone_pose_rotation(arm,Quaternion(Vector3.BACK,1.0))
	rig.force_update_all_bone_transforms()
	assert(rig.get_bone_global_pose(clav).is_equal_approx(before))
	var box:=AABB(Vector3(-0.5,0,-0.2),Vector3(1,1,0.4))
	assert(Stuffin.source_group("Ombreiras",Vector3(0.35,0.8,0),box,"knight-pauldrons",false)=="LeftUpperArm")
	assert(Stuffin.source_group("Ombreiras",Vector3(0.35,0.3,0),box,"knight-pauldrons",false)=="")
	assert(Stuffin.source_group("Ombreiras",Vector3(0.1,0.8,0),box,"knight-pauldrons",false)=="")
	assert(Stuffin.anatomical_source_group("Calças",Vector3(-0.2,0.48,0),box,"knight-breastplate")=="RightThighPlate")
	assert(Stuffin.anatomical_source_group("Calças",Vector3(-0.2,0.28,0),box,"knight-breastplate")=="RightKnee")
	assert(Stuffin.anatomical_source_group("Luvas",Vector3(-0.2,0.08,0),box,"knight-gauntlets")=="")
	assert(Stuffin.anatomical_source_group("Luvas",Vector3(-0.2,0.35,0),box,"knight-gauntlets")=="RightHand")
	# When the library is present, exercise the original imported meshes.
	var actor:=MeshInstance3D.new()
	rig.add_child(actor)
	var skin:=Skin.new()
	for b in rig.get_bone_count():skin.add_bind(b,rig.get_bone_global_rest(b).affine_inverse())
	actor.skin=skin
	var holder:=Node3D.new()
	actor.add_child(holder)
	var data:Array=[{"height":1.716,"to_rig":Transform3D.IDENTITY,"vertices":PackedVector3Array(),"names":[],"masks":[]}]
	var tested:=0
	for key in ["knight-pauldrons","knight-breastplate","knight-breastplate-legendary","boss-knight-pauldrons","knight-gauntlets"]:
		if not Stuffin.available(key):continue
		var slots:Array=["Ombreiras","Calças"] if key!="knight-pauldrons" else ["Ombreiras"]
		if key=="knight-gauntlets":slots=["Luvas","Munhequeiras"]
		for slot in slots:
			var piece:=Stuffin.fit(rig,actor,holder,data,slot,{"model_source":"Stuffin3D","model_asset":key},"Placas","elfa_noturna",1)
			assert(piece!=null and piece.get_meta("anatomical_plate",false))
			var b:=piece.mesh.get_aabb()
			if slot=="Ombreiras":
				assert(b.position.y>1.20 and b.end.y<1.56 and b.size.x<0.76)
			if slot=="Luvas":assert(b.position.y>0.86 and b.end.y<1.04)
			for i in piece.mesh.get_surface_count():
				var a:=piece.mesh.surface_get_arrays(i)
				var ids:PackedInt32Array=a[Mesh.ARRAY_BONES]
				var bone_name:=rig.get_bone_name(ids[0])
				match slot:
					"Ombreiras":assert(bone_name.ends_with("Shoulder"))
					"Calças":assert(bone_name.ends_with("UpperLeg") or bone_name.ends_with("LowerLeg"))
					"Luvas":assert(bone_name.ends_with("Hand"))
					"Munhequeiras":assert(bone_name.ends_with("LowerArm"))
			print("ARMOR ",key," ",slot," ",b," ",piece.get_meta("armor_anchor_groups"))
			tested+=1
			piece.free()
	print("ARMOR ANCHOR CONTRACT OK; imported slots: ",tested)
	rig.free()
	quit()
