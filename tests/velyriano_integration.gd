extends SceneTree
## Run with the existing Corvino and elf animation assets installed.
const Model=preload("res://scripts/characters/character_model.gd")
const DB=preload("res://scripts/race_db.gd")
const Visual=preload("res://scripts/characters/equipment_visuals.gd")
func _initialize()->void:call_deferred("run")
func run()->void:
	var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(DB.DATA_PATH))
	assert("velyriano" in data.order)
	assert(DB.model_exists("velyriano","F"))
	var model:=Model.new()
	root.add_child(model)
	assert(model.setup("velyriano","F"))
	assert(model.uses_custom_art and model.uses_shared_gait)
	assert(model.skeleton.get_bone_count()==23)
	assert(model.skeleton.get_node_or_null("AxillaCorrective")!=null)
	assert(model.model_mesh.find_blend_shape_by_name(&"Axila_E")>=0)
	assert(model.model_mesh.find_blend_shape_by_name(&"Axila_D")>=0)
	assert(model.model_height>1.80 and model.model_height<1.84)
	assert(model.skeleton.find_bone("LeftShoulder")>=0)
	assert(model.skeleton.find_bone("RightToes")>=0)
	for clip in [&"Idle",&"Walk",&"Run",&"Jump",&"Fall",&"Land",&"Backpedal",&"StrafeLeft",&"StrafeRight",&"Attack_Punch",&"Cast_Spell"]:
		assert(model.has_clip(clip))
		model.play(clip,0.0)
		model.anim.advance(0.12)
		model.skeleton.force_update_all_bone_transforms()
		for b in model.skeleton.get_bone_count():assert(model.skeleton.get_bone_global_pose(b).origin.is_finite())
		print("CLIP ",clip," OK")
	assert(Visual.Stuffin.source_key("Capacete",{},"velyriano","Placas").is_empty())
	assert(Visual.Sea.selection("velyriano","Botas",{},"Placas").is_empty())
	var items:Dictionary={}
	for slot in ["Peitoral","Calças","Ombreiras","Botas","Capacete"]:
		items[slot]={"name":slot,"kind":"equip","rarity":2,"class":0,"slot":slot}
	Visual.apply(model,items,"Placas","velyriano")
	var holder:=model.model_mesh.get_node("EquippedArmor")
	var equipped:Dictionary={}
	for piece in holder.get_children():equipped[piece.get_meta("slot","")]=piece
	assert(equipped.has("Ombreiras") and equipped.has("Botas"))
	assert(not equipped.has("Capacete"))
	assert(model.model_mesh.get_meta("hidden_head_triangles",0)==0)
	assert(model.model_mesh.find_blend_shape_by_name(&"Axila_E")>=0)
	assert(model.model_mesh.find_blend_shape_by_name(&"Axila_D")>=0)
	print("VELYRIANO OK, height ",model.model_height, ", bones ", model.skeleton.get_bone_count(),", shared gait ",model.uses_shared_gait)
	model.free()
	quit()
