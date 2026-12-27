extends Panel
const Icons=preload("res://scripts/ui/item_icons.gd")
const LEFT:=["Capacete","Colar","Ombreiras","Capa","Peitoral","Camisa","Munhequeiras","Tabardo"]
const RIGHT:=["Luvas","Cinto","Calças","Botas","Anel 1","Anel 2","Amuleto 1","Amuleto 2"]
const WEAPONS:=["Arma principal","Arma secundária","Arma à distância"]
var game
var display_root:Node3D
var viewport:SubViewport
var rotating:=false

func style(bg:Color,border:Color,radius:=9)->StyleBoxFlat:
	var s:=StyleBoxFlat.new();s.bg_color=bg;s.border_color=border;s.set_border_width_all(1);s.set_corner_radius_all(radius)
	return s

func label(text:String,at:Vector2,extent:Vector2,font_size:=14,color:=Color("bdc9d0"))->Label:
	var n:=Label.new()
	n.text=text;n.position=at;n.size=extent;n.add_theme_font_size_override("font_size",font_size);n.add_theme_color_override("font_color",color)
	n.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(n)
	return n

func setup(owner_game)->void:
	game=owner_game
	name="CharacterEquipment"
	position=Vector2(290,57);size=Vector2(700,552)
	var panel:=style(Color("131e2a"),Color("94764e"),18)
	panel.shadow_color=Color("00000085");panel.shadow_size=12
	add_theme_stylebox_override("panel",panel)
	label(str(game.nick),Vector2(20,13),Vector2(470,28),23,Color("f3dfb4"))
	label(str(game.CLASSES[game.selected_class])+"  •  "+str(game.ARMOR_TYPES[game.selected_class]),Vector2(22,43),Vector2(380,20),14)
	var close:Button=game.item_button(self,"×",Vector2(655,14),Vector2(30,30),game.close_items)
	close.tooltip_text="Fechar (C)"
	var stage_panel:=Panel.new()
	stage_panel.position=Vector2(182,76);stage_panel.size=Vector2(336,386)
	stage_panel.add_theme_stylebox_override("panel",style(Color("0c131d"),Color("405367"),14))
	add_child(stage_panel)
	make_preview(stage_panel)
	for i in LEFT.size():slot_button(LEFT[i],Vector2(16,76+i*48),true)
	for i in RIGHT.size():slot_button(RIGHT[i],Vector2(530,76+i*48),false)
	for i in WEAPONS.size():
		var slot:String=WEAPONS[i]
		var x:=222+i*95
		var b:=slot_button(slot,Vector2(x,470),true,false)
		b.tooltip_text=slot+"\n"+b.tooltip_text
	var stats:Vector2=game.defense_stats()
	var footer:=label("Poder %d    •    Aparar %.1f%%    •    Bloquear %.1f%%"%[game.item_power(),stats.x,stats.y],Vector2(22,526),Vector2(650,20),14,Color("e5d2aa"))
	footer.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	var hint:=label("Arraste para girar",Vector2(182,438),Vector2(336,17),12,Color("9eafbe"))
	hint.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER

func slot_button(slot:String,at:Vector2,left:bool,with_label:=true)->Button:
	var item:Dictionary=game.equipped_items.get(slot,{})
	var empty:=item.is_empty()
	var rarity:=clampi(int(item.get("rarity",1)),0,game.RARITY_COLORS.size()-1)
	var border:=Color("354655") if empty else Color(game.RARITY_COLORS[rarity])
	var b:=Button.new()
	b.position=at if left else at+Vector2(108,0)
	b.size=Vector2(44,44);b.focus_mode=Control.FOCUS_NONE
	b.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER;b.expand_icon=true
	b.add_theme_constant_override("icon_max_width",39)
	b.add_theme_stylebox_override("normal",style(Color("172635") if not empty else Color("101b27"),border))
	b.add_theme_stylebox_override("hover",style(Color("283c4c"),border.lightened(0.2)))
	b.add_theme_stylebox_override("pressed",style(Color("0c1722"),border))
	b.icon=Icons.icon(Icons.key_for({"slot":slot,"kind":"equip","class":game.selected_class})) if empty else Icons.for_item(item,game)
	if empty:b.modulate=Color(1,1,1,0.43)
	b.tooltip_text=slot+" • Vazio" if empty else "%s\n%s • %s\nPoder +%d • Aparar +%.1f%% • Bloquear +%.1f%%\nBotão direito para retirar"%[item.name,game.RARITY_NAMES[rarity],slot,int(item.get("power",0)),float(item.get("parry",0)),float(item.get("block",0))]
	add_child(b)
	if not empty:
		b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
		b.gui_input.connect(func(event:InputEvent):
			if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_RIGHT and event.pressed:
				b.accept_event()
				game.unequip_item(slot))
	if with_label:
		var short:=slot
		var name_label:=label(short,at+Vector2(51,3) if left else at+Vector2(0,3),Vector2(104,17),12,Color("adc1d0"))
		name_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT if left else HORIZONTAL_ALIGNMENT_RIGHT
		var value:=label("Vazio" if empty else str(item.name),at+Vector2(51,20) if left else at+Vector2(0,20),Vector2(105,20),11,border.lightened(0.25))
		value.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		value.horizontal_alignment=name_label.horizontal_alignment
	return b

func make_preview(panel:Panel)->void:
	if not is_instance_valid(game.hero) or not is_instance_valid(game.hero._scene):return
	var surface:=SubViewportContainer.new()
	surface.position=Vector2(5,5);surface.size=Vector2(326,356);surface.stretch=true
	panel.add_child(surface)
	viewport=SubViewport.new();viewport.size=Vector2i(326,356);viewport.world_3d=World3D.new()
	viewport.transparent_bg=true;viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS;viewport.msaa_3d=Viewport.MSAA_2X
	surface.add_child(viewport)
	display_root=Node3D.new();viewport.add_child(display_root)
	var copy:Node3D=game.hero._scene.duplicate(0)
	display_root.add_child(copy)
	copy.position=Vector3(0,game.hero.base_scene_y,0)
	# Use the exact equipped meshes and appearance, but an independent rest pose.
	for player in copy.find_children("*","AnimationPlayer",true,false):
		player.stop()
		player.queue_free()
	for rig in copy.find_children("*","Skeleton3D",true,false):
		rig.reset_bone_poses()
	var h:=maxf(0.5,float(game.hero.model_height))
	var camera:=Camera3D.new();camera.projection=Camera3D.PROJECTION_ORTHOGONAL;camera.size=h*1.20;camera.current=true
	viewport.add_child(camera)
	camera.position=Vector3(0,h*0.57,-h*2.4);camera.look_at(Vector3(0,h*0.5,0))
	var environment:=WorldEnvironment.new();environment.environment=Environment.new()
	environment.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color=Color("b7c8df");environment.environment.ambient_light_energy=0.70
	viewport.add_child(environment)
	for spec in [[Vector3(-32,150,0),1.8,Color("ffe5c1")],[Vector3(-20,-28,0),1.0,Color("a9ceff")]]:
		var light:=DirectionalLight3D.new();light.rotation_degrees=spec[0];light.light_energy=spec[1];light.light_color=spec[2];viewport.add_child(light)
	surface.mouse_default_cursor_shape=Control.CURSOR_DRAG
	surface.gui_input.connect(func(event:InputEvent):
		if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
			rotating=event.pressed
			surface.accept_event()
		elif event is InputEventMouseMotion and rotating:
			display_root.rotation.y+=event.relative.x*0.012
			surface.accept_event())
