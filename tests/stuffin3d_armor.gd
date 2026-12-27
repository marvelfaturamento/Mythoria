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
	var tail:SkeletonModifier3D
	if "--tail" in args:
		tail=preload("res://scripts/characters/tail_rig.gd").install(model.skeleton,model.model_mesh)
		assert(tail and tail.tail_bones.size()>=2)
		assert(int(model.model_mesh.get_meta("tail_distal_vertices",0))>0)
		assert(int(model.model_mesh.get_meta("tail_distal_legacy_weights",-1))==0)
	var original_mesh:=model.model_mesh.mesh
	var race:="kitsune" if "--fox" in args else "minotauro"
	var time:=Time.get_ticks_msec()
	Visual.apply(model,items,"Placas",race)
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
				if not child.get_meta("flexible_panel",false):assert(indices[i]==indices[0])
				if child.get_meta("slot","")=="Luvas" or child.get_meta("flexible_panel",false):
					assert(absf(weights[i]+weights[i+1]+weights[i+2]+weights[i+3]-1.0)<0.002)
				else:assert(is_equal_approx(weights[i],1.0))
			assert(child.mesh.surface_get_material(s).albedo_texture!=null)
	for slot in ["Ombreiras","Botas","Luvas","Cinto","Munhequeiras","Capacete"]:
		assert(active.has(slot),slot)
		assert(active[slot].has_meta("stuffin3d_asset") or active[slot].has_meta("anatomical_fitting"),"Fallback "+slot)
	assert(active.Capacete.has_meta("horn_clearance"))
	assert(not active.has("Calças"),"No rigid waistband")
	assert(not active.has("Peitoral"),"Shirts and ordinary chest garments must follow the body skin")
	if race=="kitsune":assert(active.Capacete.get_meta("flexible_panel",false),"Helmet neck guard")
	var worn:Dictionary=model.model_mesh.get_meta("skin_wear_faces",{})
	for slot in ["Peitoral","Calças","Luvas"]:assert(int(worn.get(slot,0))>0,slot)
	assert(not worn.has("Botas"))
	assert(worn.has("Cinto"))
	if race=="kitsune":assert(active.Capacete.get_meta("stuffin3d_asset","")=="knight-great-helm")
	assert((model.model_mesh.get_meta("hidden_head_triangles",0)>0)==(race=="kitsune"))
	if race=="kitsune":
		var palm:=Visual.Grip.palm(model.skeleton,"Right")
		assert(not palm.is_empty(),"Fox fingers must map to grip")
		var grip:=model.skeleton.get_node("EquipmentGrip")
		assert(grip.grip_sides.has("Right"))
		var thumb:int=palm.fingers.Thumb1
		var distances:Dictionary={}
		for f in ["Index","Middle","Ring","Pinky","Thumb"]:
			distances[f]=model.skeleton.get_bone_global_pose(palm.fingers[f+"3"]).origin.distance_to(palm.center)
		grip._process_modification()
		model.skeleton.force_update_all_bone_transforms()
		for f in distances:
			assert(model.skeleton.get_bone_global_pose(palm.fingers[f+"3"]).origin.distance_to(palm.center)<distances[f]*0.8,"Finger must close toward handle: "+f)
		assert(model.skeleton.get_bone_pose_rotation(thumb).angle_to(model.skeleton.get_bone_rest(thumb).basis.get_rotation_quaternion())>0.05)
		model.skeleton.reset_bone_pose(thumb)
		if tail:
			var tips:Array[Vector3]=[]
			var sample:=func():tips.append(model.skeleton.get_bone_global_pose(tail.tail_bones[-1]).origin)
			tail.modification_processed.connect(sample)
			for frame in 25:await process_frame
			tail.modification_processed.disconnect(sample)
			assert(tips.size()>1 and tips[0].distance_to(tips[-1])>0.0001)
			print("TAIL_EQUIPPED_OK ",tips[0].distance_to(tips[-1]))
	var total:=0
	var triangles:=0
	for i in original_mesh.get_surface_count():triangles+=triangle_count(original_mesh,i)
	for i in model.model_mesh.mesh.get_surface_count():total+=triangle_count(model.model_mesh.mesh,i)
	assert(total+int(model.model_mesh.get_meta("hidden_head_triangles",0))==triangles,"Only helmet may hide head triangles")
	assert(model.model_mesh.mesh.get_blend_shape_count()==original_mesh.get_blend_shape_count())
	print("FIT_MS ",Time.get_ticks_msec()-time," painted ",worn," triangles ",total)
	var cape=active.Capa
	assert(not cape.obstacles.is_empty() and cape.anchor_ready)
	model.skeleton.force_update_all_bone_transforms()
	cape._rebuild(0.0)
	var first_cape:PackedVector3Array=cape.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	cape._rebuild(0.1)
	var second_cape:PackedVector3Array=cape.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	assert(first_cape.size()==second_cape.size())
	for k in first_cape.size():assert(first_cape[k].is_equal_approx(second_cape[k]),"Cape at rest must not wave by itself")
	model.position.x+=0.20
	cape._rebuild(0.1)
	var moving_cape:PackedVector3Array=cape.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	assert(moving_cape!=second_cape,"Cape must react to character travel")
	model.position.x-=0.20
	var uv:PackedVector2Array=cape.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]
	for k in uv.size():
		if uv[k].y<0.18:assert(first_cape[k].is_equal_approx(moving_cape[k]),"fixed upper cape")
		assert(is_equal_approx(first_cape[k].y,moving_cape[k].y),"No vertical movement in rest space")
	# All cape vertices are GPU-skinned to the chest, not rebuilt in posed space.
	var cape_arrays:Array=cape.mesh.surface_get_arrays(0)
	assert(cape.skin==model.model_mesh.skin and cape.get_node(cape.skeleton)==model.skeleton)
	for k in range(0,cape_arrays[Mesh.ARRAY_BONES].size(),4):
		assert(cape_arrays[Mesh.ARRAY_BONES][k]==cape.bind_index)
		assert(is_equal_approx(cape_arrays[Mesh.ARRAY_WEIGHTS][k],1.0))
	# Going straight up and down never creates independent jumps in the cloth.
	cape.flow=0.0;cape.sway=0.0;cape._rebuild(0.0)
	var settled:PackedVector3Array=cape.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for frame in 12:
		model.position.y+=0.05 if frame%2==0 else -0.05
		cape._rebuild(1.0/60.0)
		assert(cape.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]==settled)
	# A torso rotation moves the pinned fabric with the skeleton without
	# modifying its bind-space vertices.
	var rest_rot:=model.skeleton.get_bone_pose_rotation(cape.chest)
	model.skeleton.set_bone_pose_rotation(cape.chest,rest_rot*Quaternion(Vector3.RIGHT,0.2))
	model.skeleton.force_update_all_bone_transforms()
	cape._rebuild(0.1)
	assert(cape.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]==settled)
	model.skeleton.set_bone_pose_rotation(cape.chest,rest_rot)
	model.skeleton.force_update_all_bone_transforms()
	print("CAPE_FIXED_OK ",race)
	var weapons:=model.skeleton.get_node("EquippedAttachments")
	assert(weapons.get_child_count()==2)
	for attachment in weapons.get_children():
		assert(attachment.get_child_count()==1)
		assert(attachment.get_meta("weapon_key") in ["hammer_A","shield_bastion"])
		var expected:="LeftLowerArm" if str(attachment.get_meta("weapon_key")).begins_with("shield") else "RightHand"
		assert(Visual.Shared.source_bone(attachment.bone_name,model.skeleton)==expected)
		assert(attachment.get_node(attachment.external_skeleton)==model.skeleton)
		assert(attachment.get_child(0).position.length()<0.35)
	# The cape must be rebuilt against the armor in actual posed motion.
	var anims:=scene.find_children("*","AnimationPlayer",true,false)
	if not anims.is_empty() and anims[0].has_animation("Jog"):
		anims[0].play("Jog")
		anims[0].seek(0.23,true)
		model.skeleton.force_update_all_bone_transforms()
		cape._rebuild(0.1)
		assert(cape.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]==settled)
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
	assert(panel.display_root.find_children("Fitted_*","MeshInstance3D",true,false).size()>=2)
	panel.free();game.free()
	items.erase("Ombreiras")
	Visual.apply(model,items,"Placas",race)
	assert(active.Ombreiras.get_parent()==null)
	assert(model.model_mesh.get_meta("skin_wear_faces").has("Peitoral"))
	Visual.apply(model,{},"Placas",race)
	assert(holder.get_child_count()==0)
	assert(model.model_mesh.mesh==original_mesh)
	# A cloth chest is painted on the torso, with a separate flared hem.
	var robe_item:Dictionary={"name":"Veste arcana","kind":"equip","rarity":3,"class":2}
	Visual.apply(model,{"Peitoral":robe_item,"Calças":robe_item},"Tecido",race)
	assert(holder.get_child_count()==1 and holder.get_node_or_null("TrouserWaist")==null)
	assert(model.model_mesh.get_meta("skin_wear_faces").has("Cinto"))
	assert(holder.get_children().any(func(n):return n.get_meta("robe_hem",false)))
	assert(model.model_mesh.get_meta("skin_wear_faces").has("Peitoral"))
	Visual.apply(model,{},"Tecido",race)
	assert(model.model_mesh.mesh==original_mesh)
	# Sleeves use the same chest item and skin, with distinct coverage;
	# unequipping the chest must leave no collar from jewelry.
	var chest_item:Dictionary={"name":"Peitoral de teste","kind":"equip","rarity":2,"class":0,"slot":"Peitoral","sleeve":"short"}
	var neck_item:Dictionary={"name":"Colar","kind":"equip","rarity":2,"class":0,"slot":"Colar"}
	var partial:Dictionary={"Peitoral":chest_item,"Colar":neck_item,"Amuleto 1":neck_item}
	Visual.apply(model,partial,"Placas",race)
	var short_count:int=model.model_mesh.get_meta("skin_wear_faces").get("Peitoral",0)
	assert(short_count>0)
	chest_item.sleeve="long"
	Visual.apply(model,partial,"Placas",race)
	var long_count:int=model.model_mesh.get_meta("skin_wear_faces").get("Peitoral",0)
	assert(long_count>short_count,"Long sleeves must cover the forearms")
	partial.erase("Peitoral")
	Visual.apply(model,partial,"Placas",race)
	assert(holder.get_child_count()==0,"Jewelry must not create a copy of the neck")
	assert(model.model_mesh.mesh==original_mesh,"No painted neck or chest remains")
	print("SLEEVES_OK ",race," short=",short_count," long=",long_count)
	var shirt_item:Dictionary={"name":"Camisa de teste","kind":"equip","slot":"Camisa","rarity":2,"sleeve":"short"}
	var pants_item:Dictionary={"name":"Calça de teste","kind":"equip","slot":"Calças","rarity":2}
	Visual.apply(model,{"Camisa":shirt_item,"Calças":pants_item},"Couro",race)
	assert(holder.get_child_count()==0,"No rigid shirt or waistband")
	var painted:Dictionary=model.model_mesh.get_meta("skin_wear_faces",{})
	assert(painted.get("Camisa",0)>0 and painted.get("Calças",0)>0 and painted.get("Cinto",0)>0)
	assert(model.model_mesh.skin!=null)
	print("FLEXIBLE_GARMENTS_OK ",race)
	Visual.apply(model,{},"Placas",race)
	print("REAL_ARMOR_OK ",race)
	model.free()
	quit()

func triangle_count(mesh:Mesh,s:int)->int:
	var arr:Array=mesh.surface_get_arrays(s)
	return int((arr[Mesh.ARRAY_INDEX].size() if arr[Mesh.ARRAY_INDEX]!=null else arr[Mesh.ARRAY_VERTEX].size())/3)
