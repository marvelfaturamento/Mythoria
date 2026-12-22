extends SceneTree
func _initialize(): call_deferred("run")
func mouse_click(game,point: Vector2,button: MouseButton):
	var event:=InputEventMouseButton.new()
	event.position=point
	event.button_index=button
	event.pressed=true
	game._input(event)
	event=event.duplicate()
	event.pressed=false
	game._input(event)
func run():
	# Minimal live 3D fixture exercises the actual game input and HUD without loading distant terrain or art.
	var game: Variant=Node3D.new()
	root.add_child(game)
	game.set_script(load("res://vale.gd"))
	game.set_process(false)
	game.menu=false
	game.inventory_save_path=""
	game.hero=load("res://scripts/characters/character_model.gd").new()
	game.add_child(game.hero)
	game.hero.set_process(false)
	game.add_child(game.cam)
	game.cam.current=true
	game.add_child(game.ui)
	game.notice=Label.new()
	game.ui.add_child(game.notice)
	game.target_frame=load("res://scripts/ui/unit_frame.gd").new()
	game.ui.add_child(game.target_frame)
	game.target_frame.setup(game.get_world_3d(),false)
	game.target_frame.position=Vector2(509,18)
	game.target_frame.hide()
	var origin:=Vector3.ZERO
	for i in range(2):
		var node:=Node3D.new()
		game.add_child(node)
		var label:=Label3D.new()
		node.add_child(label)
		node.position=Vector3(-2.0+4.0*i,0,0)
		game.mobs.append({"node":node,"label":label,"hp":60,"big":false,"display_name":"Mob "+str(i)})
	var a:Dictionary=game.mobs[0]
	var b:Dictionary=game.mobs[1]
	var friendly:=Node3D.new()
	game.add_child(friendly)
	friendly.position=Vector3(30,0,0)
	game.interaction_npcs.append({"node":friendly,"station":friendly,"kind":"forge"})
	game.hero.position=origin+Vector3(0,0,7)
	await physics_frame
	game.cam.position=origin+Vector3(0,3,9)
	game.cam.look_at(origin+Vector3.UP)
	var pa:Vector2=game.cam.unproject_position(a.node.global_position+Vector3.UP)
	var pb:Vector2=game.cam.unproject_position(b.node.global_position+Vector3.UP)
	assert(game.pointer_action(pa).get("entry")==a)
	mouse_click(game,pa,MOUSE_BUTTON_RIGHT)
	assert(game.selected_target==a and game.target_frame.visible and game.selection_ring.visible)
	mouse_click(game,pb,MOUSE_BUTTON_RIGHT)
	assert(game.selected_target==b and game.combat_target==b and game.portrait_target==b.node)
	game.damage(b,99999,false)
	assert(game.selected_target==null and not game.target_frame.visible and not game.selection_ring.visible)
	mouse_click(game,pa,MOUSE_BUTTON_LEFT)
	assert(game.selected_target==a and game.combat_target==null)
	var npc:Dictionary=game.interaction_npcs[0]
	npc.node.global_position=origin+Vector3(2,0,0)
	b.node.position=origin+Vector3(0,0,90)
	var pn:Vector2=game.cam.unproject_position(npc.node.global_position+Vector3.UP)
	mouse_click(game,pn,MOUSE_BUTTON_LEFT)
	assert(game.selected_npc.get("node")==npc.node and game.selected_target==null)
	assert(game.target_frame.visible and game.target_frame.heading.text==game.npc_title(npc))
	assert(game.selection_ring.visible and game.selection_material.albedo_color==Color("65e5a1"))
	mouse_click(game,pa,MOUSE_BUTTON_RIGHT)
	mouse_click(game,pn,MOUSE_BUTTON_RIGHT)
	assert(game.selected_npc.get("node")==npc.node and game.combat_target==null)
	mouse_click(game,pa,MOUSE_BUTTON_RIGHT)
	assert(game.selected_target==a and game.selected_npc.is_empty())
	assert(game.target_frame.life.visible)
	game.clear_selection()
	assert(not game.target_frame.visible and not game.selection_ring.visible)
	var icons=load("res://scripts/ui/world_icons.gd")
	for kind in ["pouch","flower"]:
		var img:Image=icons.icon(kind,true).get_image()
		assert(img.get_pixel(2,2).a>0.5 and img.get_pixel(2,12).a<0.1)
	print("TARGET_SELECTION_OK")
	game.sun.free()
	game.rain.free()
	game.free()
	quit()
