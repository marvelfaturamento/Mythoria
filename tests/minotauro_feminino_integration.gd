extends SceneTree
## Requires the existing Corvino and elf animation libraries.
const Model=preload("res://scripts/characters/character_model.gd")
const DB=preload("res://scripts/race_db.gd")
const Visual=preload("res://scripts/characters/equipment_visuals.gd")
func _initialize()->void:call_deferred("run")
func run()->void:
	assert(DB.model_exists("minotauro","F"))
	var model:=Model.new()
	root.add_child(model)
	assert(model.setup("minotauro","F"))
	assert(model.uses_custom_art and model.uses_shared_gait)
	assert(model.skeleton.get_bone_count()==55)
	assert(model.model_height>1.98 and model.model_height<2.02)
	assert(model.skeleton.find_bone("LeftShoulder")>=0)
	assert(model.skeleton.find_bone("RightHandIndex3")>=0)
	assert(model.skeleton.find_bone("LeftToes")>=0)
	# Source clips remain in the default library; gameplay is transferred
	# from the same reference as the other playable female characters.
	assert(model.anim.has_animation_library(""))
	assert(model.anim.get_animation_library("").get_animation_list().size()>=8)
	for clip in [&"Idle",&"Walk",&"Run",&"Jump",&"Fall",&"Land",&"Backpedal",&"StrafeLeft",&"StrafeRight",&"Attack_Punch",&"Cast_Spell"]:
		assert(model.has_clip(clip))
		model.play(clip,0.0)
		model.anim.advance(0.12)
		model.skeleton.force_update_all_bone_transforms()
		for b in model.skeleton.get_bone_count():assert(model.skeleton.get_bone_global_pose(b).origin.is_finite())
		print("MINOTAURA ",clip," OK")
	var items:Dictionary={}
	for slot in ["Peitoral","Calças","Ombreiras","Botas","Capacete","Luvas"]:
		items[slot]={"name":slot,"kind":"equip","rarity":2,"class":0,"slot":slot}
	Visual.apply(model,items,"Placas","minotauro")
	var holder:=model.model_mesh.get_node("EquippedArmor")
	var equipped:Dictionary={}
	for piece in holder.get_children():equipped[piece.get_meta("slot","")]=piece
	assert(equipped.has("Ombreiras") and equipped.has("Botas"))
	assert(model.model_mesh.get_meta("hidden_head_triangles",0)==0)
	print("MINOTAURA OK, height ",model.model_height,", bones ",model.skeleton.get_bone_count(),", shared gait ",model.uses_shared_gait)
	model.free()
	quit()
