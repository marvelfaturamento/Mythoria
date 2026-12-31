extends SceneTree
const Model=preload("res://scripts/characters/character_model.gd")
const Visual=preload("res://scripts/characters/equipment_visuals.gd")
func _initialize():call_deferred("run")
func run():
	var model:=Model.new();root.add_child(model)
	assert(model.setup("elfa_noturna","F"))
	assert(model.skeleton.get_bone_count()==52)
	assert(model.model_mesh.get_meta("elf_finger_vertices",0)>500)
	var original:=model.model_mesh.mesh
	var items:Dictionary={}
	for slot in ["Calças","Peitoral","Luvas","Munhequeiras","Capacete","Capa","Botas","Ombreiras","Cinto"]:
		items[slot]={"name":slot,"kind":"equip","rarity":3,"class":0,"slot":slot}
	items["Arma principal"]={"name":"Martelo de ferro","kind":"equip","slot":"Arma principal","rarity":3,"class":1}
	items["Arma à distância"]={"name":"Arco de treino","kind":"equip","slot":"Arma à distância","rarity":3,"class":3}
	Visual.apply(model,items,"Placas","elfa_noturna")
	var holder:=model.model_mesh.get_node("EquippedArmor")
	var active:Dictionary={}
	for piece in holder.get_children():
		active[piece.get_meta("slot")]=piece
		print("EQUIP ",piece.get_meta("slot")," ",piece.mesh.get_aabb())
	assert(model.model_mesh.get_meta("hidden_head_triangles",0)>0)
	assert(active.Capacete.get_meta("closed_helm",false))
	assert(active.Botas.mesh.get_aabb().size.x<0.61)
	assert(active.Botas.get_meta("elf_closed_boots",false))
	assert(active.Botas.get_meta("elf_replacement_boots",false))
	assert(active.Botas.get_child_count()==0)
	assert(active.Botas.get_meta("stuffin3d_asset","")=="steel-greaves")
	assert(active.Botas.get_meta("elf_knee_guard_removed",false))
	assert(active.Botas.mesh.get_aabb().size.y>0.42)
	assert(active.Calças.get_meta("elf_body_topology",false))
	assert(active.Peitoral.get_meta("elf_body_topology",false))
	assert(active.Calças.mesh.get_aabb().size.x<0.50)
	assert(active.Peitoral.mesh.get_aabb().end.y>1.48)
	assert(active.Calças.get_meta("elf_weight_transfer",false))
	assert(active.Peitoral.get_meta("elf_weight_transfer",false))
	for garment in [active.Calças,active.Peitoral]:
		var weights:PackedFloat32Array=garment.mesh.surface_get_arrays(0)[Mesh.ARRAY_WEIGHTS]
		var flexible:=0
		for i in range(0,weights.size(),4):
			assert(absf(weights[i]+weights[i+1]+weights[i+2]+weights[i+3]-1.0)<0.001)
			if weights[i+1]>0.03:flexible+=1
		assert(flexible>500)
	assert(active.Calças.get_meta("elf_replacement_pants",false))
	assert(model.model_mesh.get_meta("hidden_pants_triangles",0)>0)
	assert(model.model_mesh.get_meta("hidden_boot_triangles",0)>0)
	assert(active.Peitoral.get_meta("opaque_tunic",false))
	assert(model.model_mesh.get_meta("hidden_torso_triangles",0)>0)
	assert(active.Capacete.get_meta("flexible_panel",false))
	assert(active.Capacete.get_meta("helmet_eye_flames",false))
	assert(active.Peitoral.get_meta("continuous_collar",false))
	assert(active.Calças.get_meta("continuous_waist",false))
	assert(active.Capacete.mesh.get_aabb().size.y>0.30)
	var bow:Node3D
	for n in model.skeleton.get_node("EquippedAttachments").get_children():
		if n.get_meta("slot","")=="Arma à distância":bow=n
	assert(bow!=null)
	var left_palm:=Visual.Grip.palm(model.skeleton,"Left")
	var left_hand:=Visual.bone(model.skeleton,"LeftHand")
	var bow_rest:Transform3D=model.skeleton.get_bone_global_rest(left_hand)*bow.get_child(0).transform
	assert((bow_rest*Vector3(0,0,0.18)).distance_to(left_palm.center)<0.001)
	Visual.set_weapons_sheathed(model,true)
	assert(bow.get_meta("sheathed",false))
	assert(bow.bone_name==model.skeleton.get_bone_name(Visual.bone(model.skeleton,"UpperChest")))
	assert(model.skeleton.get_node("EquipmentGrip").grip_sides.is_empty())
	Visual.set_weapons_sheathed(model,false)
	assert(bow.bone_name==model.skeleton.get_bone_name(left_hand))
	var cape=active.Capa;assert(cape.bind_index>=0 and cape.hip_bind>=0)
	var arr:Array=cape.mesh.surface_get_arrays(0)
	# Toda a malha segue o peito; o pano compensa a pose na parte livre.
	for i in range(0,arr[Mesh.ARRAY_WEIGHTS].size(),4):assert(arr[Mesh.ARRAY_WEIGHTS][i]==1.0)
	var old_vertices:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
	model.position.z+=0.8
	cape._rebuild(0.1)
	var new_vertices:PackedVector3Array=cape.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for i in 13*2:assert(old_vertices[i].is_equal_approx(new_vertices[i]))
	assert(cape.mesh.get_aabb().end.y>1.42)
	model.position=Vector3.ZERO
	var grip=model.skeleton.get_node("EquipmentGrip")
	var palm:=Visual.Grip.palm(model.skeleton,"Right")
	assert(not palm.is_empty())
	var f:int=palm.fingers.Middle3
	model.skeleton.reset_bone_poses()
	var before:=model.skeleton.get_bone_global_pose(f).origin.distance_to(palm.center)
	grip._process_modification();model.skeleton.force_update_all_bone_transforms()
	var after:=model.skeleton.get_bone_global_pose(f).origin.distance_to(palm.center)
	assert(after<before*0.8)
	print("RUN_SOURCE ",model._names[&"Run"]," ",model.anim.get_animation(model._names[&"Run"]).length)
	assert(model.anim.get_animation(model._names[&"Walk"]).length==model.anim.get_animation(model._names[&"Backpedal"]).length)
	for state in [&"Run",&"Backpedal"]:
		model.anim.play(model._names[state],0.0);model.anim.advance(0)
		var start_foot:=model.skeleton.get_bone_global_pose(Visual.bone(model.skeleton,"LeftFoot")).origin
		var excursion:=0.0
		for k in 30:
			model.anim.seek(0.025*k,true)
			model.skeleton.force_update_all_bone_transforms()
			excursion=maxf(excursion,model.skeleton.get_bone_global_pose(Visual.bone(model.skeleton,"LeftFoot")).origin.distance_to(start_foot))
			for b in model.skeleton.get_bone_count():assert(model.skeleton.get_bone_pose_scale(b).is_equal_approx(Vector3.ONE))
		assert(excursion>0.12)
	# Equip sword and shield, store both at the back, then restore hands.
	items["Arma principal"]={"name":"Espada","slot":"Arma principal","weapon_key":"sword_A"}
	items["Arma secundária"]={"name":"Escudo","slot":"Arma secundária","weapon_key":"shield_tower"}
	items.erase("Arma à distância")
	Visual.apply(model,items,"Placas","elfa_noturna",true)
	var weapons:=model.skeleton.get_node("EquippedAttachments")
	var sword:BoneAttachment3D
	var shield:BoneAttachment3D
	for n in weapons.get_children():
		if n.get_meta("slot")=="Arma principal":sword=n
		if n.get_meta("slot")=="Arma secundária":shield=n
	assert(sword and shield and sword.bone_name==shield.bone_name)
	var back:=Vector3.FORWARD if Visual.at(model.skeleton,"LeftToes",Vector3.BACK).z>Visual.at(model.skeleton,"LeftFoot",Vector3.ZERO).z else Vector3.BACK
	assert(shield.get_child(0).position.dot(back)>sword.get_child(0).position.dot(back) or (model.skeleton.get_bone_global_rest(Visual.bone(model.skeleton,"UpperChest")).basis*(shield.get_child(0).position-sword.get_child(0).position)).dot(back)>0.03)
	Visual.set_weapons_sheathed(model,false)
	assert(sword.bone_name=="RightHand" and shield.bone_name=="LeftLowerArm")
	Visual.update_sword_carry(model.skeleton,true,1.0)
	var hand_basis:=model.skeleton.get_bone_global_pose(Visual.bone(model.skeleton,"RightHand")).basis
	assert((hand_basis*sword.get_child(0).basis.y).normalized().dot(-back)>0.8)
	items["Arma principal"]={"name":"Adaga","slot":"Arma principal","weapon_key":"dagger_A"}
	Visual.apply(model,items,"Placas","elfa_noturna",true)
	for n in weapons.get_children():
		if n.get_meta("slot")=="Arma principal":assert(n.bone_name=="Hips")
	Visual.apply(model,{"Botas":items.Botas},"Placas","elfa_noturna")
	assert(model.model_mesh.get_meta("hidden_boot_triangles",0)>0)
	assert(model.model_mesh.get_meta("hidden_pants_triangles",0)==0)
	Visual.apply(model,{"Calças":items.Calças},"Placas","elfa_noturna")
	assert(model.model_mesh.get_meta("hidden_boot_triangles",0)==0)
	assert(model.model_mesh.get_meta("hidden_pants_triangles",0)>0)
	Visual.apply(model,{"Camisa":{"name":"Camisa de manga longa","sleeve":"long","rarity":2}},"Tecido","elfa_noturna")
	var long_shirt:MeshInstance3D=holder.get_child(0)
	assert(long_shirt.get_meta("elf_body_topology",false))
	assert(long_shirt.mesh.get_aabb().size.x>0.61)
	assert(long_shirt.mesh.get_aabb().end.y>1.48)
	Visual.apply(model,{},"Placas","elfa_noturna")
	assert(model.model_mesh.mesh==original)
	print("ELF_EQUIPMENT_OK ",before," -> ",after)
	quit()
