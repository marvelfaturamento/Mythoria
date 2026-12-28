extends Node
## One offscreen studio, one item per frame; a texture is updated in place.
## No synchronous GPU readback or model recreation inside the inventory loop.
const Armor=preload("res://scripts/characters/stuffin3d_armor.gd")
const Visual=preload("res://scripts/characters/equipment_visuals.gd")
const Catalog=preload("res://scripts/characters/item_catalog.gd")
var queue:Array[Dictionary]=[]
var busy:=false
var viewport:SubViewport
var stage:Node3D
var camera:Camera3D

func _ready()->void:
	viewport=SubViewport.new()
	viewport.size=Vector2i(96,96)
	viewport.world_3d=World3D.new()
	viewport.transparent_bg=true
	viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	viewport.msaa_3d=Viewport.MSAA_2X
	add_child(viewport)
	stage=Node3D.new();viewport.add_child(stage)
	camera=Camera3D.new();camera.projection=Camera3D.PROJECTION_ORTHOGONAL;camera.current=true;viewport.add_child(camera)
	var env:=WorldEnvironment.new()
	env.environment=Environment.new()
	env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color=Color("c3d5f1")
	env.environment.ambient_light_energy=0.65
	viewport.add_child(env)
	for spec in [[Vector3(-35,-35,0),1.9,Color("ffe2bc")],[Vector3(-15,145,0),1.2,Color("b9d4ff")]]:
		var light:=DirectionalLight3D.new()
		light.rotation_degrees=spec[0];light.light_energy=spec[1];light.light_color=spec[2]
		viewport.add_child(light)

func enqueue(item:Dictionary,texture:ImageTexture)->void:
	if DisplayServer.get_name()=="headless":return
	queue.append({"item":item.duplicate(true),"texture":texture})
	if not busy:
		busy=true
		call_deferred("work")

func work()->void:
	while not queue.is_empty() and is_inside_tree():
		await get_tree().process_frame
		var task:Dictionary=queue.pop_front()
		var item:Dictionary=task.item
		var slot:=str(item.get("slot",""))
		var object:Node3D
		if Catalog.is_weapon(slot):
			object=Visual.weapon_model(Catalog.weapon_key(item),int(item.get("rarity",1)),item)
		elif item.get("model_source","")=="Seahill":
			var key:=Visual.Sea.selection(str(item.get("portrait_race","humano")),slot,item,Catalog.style(item))
			object=Visual.Sea.display_mesh(key,slot)
		elif Catalog.style(item)=="Placas":
			var key:=Armor.source_key(slot,item,"humano","Placas")
			object=Armor.display_mesh(key,slot)
		if not object:continue
		stage.add_child(object)
		# Fit the exact rendered asset, including its transformed child meshes.
		var meshes:=object.find_children("*","MeshInstance3D",true,false)
		if object is MeshInstance3D:meshes.push_front(object)
		var bounds:=AABB();var found:=false
		for n in meshes:
			var mesh:=n as MeshInstance3D
			if not mesh.mesh:continue
			var box:AABB=mesh.global_transform*mesh.mesh.get_aabb()
			bounds=bounds.merge(box) if found else box;found=true
		if not found:object.free();continue
		var center:=bounds.get_center()
		var extent:=maxf(0.01,bounds.size.length())
		var direction:=Vector3(0.20,0.10,1).normalized()
		camera.position=center+direction*extent*2.4
		camera.look_at(center)
		camera.size=extent*1.14
		viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		if not is_inside_tree():return
		var img:=viewport.get_texture().get_image()
		if img and not img.is_empty():task.texture.set_image(img)
		object.free()
	busy=false
