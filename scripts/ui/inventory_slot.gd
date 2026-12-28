extends Button
## A slot keeps left drag separate from right-click use/sale.
var game
var item_index := -1
var material_key := ""
var dragged := false

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed and not disabled:
		accept_event()
		game.inventory_right_click(item_index,material_key)

func _get_drag_data(_at: Vector2):
	if disabled or (item_index < 0 and material_key.is_empty()): return null
	var preview := TextureRect.new()
	preview.texture = icon
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.custom_minimum_size = Vector2(42,42)
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_drag_preview(preview)
	dragged = true
	return {"mythoria_item": item_index,"material":material_key,"expected":game.bag_items[item_index].duplicate(true) if item_index>=0 and item_index<game.bag_items.size() else {}}

func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_END and dragged:
		dragged = false
		if is_instance_valid(game) and not get_viewport().gui_is_drag_successful():
			game.inventory_drop.call_deferred(item_index,material_key,get_viewport().get_mouse_position())


func _can_drop_data(_at:Vector2,data:Variant)->bool:
	return data is Dictionary and data.has("mythoria_equipped") and game.can_unequip(str(data.mythoria_equipped),data.get("expected",{}))
func _drop_data(_at:Vector2,data:Variant)->void:
	if _can_drop_data(_at,data):game.unequip_item(str(data.mythoria_equipped))
