extends SceneTree
const Visual=preload("res://scripts/characters/equipment_visuals.gd")
const PanelUI=preload("res://scripts/ui/equipment_panel.gd")
const Mock=preload("res://tests/item_catalog_ui.gd")
const Armor=preload("res://scripts/characters/stuffin3d_armor.gd")
class TestModel extends Node3D:
	var skeleton:Skeleton3D
	var model_mesh:MeshInstance3D
	var _scene:Node3D
	var model_height:=1.8
	var base_scene_y:=0.0
func _initialize():call_deferred("run")
func run():
	var doc:=GLTFDocument.new()
	var state:=GLTFState.new()
	var args:=OS.get_cmdline_user_args()
	var path:="res://assets/characters/minotauro/minotauro_M_rigged.glb" if args.is_empty() else args[0]
	assert(doc.append_from_file(path,state)==OK,"Missing Tauren fixture")
	var scene:=doc.generate_scene(state)
	var model:=TestModel.new()
	root.add_child(model)
	model.add_child(scene)
	model._scene=scene
	model.skeleton=scene.find_children("*","Skeleton3D",true,false)[0]
	for child in scene.find_children("*","MeshInstance3D",true,false):
		if child.skin:
			model.model_mesh=child
			break
	assert(model.model_mesh!=null)
	var items:Dictionary={}
	for slot in ["Calças","Ombreiras","Peitoral","Botas","Luvas","Cinto","Munhequeiras","Capacete"]:items[slot]={"name":slot,"kind":"equip","rarity":4,"class":0}
	items["Arma principal"]={"name":"Martelo de ferro","kind":"equip","slot":"Arma principal","rarity":3,"class":1}
	items["Arma secundária"]={"name":"Escudo","kind":"equip","slot":"Arma secundária","rarity":3,"class":1}
	items["Capa"]={"name":"Capa","kind":"equip","slot":"Capa","rarity":3,"class":1}
	if "--mixed" in args:
		var rarities:Dictionary={"Calças":4,"Ombreiras":4,"Peitoral":2,"Botas":1,"Luvas":2,"Cinto":3,"Munhequeiras":3,"Capacete":2}
		for slot in rarities:items[slot].rarity=rarities[slot]
	var original_mesh:=model.model_mesh.mesh
	var time:=Time.get_ticks_msec()
	Visual.apply(model,items,"Placas","minotauro")
	var holder:=model.model_mesh.get_node("EquippedArmor")
	var active:Dictionary={}
	for child in holder.get_children():
		active[child.get_meta("slot")]=child
		print("SLOT ",child.get_meta("slot")," ",child.get_meta("stuffin3d_asset","fallback")," ",child.mesh.get_aabb())
		if child.get_meta("dynamic_cape",false):
			assert(child.mesh.get_surface_count()>0)
			continue
		assert(child.skin==model.model_mesh.skin)
		assert(child.get_node(child.skeleton)==model.skeleton)
		for s in child.mesh.get_surface_count():
			var arr:Array=child.mesh.surface_get_arrays(s)
			assert(arr[Mesh.ARRAY_VERTEX].size()>0)
			assert(arr[Mesh.ARRAY_BONES].size()==arr[Mesh.ARRAY_VERTEX].size()*4)
			var indices:PackedInt32Array=arr[Mesh.ARRAY_BONES]
			var weights:PackedFloat32Array=arr[Mesh.ARRAY_WEIGHTS]
			for i in range(0,indices.size(),4):
				assert(indices[i]==indices[0])
				assert(is_equal_approx(weights[i],1.0))
			assert(child.mesh.surface_get_material(s).albedo_texture!=null)
	for slot in ["Calças","Ombreiras","Peitoral","Botas","Luvas","Cinto","Munhequeiras","Capacete"]:
		assert(active.has(slot),slot)
		assert(active[slot].has_meta("stuffin3d_asset"),"Fallback "+slot)
	assert(active.has("Capacete") and active.Capacete.has_meta("horn_clearance"))
	for slot in ["Peitoral","Calças"]:
		var liner:MeshInstance3D=active[slot].get_node("FlexibleLining")
		assert(liner.skin==model.model_mesh.skin)
		assert(liner.get_node(liner.skeleton)==model.skeleton)
		assert(liner.mesh.get_surface_count()>0)
	print("FIT_MS ",Time.get_ticks_msec()-time," hidden triangles ",model.model_mesh.get_meta("equipment_hidden_triangles",0))
	assert(model.model_mesh.get_meta("equipment_hidden_triangles",0)>0)
	var cape=active.Capa
	assert(not cape.obstacles.is_empty())
	var first_cape:PackedVector3Array=cape.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	cape._rebuild(0.1)
	var second_cape:PackedVector3Array=cape.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	assert(first_cape.size()==second_cape.size() and first_cape!=second_cape)
	var weapons:=model.skeleton.get_node("EquippedAttachments")
	assert(weapons.get_child_count()==2)
	for attachment in weapons.get_children():
		assert(attachment.get_child_count()==1)
		assert(attachment.get_meta("weapon_key") in ["hammer_A","shield_A"])
		var expected:="LeftLowerArm" if attachment.get_meta("weapon_key")=="shield_A" else "RightHand"
		assert(attachment.bone_name==expected)
		assert(attachment.get_node(attachment.external_skeleton)==model.skeleton)
		assert(attachment.get_child(0).position.length()<0.35)
	# The cape must be rebuilt against the armor in actual posed motion.
	var anims:=scene.find_children("*","AnimationPlayer",true,false)
	if not anims.is_empty() and anims[0].has_animation("Jog"):
		anims[0].play("Jog")
		anims[0].seek(0.23,true)
		model.skeleton.force_update_all_bone_transforms()
		cape._rebuild(0.1)
		assert(cape.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]!=second_cape)
		anims[0].stop()
	var game:=Mock.MockGame.new()
	root.add_child(game)
	game.hero=model
	game.equipped_items=items
	var panel:=PanelUI.new()
	root.add_child(panel)
	panel.setup(game)
	assert(panel.display_root.get_child_count()==1)
	var copied_rigs:=panel.display_root.find_children("*","Skeleton3D",true,false)
	assert(copied_rigs.size()>0 and copied_rigs[0]!=model.skeleton)
	assert(panel.display_root.find_children("Stuffin3D_*","MeshInstance3D",true,false).size()>=7)
	panel.free();game.free()
	items.erase("Ombreiras")
	Visual.apply(model,items,"Placas","minotauro")
	assert(active.Ombreiras.get_parent()==null)
	assert(active.Peitoral.get_parent()==holder)
	Visual.apply(model,{},"Placas","minotauro")
	assert(holder.get_child_count()==0)
	assert(model.model_mesh.mesh==original_mesh)
	print("STUFFIN3D_REAL_TAUREN_OK")
	model.free()
	quit()
