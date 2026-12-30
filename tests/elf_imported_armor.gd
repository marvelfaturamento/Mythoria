extends SceneTree
## Integration test using the actual elf rig and the installed Stuffin3D library.
## godot --headless --path . --script tests/elf_imported_armor.gd
const Visual=preload("res://scripts/characters/equipment_visuals.gd")
const ElfRig=preload("res://scripts/characters/elf_rig.gd")
class Hero extends Node3D:
	var skeleton:Skeleton3D
	var model_mesh:MeshInstance3D
	var elf_profile:=true
func _initialize():call_deferred("run")
func run():
	var doc:=GLTFDocument.new()
	var state:=GLTFState.new()
	assert(doc.append_from_file("res://assets/characters/elfa_noturna/elfa_noturna_F_rigged.glb",state)==OK)
	var model:=Hero.new()
	root.add_child(model)
	var scene:=doc.generate_scene(state)
	model.add_child(scene)
	model.skeleton=scene.find_children("*","Skeleton3D",true,false)[0]
	model.model_mesh=scene.find_children("*","MeshInstance3D",true,false)[0]
	assert(ElfRig.install(model.skeleton,model.model_mesh))
	var rig:=model.skeleton
	var actor:=model.model_mesh
	assert(rig.get_bone_count()==52)
	for side in ["Left","Right"]:
		for pair in [["UpperArm","Shoulder"],["LowerArm","UpperArm"],["Hand","LowerArm"],["LowerLeg","UpperLeg"]]:
			var b:=Visual.bone(rig,side+pair[0])
			assert(b>=0 and rig.get_bone_parent(b)==Visual.bone(rig,side+pair[1]))
	print("RIG ",rig.get_bone_count())
	for name in ["LeftShoulder","LeftUpperArm","LeftLowerArm","LeftHand","LeftUpperLeg","LeftLowerLeg","Head"]:
		print(name," ",Visual.at(rig,name,Vector3.ZERO))
	var items:Dictionary={}
	for slot in ["Ombreiras","Calças","Peitoral","Cinto","Luvas","Munhequeiras","Botas","Capacete"]:
		var key:String={"Luvas":"knight-gauntlets","Munhequeiras":"knight-gauntlets","Botas":"steel-greaves","Capacete":"dwarven-helmet-hammered"}.get(slot,"knight-breastplate-legendary")
		items[slot]={"name":slot,"kind":"equip","rarity":3,"class":0,"slot":slot,"model_source":"Stuffin3D","model_asset":key}
	Visual.apply(model,items,"Placas","elfa_noturna")
	var holder:=actor.get_node("EquippedArmor")
	for piece in holder.get_children():
		print("SLOT ",piece.get_meta("slot")," ",piece.mesh.get_aabb()," ",piece.get_meta("anatomical_plate",false))
		for n in piece.find_children("*","MeshInstance3D",true,false):
			if n.skin:
				print("LAYER ",n.name," ",n.mesh.get_aabb()," ",n.get_meta("armor_anchor_groups",[]))
	for slot in ["Ombreiras","Calças","Peitoral","Cinto","Luvas","Munhequeiras"]:
		var piece:Node
		for n in holder.get_children():
			if n.get_meta("slot","")==slot:piece=n
		assert(piece!=null)
		var layer:Node=piece if slot not in ["Calças","Peitoral"] else piece.get_child(0)
		assert(layer.get_meta("anatomical_plate",false))
		for i in layer.mesh.get_surface_count():
			var arrays:Array=layer.mesh.surface_get_arrays(i)
			var ids:PackedInt32Array=arrays[Mesh.ARRAY_BONES]
			var joint:=actor.skin.get_bind_bone(ids[0])
			if joint<0:joint=rig.find_bone(actor.skin.get_bind_name(ids[0]))
			assert(joint>=0)
			var name:=rig.get_bone_name(joint)
			if slot=="Ombreiras":assert(name.ends_with("Shoulder"))
			if slot=="Calças":assert(name.ends_with("UpperLeg") or name.ends_with("LowerLeg"))
			if slot=="Luvas":assert(name.ends_with("Hand"))
	print("REAL ELF EQUIPMENT OK")
	quit()
