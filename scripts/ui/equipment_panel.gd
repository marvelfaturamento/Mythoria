extends "res://scripts/ui/floating_panel.gd"
const Icons=preload("res://scripts/ui/item_icons.gd")
const Slot=preload("res://scripts/ui/equipment_slot.gd")
const LEFT:=["Capacete","Colar","Ombreiras","Capa","Peitoral","Munhequeiras","Tabardo"]
const RIGHT:=["Luvas","Cinto","Calças","Botas","Anel 1","Anel 2","Amuleto 1","Amuleto 2"]
const WEAPONS:=["Arma principal","Arma secundária","Arma à distância"]
var game
var display_root:Node3D
var viewport:SubViewport
var preview_camera:Camera3D
var rotating:=false
var selected_tab:=0
var body:Control
func style(bg:Color,border:Color,radius:=9)->StyleBoxFlat:
	var s:=StyleBoxFlat.new();s.bg_color=bg;s.border_color=border;s.set_border_width_all(1);s.set_corner_radius_all(radius)
	return s
func label(parent:Control,text:String,at:Vector2,extent:Vector2,font_size:=13,color:=Color("bdc9d0"))->Label:
	var n:=Label.new();n.text=text;n.position=at;n.size=extent;n.add_theme_font_size_override("font_size",font_size);n.add_theme_color_override("font_color",color);n.mouse_filter=Control.MOUSE_FILTER_IGNORE;parent.add_child(n)
	return n
func setup(owner_game)->void:
	game=owner_game;name="CharacterEquipment";position=Vector2(100,58);size=Vector2(534,536)
	var panel:=style(Color("131e2a"),Color("94764e"),16);panel.shadow_color=Color("00000085");panel.shadow_size=10;add_theme_stylebox_override("panel",panel)
	label(self,str(game.nick),Vector2(15,9),Vector2(400,28),22,Color("f3dfb4"))
	label(self,str(game.CLASSES[game.selected_class])+" • "+str(game.ARMOR_TYPES[game.selected_class]),Vector2(17,35),Vector2(400,18),13)
	game.item_button(self,"×",Vector2(490,11),Vector2(30,30),func():game.close_player_window("equip"))
	for i in 4:
		var b:Button=game.item_button(self,["Equipamento","Magias","Montarias","Social"][i],Vector2(12+i*127,60),Vector2(122,29),select_tab.bind(i))
		b.add_theme_font_size_override("font_size",12)
	select_tab(selected_tab)
	enable_floating()
func select_tab(index:int)->void:
	selected_tab=index
	if is_instance_valid(body):remove_child(body);body.queue_free()
	body=Control.new();body.position=Vector2.ZERO;body.size=size;body.mouse_filter=Control.MOUSE_FILTER_IGNORE;add_child(body)
	# Keep header tabs, close and resize above the content.
	move_child(body,0)
	if index==0:build_equipment()
	elif index==1:
		label(body,"Magias da classe",Vector2(19,102),Vector2(475,25),18,Color("f3dfb4"))
		var spells:Array=game.character_spells()
		for i in spells.size():
			var entry:Dictionary=spells[i]
			var b:Button=game.item_button(body,str(i+1)+"   "+str(entry.get("name","Magia")),Vector2(20,140+i*58),Vector2(490,48),func():pass)
			b.tooltip_text=str(entry.get("description",entry.get("desc","")))+"\nAtalho "+str(i+1)
			b.disabled=true
	elif index==2:
		label(body,"Montarias",Vector2(19,102),Vector2(475,25),18,Color("f3dfb4"))
		label(body,"Nenhuma montaria disponível nesta versão.",Vector2(20,143),Vector2(480,30),14)
	else:
		label(body,"Ações sociais",Vector2(19,102),Vector2(475,25),18,Color("f3dfb4"))
		for i in game.SOCIAL_ACTIONS.size():
			var a:Array=game.SOCIAL_ACTIONS[i]
			game.item_button(body,a[0],Vector2(18+(i%2)*251,139+(i/2)*42),Vector2(240,35),game.start_social.bind(a[1],a[2]))
func build_equipment()->void:
	var stage:=Panel.new();stage.position=Vector2(137,98);stage.size=Vector2(258,350);stage.add_theme_stylebox_override("panel",style(Color("0c131d"),Color("405367"),12));body.add_child(stage)
	make_preview(stage)
	for i in LEFT.size():slot_button(LEFT[i],Vector2(10,99+i*43),true)
	for i in RIGHT.size():slot_button(RIGHT[i],Vector2(403,99+i*43),false)
	for i in WEAPONS.size():
		var x:=172+i*73
		slot_button(WEAPONS[i],Vector2(x,454),true,false)
	var stats:Vector2=game.defense_stats()
	var footer:=label(body,"Poder %d   •   Aparar %.1f%%   •   Bloquear %.1f%%"%[game.item_power(),stats.x,stats.y],Vector2(12,505),Vector2(510,19),13,Color("e5d2aa"));footer.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
