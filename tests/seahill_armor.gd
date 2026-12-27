extends SceneTree
const Seahill=preload("res://scripts/characters/seahill_armor.gd")
const Forge=preload("res://scripts/characters/forged_weapons.gd")
const Visual=preload("res://scripts/characters/equipment_visuals.gd")
class TestModel extends Node3D:
	var skeleton:Skeleton3D
	var model_mesh:MeshInstance3D
func _initialize():call_deferred("run")
func run():
	if not Seahill.archive().is_empty():
		assert(not Seahill.source("human_plate.glb").is_empty())
	var model:=TestModel.new()
	root.add_child(model)
	var rig:=Skeleton3D.new()
	model.add_child(rig)
	model.skeleton=rig
	var names:=["Hips","Spine","Chest","Head","LeftUpperLeg","LeftLowerLeg","LeftFoot","RightUpperLeg","RightLowerLeg","RightFoot","LeftUpperArm","LeftLowerArm","LeftHand","RightUpperArm","RightLowerArm","RightHand","Neck"]
	var coords:=[Vector3(0,0.9,0),Vector3(0,1.1,0),Vector3(0,1.35,0),Vector3(0,1.55,0),Vector3(-0.1,0.8,0),Vector3(-0.1,0.45,0),Vector3(-0.1,0.08,0),Vector3(0.1,0.8,0),Vector3(0.1,0.45,0),Vector3(0.1,0.08,0),Vector3(-0.25,1.32,0),Vector3(-0.42,1.1,0),Vector3(-0.45,0.9,0),Vector3(0.25,1.32,0),Vector3(0.42,1.1,0),Vector3(0.45,0.9,0),Vector3(0,1.45,0)]
	for i in names.size():
		rig.add_bone(names[i])
		rig.set_bone_rest(i,Transform3D(Basis.IDENTITY,coords[i]))
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Triangles with full rig weights for each body region.
	for i in names.size():
		var center:Vector3=coords[i]
		if names[i]=="Head": center.y+=0.12
		for delta in [Vector3(-0.035,0.015,0.03),Vector3(0.035,0.015,0.03),Vector3(0,0.045,-0.03),Vector3(0.035,0.015,-0.03),Vector3(-0.035,0.015,-0.03),Vector3(0,0.045,0.03)]:
			st.set_normal(Vector3.BACK)
			st.set_bones(PackedInt32Array([i,0,0,0]))
			st.set_weights(PackedFloat32Array([1,0,0,0]))
			st.add_vertex(center+delta)
	var actor:=MeshInstance3D.new()
	actor.mesh=st.commit()
	rig.add_child(actor)
	model.model_mesh=actor
	actor.skin=rig.create_skin_from_rest_transforms()
	actor.skeleton=actor.get_path_to(rig)
	var original_mesh:=actor.mesh
	var items:Dictionary={}
	for slot in ["Calças","Ombreiras","Peitoral","Botas","Luvas","Cinto","Capacete","Camisa","Capa","Arma principal","Arma secundária","Arma à distância"]:
		items[slot]={"kind":"equip","name":slot,"rarity":2,"class":1}
	Visual.apply(model,items,"Placas","humano")
	var holder:=actor.get_node("EquippedArmor")
	var attachments:=rig.get_node("EquippedAttachments")
	var active:Dictionary={}
	for child in holder.get_children():
		active[child.get_meta("slot")]=child
		assert(child.mesh.get_surface_count()>0)
		if child.get_meta("dynamic_cape",false):continue
		assert(child.skin!=null)
		assert(child.get_node(child.skeleton)==rig)
	for slot in ["Ombreiras","Cinto","Capacete","Capa"]:
		assert(active.has(slot),"Missing "+slot)
	for slot in active:
		assert(not active[slot].has_meta("seahill_asset"),"The stylized pack must not override realistic equipment: "+slot)
	var painted:Dictionary=actor.get_meta("skin_wear_faces",{})
	for slot in ["Calças","Peitoral","Botas","Luvas"]:assert(int(painted.get(slot,0))>0,slot)
	for i in actor.mesh.get_surface_count():
		if actor.mesh.surface_get_name(i)=="Wear_Peitoral":
			assert(actor.mesh.surface_get_material(i).albedo_texture!=null)
			assert(actor.mesh.surface_get_material(i).normal_texture!=null)
	assert(attachments.get_child_count()==3)
	for child in attachments.get_children():
		assert(child is BoneAttachment3D and child.get_child_count()==1)
	var previous_mesh:=actor.mesh
	items.erase("Ombreiras")
	Visual.apply(model,items,"Placas","humano")
	assert(not is_instance_valid(active.Ombreiras.get_parent()))
	assert(actor.mesh==previous_mesh)
	var previous_count:=holder.get_child_count()
	items["Calças"]["rarity"]=4
	Visual.apply(model,items,"Placas","humano")
	assert(holder.get_child_count()==previous_count and actor.mesh!=previous_mesh)
	Visual.apply(model,{},"Placas","humano")
	assert(holder.get_child_count()==0 and attachments.get_child_count()==0)
	assert(actor.mesh==original_mesh)
	# Horns and hooves must stay uncovered on the minotaur.
	Visual.apply(model,items,"Placas","minotauro")
	for child in holder.get_children():
		if child.get_meta("slot")=="Capacete":assert(child.has_meta("horn_clearance"))
	for key in ["sword_A","hammer_A","axe_A","shield_A","staff_A","bow_A_withString","dagger_A","wand_A"]:
		var weapon:=Forge.create(key,3)
		assert(weapon.get_child_count()>0)
		for child in weapon.get_children():
			assert(child is MeshInstance3D and child.mesh!=null and child.material_override!=null)
		weapon.free()
	print("REALISTIC_EQUIPMENT_OK")
	model.free()
	quit()
