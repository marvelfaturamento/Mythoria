extends SceneTree
const Visual=preload("res://scripts/characters/equipment_visuals.gd")
const Armor=preload("res://scripts/characters/stuffin3d_armor.gd")
class TestModel extends Node3D:
	var skeleton:Skeleton3D
	var model_mesh:MeshInstance3D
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
	model.skeleton=scene.find_children("*","Skeleton3D",true,false)[0]
	for child in scene.find_children("*","MeshInstance3D",true,false):
		if child.skin:
			model.model_mesh=child
			break
	assert(model.model_mesh!=null)
	var items:Dictionary={}
	for slot in ["Calças","Ombreiras","Peitoral","Botas","Luvas","Cinto","Munhequeiras","Capacete"]:items[slot]={"name":slot,"kind":"equip","rarity":4,"class":0}
	var time:=Time.get_ticks_msec()
	Visual.apply(model,items,"Placas","minotauro")
	var holder:=model.model_mesh.get_node("EquippedArmor")
	var active:Dictionary={}
	for child in holder.get_children():
		active[child.get_meta("slot")]=child
		print("SLOT ",child.get_meta("slot")," ",child.get_meta("stuffin3d_asset","fallback")," ",child.mesh.get_aabb())
		assert(child.skin==model.model_mesh.skin)
		assert(child.get_node(child.skeleton)==model.skeleton)
		for s in child.mesh.get_surface_count():
			var arr:Array=child.mesh.surface_get_arrays(s)
			assert(arr[Mesh.ARRAY_VERTEX].size()>0)
			assert(arr[Mesh.ARRAY_BONES].size()==arr[Mesh.ARRAY_VERTEX].size()*8)
			assert(child.mesh.surface_get_material(s).albedo_texture!=null)
	for slot in ["Calças","Ombreiras","Peitoral","Botas","Luvas","Cinto","Munhequeiras"]:
		assert(active.has(slot),slot)
		assert(active[slot].has_meta("stuffin3d_asset"),"Fallback "+slot)
	assert(not active.has("Capacete"))
	print("FIT_MS ",Time.get_ticks_msec()-time)
	items.erase("Ombreiras")
	Visual.apply(model,items,"Placas","minotauro")
	assert(active.Ombreiras.get_parent()==null)
	assert(active.Peitoral.get_parent()==holder)
	Visual.apply(model,{},"Placas","minotauro")
	assert(holder.get_child_count()==0)
	print("STUFFIN3D_REAL_TAUREN_OK")
	model.free()
	quit()