func slot_button(slot:String,at:Vector2,left:bool,with_label:=true)->Button:
	var item:Dictionary=game.equipped_items.get(slot,{})
	var empty:=item.is_empty()
	var rarity:=clampi(int(item.get("rarity",1)),0,game.RARITY_COLORS.size()-1)
	var border:=Color("354655") if empty else Color(game.RARITY_COLORS[rarity])
	var b:=Slot.new();b.game=game;b.slot=slot;b.name="Equipment_"+slot
	b.position=at if left else at+Vector2(79,0);b.size=Vector2(40,40);b.focus_mode=Control.FOCUS_NONE;b.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER;b.expand_icon=true
	b.add_theme_constant_override("icon_max_width",35)
	b.add_theme_stylebox_override("normal",style(Color("172635") if not empty else Color("101b27"),border))
	b.add_theme_stylebox_override("hover",style(Color("283c4c"),border.lightened(0.2)));b.add_theme_stylebox_override("pressed",style(Color("0c1722"),border))
	b.icon=Icons.icon(Icons.key_for({"slot":slot,"kind":"equip","class":game.selected_class})) if empty else Icons.for_item(item,game)
	b.tooltip_text=slot+" • Vazio" if empty else "%s\n%s • %s\nPoder +%d • Aparar +%.1f%% • Bloquear +%.1f%%\nArraste para a bolsa ou clique direito"%[item.name,game.RARITY_NAMES[rarity],slot,int(item.get("power",0)),float(item.get("parry",0)),float(item.get("block",0))]
	if not empty:
		if item.get("two_handed",false):b.tooltip_text+="\nDuas mãos"
		if float(item.get("healing",0))>0:b.tooltip_text+="\nCura +%d%%"%int(float(item.healing)*100.0)
		if item.has("source_boss"):b.tooltip_text+="\nTomado do "+str(item.source_boss)
	body.add_child(b)
	if not empty:
		b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
		b.gui_input.connect(func(e:InputEvent):
			if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_RIGHT and e.pressed:b.accept_event();game.unequip_item(slot))
	if with_label:
		var n:=label(body,slot,at+Vector2(44,10) if left else at+Vector2(0,10),Vector2(76,20),11)
		n.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT if left else HORIZONTAL_ALIGNMENT_RIGHT
	return b
func make_preview(panel:Panel)->void:
	if not is_instance_valid(game.hero) or not is_instance_valid(game.hero._scene):return
	var surface:=SubViewportContainer.new();surface.position=Vector2(4,4);surface.size=Vector2(250,342);surface.stretch=true;panel.add_child(surface)
	viewport=SubViewport.new();viewport.size=Vector2i(250,342);viewport.world_3d=World3D.new();viewport.transparent_bg=true;viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS;viewport.msaa_3d=Viewport.MSAA_2X;surface.add_child(viewport)
	display_root=Node3D.new();viewport.add_child(display_root)
	var copy:Node3D=game.hero._scene.duplicate(0);display_root.add_child(copy);copy.position=Vector3(0,game.hero.base_scene_y,0)
	for player in copy.find_children("*","AnimationPlayer",true,false):player.stop();player.queue_free()
	for rig in copy.find_children("*","Skeleton3D",true,false):rig.reset_bone_poses()
	var h:=maxf(0.5,float(game.hero.model_height))
	preview_camera=Camera3D.new();preview_camera.projection=Camera3D.PROJECTION_ORTHOGONAL;preview_camera.size=h*1.09;preview_camera.current=true;viewport.add_child(preview_camera);preview_camera.position=Vector3(0,h*0.57,-h*2.4);preview_camera.look_at(Vector3(0,h*0.5,0))
	var environment:=WorldEnvironment.new();environment.environment=Environment.new();environment.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;environment.environment.ambient_light_color=Color("b7c8df");environment.environment.ambient_light_energy=0.70;viewport.add_child(environment)
	for spec in [[Vector3(-32,150,0),1.8,Color("ffe5c1")],[Vector3(-20,-28,0),1.0,Color("a9ceff")]]:
		var light:=DirectionalLight3D.new();light.rotation_degrees=spec[0];light.light_energy=spec[1];light.light_color=spec[2];viewport.add_child(light)
	surface.mouse_default_cursor_shape=Control.CURSOR_DRAG
	surface.gui_input.connect(func(e:InputEvent):
		if e is InputEventMouseButton:
			if e.button_index==MOUSE_BUTTON_LEFT:rotating=e.pressed
			elif e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
				preview_camera.size=clampf(preview_camera.size+(0.14*h if e.button_index==MOUSE_BUTTON_WHEEL_DOWN else -0.14*h),h*0.34,h*1.5)
			surface.accept_event()
		elif e is InputEventMouseMotion and rotating:display_root.rotation.y+=e.relative.x*0.012;surface.accept_event())
