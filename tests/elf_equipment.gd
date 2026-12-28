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
	assert(not active.Capacete.get_meta("flexible_panel",false))
	assert(active.Capacete.mesh.get_aabb().size.y>0.30)
	var bow:Node3D
	for n in model.skeleton.get_node("EquippedAttachments").get_children():
		if n.get_meta("slot","")=="Arma à distância":bow=n
	assert(bow!=null)
	var left_palm:=Visual.Grip.palm(model.skeleton,"Left")
	var left_hand:=Visual.bone(model.skeleton,"LeftHand")
	var bow_rest:Transform3D=model.skeleton.get_bone_global_rest(left_hand)*bow.get_child(0).transform
	assert((bow_rest*Vector3(0,0,0.18)).distance_to(left_palm.center)<0.001)
	var cape=active.Capa;assert(cape.bind_index>=0 and cape.hip_bind>=0)
	var arr:Array=cape.mesh.surface_get_arrays(0)
	for i in range(0,13*4*4,4):assert(arr[Mesh.ARRAY_WEIGHTS][i]==1.0)
	assert(arr[Mesh.ARRAY_WEIGHTS][-3]>0.2)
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
	assert(model.anim.get_animation(model._names[&"Run"]).length==model.anim.get_animation(model._names[&"Backpedal"]).length)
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
	Visual.apply(model,{},"Placas","elfa_noturna")
	assert(model.model_mesh.mesh==original)
	print("ELF_EQUIPMENT_OK ",before," -> ",after)
	quit()
