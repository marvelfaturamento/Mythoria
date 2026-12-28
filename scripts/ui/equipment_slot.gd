extends Button
var game
var slot:=""
func _get_drag_data(_at:Vector2):
	if not game.equipped_items.has(slot):return null
	var preview:=TextureRect.new();preview.texture=icon;preview.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	preview.size=Vector2(42,42);preview.mouse_filter=Control.MOUSE_FILTER_IGNORE;set_drag_preview(preview)
	return {"mythoria_equipped":slot,"expected":game.equipped_items[slot].duplicate(true)}
func _can_drop_data(_at:Vector2,data:Variant)->bool:
	return data is Dictionary and data.has("mythoria_item") and str(data.get("material","")).is_empty() and game.can_equip_index(int(data.mythoria_item),slot,data.get("expected",{}))
func _drop_data(_at:Vector2,data:Variant)->void:
	game.equip_from_bag(int(data.mythoria_item),slot,data.get("expected",{}))
