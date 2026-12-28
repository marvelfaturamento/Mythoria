extends Panel
## Fixed logical layout with a draggable title and uniform resize grip.
var floating_drag:=false
var floating_resize:=false
var start_mouse:=Vector2.ZERO
var start_position:=Vector2.ZERO
var start_scale:=1.0
func enable_floating()->void:
	var grip:=Button.new()
	grip.name="ResizeGrip";grip.text="◢";grip.focus_mode=Control.FOCUS_NONE
	grip.position=size-Vector2(23,23);grip.size=Vector2(23,23)
	grip.mouse_default_cursor_shape=Control.CURSOR_FDIAGSIZE
	grip.flat=true;grip.tooltip_text="Arraste para ampliar ou reduzir"
	add_child(grip)
	grip.gui_input.connect(func(e:InputEvent):
		if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and e.pressed:
			move_to_front();floating_resize=true;start_mouse=get_global_mouse_position();start_scale=scale.x;grip.accept_event())
func _gui_input(e:InputEvent)->void:
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and e.pressed:
		move_to_front()
		if e.position.y<45:
			floating_drag=true;start_mouse=get_global_mouse_position();start_position=position;accept_event()
func _input(e:InputEvent)->void:
	if not is_visible_in_tree():return
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and not e.pressed:
		floating_drag=false;floating_resize=false
	if e is InputEventMouseMotion:
		if floating_drag:
			position=start_position+get_global_mouse_position()-start_mouse
			clamp_window()
		elif floating_resize:
			var delta:=get_global_mouse_position()-start_mouse
			var amount:=clampf(start_scale+(delta.x+delta.y)/(size.x+size.y),0.72,1.45)
			var bounds:=get_viewport_rect().size
			amount=minf(amount,minf(bounds.x/size.x,bounds.y/size.y))
			scale=Vector2.ONE*amount;clamp_window()
func clamp_window()->void:
	var bounds:=get_viewport_rect().size
	position=position.clamp(Vector2.ZERO,(bounds-size*scale).max(Vector2.ZERO))
