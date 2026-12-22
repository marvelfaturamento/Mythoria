extends Panel
## Snapshot the actual character in a small shared-world viewport only on selection.
var portrait: TextureRect
var portrait_view: SubViewport
var portrait_camera: Camera3D
var heading: Label
var subtitle: Label
var life: ProgressBar
var resource: ProgressBar

func setup(world: World3D, has_resource: bool):
	size=Vector2(262,78)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	var bg:=StyleBoxFlat.new()
	bg.bg_color=Color("111b26ee")
	bg.border_color=Color("9b805e")
	bg.set_border_width_all(1)
	bg.set_corner_radius_all(12)
	bg.shadow_color=Color("00000070")
	bg.shadow_size=5
	add_theme_stylebox_override("panel",bg)
	portrait_view=SubViewport.new()
	portrait_view.size=Vector2i(128,128)
	portrait_view.world_3d=world
	portrait_view.render_target_update_mode=SubViewport.UPDATE_DISABLED
	add_child(portrait_view)
	portrait_camera=Camera3D.new()
	portrait_camera.fov=36
	portrait_camera.near=0.025
	portrait_view.add_child(portrait_camera)
	portrait_camera.current=true
	var border:=Panel.new()
	border.position=Vector2(8,8)
	border.size=Vector2(62,62)
	border.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var skin:=StyleBoxFlat.new()
	skin.bg_color=Color("34303a")
	skin.border_color=Color("bc9b68")
	skin.set_border_width_all(1)
	skin.set_corner_radius_all(5)
	border.add_theme_stylebox_override("panel",skin)
	add_child(border)
	portrait=TextureRect.new()
	portrait.position=Vector2(2,2)
	portrait.size=Vector2(58,58)
	portrait.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	portrait.texture=portrait_view.get_texture()
	portrait.mouse_filter=Control.MOUSE_FILTER_IGNORE
	border.add_child(portrait)
	heading=label_at(Vector2(79,5),15,Color("f4d9af"))
	heading.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	subtitle=label_at(Vector2(79,24),12,Color("c4cbd6"))
	life=make_bar(Vector2(80,43) if has_resource else Vector2(80,48),Color("49c795") if has_resource else Color("e56b66"),11)
	if has_resource: resource=make_bar(Vector2(80,58),Color("649fe7"),8)

func label_at(at: Vector2,font_size: int,color: Color) -> Label:
	var l:=Label.new()
	l.position=at
	l.size=Vector2(172,20)
	l.add_theme_font_size_override("font_size",font_size)
	l.add_theme_color_override("font_color",color)
	l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l

func make_bar(at: Vector2,color: Color,height: int) -> ProgressBar:
	var p:=ProgressBar.new()
	p.show_percentage=false
	p.position=at
	var fill:=StyleBoxFlat.new()
	fill.bg_color=color
	fill.set_corner_radius_all(5)
	var track:=fill.duplicate() as StyleBoxFlat
	track.bg_color=Color("28394a")
	p.add_theme_stylebox_override("background",track)
	p.add_theme_stylebox_override("fill",fill)
	p.mouse_filter=Control.MOUSE_FILTER_STOP
	p.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	add_child(p)
	p.size=Vector2(170,height)
	return p

func update_bar(p: ProgressBar,current: float,maximum: float,label: String,color: Color):
	p.max_value=maxf(1,maximum)
	p.value=current
	var tip:="%s: %d / %d (%d%%)"%[label,roundi(clampf(current,0,maximum)),roundi(maximum),roundi(clampf(current/maxf(1,maximum),0,1)*100)]
	if p.tooltip_text!=tip: p.tooltip_text=tip
	var skin:=p.get_theme_stylebox("fill") as StyleBoxFlat
	skin.bg_color=color

func capture(actor: Node3D, head: Vector3, distance: float, front: Vector3):
	if not is_instance_valid(actor): return
	var direction:=actor.global_transform.basis*front
	direction.y=0
	direction=direction.normalized()
	portrait_camera.global_position=head+direction*distance+Vector3.UP*distance*0.03
	portrait_camera.look_at(head)
	portrait_view.render_target_update_mode=SubViewport.UPDATE_ONCE
