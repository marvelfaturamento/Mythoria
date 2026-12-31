extends "res://scripts/ui/floating_panel.gd"
const SlotButton := preload("res://scripts/ui/inventory_slot.gd")
const Icons := preload("res://scripts/ui/item_icons.gd")
const SLOT := 46
const STEP := 50
const RESOURCES := {"herb":"Erva-dourada","copper":"Minério de cobre","tin":"Minério de estanho","iron":"Minério de ferro","copper_bar":"Barra de cobre","bronze_bar":"Barra de bronze","iron_bar":"Barra de ferro"}
var game
var slots: Array[Button] = []
var search: LineEdit
var grid: GridContainer
var gold_label: Label
var material_slots: Array[Button] = []

func style(bg: Color,border: Color,radius := 6,width := 1) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(width)
	s.set_corner_radius_all(radius)
	return s

func label(p: Control,value: String,at: Vector2,extent: Vector2,font_size := 14,color := Color("c8c9cc")) -> Label:
	var l := Label.new()
	l.text = value
	l.position = at
	l.size = extent
	l.add_theme_font_size_override("font_size",font_size)
	l.add_theme_color_override("font_color",color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(l)
	return l

func button_skin(b: Button,border: Color,bg := Color("202833")) -> void:
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_stylebox_override("normal",style(bg,border))
	b.add_theme_stylebox_override("hover",style(bg.lightened(0.18),border.lightened(0.25)))
	b.add_theme_stylebox_override("pressed",style(bg.darkened(0.18),Color("efd29a")))
	b.add_theme_stylebox_override("disabled",style(Color("161b23"),Color("2b323c")))
	b.add_theme_color_override("font_color",Color("e4decc"))

func setup(owner_game) -> void:
	game = owner_game
	name = "Backpack"
	# A distinct Mythoria panel: slate, bronze, squared tiles and compact footer.
	var groups: Array = game.bag_slots()
	var capacity: int = game.bag_capacity()
	var start := 0
	var count := maxi(capacity,groups.size())
	if game.bag_page >= 0:
		for i in range(game.bag_page): start += game.bag_sizes[i]
		count = game.bag_sizes[game.bag_page]
	var rows := clampi(ceili(float(count)/8.0),1,4)
	var grid_height := rows*STEP+6
	var height := 236+grid_height
	position = Vector2(824, maxf(166,590-height))
	size = Vector2(438,height)
	var panel_style := style(Color("131c26f5"),Color("8b6b41"),16,1)
	panel_style.shadow_color = Color("00000070")
	panel_style.shadow_size = 10
	add_theme_stylebox_override("panel",panel_style)
	label(self,"Mochila",Vector2(15,11),Vector2(180,25),21,Color("f2d9a6"))
	var used := label(self,"%d / %d espaços"%[groups.size(),capacity],Vector2(205,14),Vector2(173,20),13)
	used.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var close := Button.new()
	close.text = "×"
	close.position = Vector2(394,9)
	close.size = Vector2(30,29)
	button_skin(close,Color("68533d"))
	close.pressed.connect(func():game.close_player_window("bag"))
	add_child(close)
	search = LineEdit.new()
	search.placeholder_text = "Buscar item..."
	search.position = Vector2(15,47)
	search.size = Vector2(408,30)
	search.text = game.bag_search
	search.add_theme_stylebox_override("normal",style(Color("0b111a"),Color("3c4954")))
	search.add_theme_stylebox_override("focus",style(Color("0b111a"),Color("d4ab6d")))
	search.add_theme_font_size_override("font_size",13)
	add_child(search)
	var all := Button.new()
	all.text = "Todas"
	all.position = Vector2(15,86)
	all.size = Vector2(88,34)
	button_skin(all,Color("d5ae71") if game.bag_page==-1 else Color("46505a"))
	all.pressed.connect(game.select_bag.bind(-1))
	add_child(all)
	for i in 5:
		var b := Button.new()
		b.position = Vector2(111+i*62,86)
		b.size = Vector2(57,34)
		b.icon = game.bag_icon if game.bag_sizes[i]>0 else game.empty_bag_icon
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.add_theme_constant_override("icon_max_width",26)
		b.disabled = game.bag_sizes[i]==0
		b.tooltip_text = ("Mochila principal" if i==0 else "Bolsa %d"%(i+1))+(" • %d espaços"%game.bag_sizes[i] if not b.disabled else " • Não equipada")
		button_skin(b,Color("d5ae71") if game.bag_page==i else Color("46505a"))
		b.pressed.connect(game.select_bag.bind(i))
		add_child(b)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(15,129)
	scroll.size = Vector2(410,grid_height)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	add_child(scroll)
	grid = GridContainer.new()
	grid.columns = 8
	grid.add_theme_constant_override("h_separation",4)
	grid.add_theme_constant_override("v_separation",4)
	scroll.add_child(grid)
	for j in count:
		var index := start+j
		var entry: Dictionary = groups[index] if index<groups.size() else {}
		var b := make_slot(entry)
		b.name = "InventorySlot%d"%index
		grid.add_child(b)
		slots.append(b)
		if not entry.is_empty():
			b.item_index = entry.index
			b.mouse_default_cursor_shape = Control.CURSOR_CAN_DROP
	# Profession resources retain their existing storage and are displayed here.
	var material_y := 135+grid_height
	label(self,"Materiais de profissão",Vector2(15,material_y),Vector2(220,19),12,Color("a7b4bd"))
	var row := HBoxContainer.new()
	row.position = Vector2(15,material_y+22)
	row.add_theme_constant_override("separation",4)
	add_child(row)
	for key in RESOURCES:
		var amount := int(game.mining_materials.get(key,0))
		var entry := {"item":{"name":RESOURCES[key],"kind":"material","rarity":1,"icon_key":key},"count":amount}
		var b := make_slot(entry)
		b.name = "Material_"+key
		b.custom_minimum_size = Vector2(34,34)
		b.add_theme_constant_override("icon_max_width",27)
		b.disabled = amount<=0
		b.material_key = key
		b.mouse_default_cursor_shape = Control.CURSOR_CAN_DROP
		b.modulate = Color.WHITE if amount>0 else Color(1,1,1,0.40)
		b.tooltip_text = "%s × %d"%[RESOURCES[key],amount]
		if game.is_trade_open(): b.tooltip_text += "\nVender por %d gold (1 unidade)"%(3 if key.ends_with("_bar") else 1)
		row.add_child(b)
		material_slots.append(b)
	var footer_y := height-32
	# The footer is aligned to the right and remains visible when scrolling.
	var coin := TextureRect.new()
	coin.texture = Icons.icon("gold")
	coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	coin.position = Vector2(380,footer_y)
	coin.size = Vector2(23,23)
	coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(coin)
	gold_label = label(self,"%d gold"%game.coins,Vector2(185,footer_y),Vector2(190,23),16,Color("f0d28a"))
	gold_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	gold_label.name = "GoldTotal"
	search.text_changed.connect(apply_search)
	apply_search(search.text)
	enable_floating()

func make_slot(entry: Dictionary) -> SlotButton:
	var b := SlotButton.new()
	b.game = game
	b.custom_minimum_size = Vector2(SLOT,SLOT)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.expand_icon = true
	b.add_theme_constant_override("icon_max_width",38)
	if entry.is_empty():
		button_skin(b,Color("35404b"),Color("0e151f"))
		b.tooltip_text = "Espaço livre"
		return b
	var item: Dictionary = entry.item
	var rarity := clampi(int(item.get("rarity",1)),0,game.RARITY_COLORS.size()-1)
	var incompatible:bool=item.get("kind")=="equip" and not game.item_compatible(item)
	button_skin(b,Color("dc5656") if incompatible else Color(game.RARITY_COLORS[rarity]).darkened(0.18),Color("512329") if incompatible else Color("202833"))
	b.icon = Icons.for_item(item,game)
	b.set_meta("item_name",str(item.name))
	b.tooltip_text = "%s\n%s • %s"%[item.name,game.RARITY_NAMES[rarity],str(item.get("kind","Item"))]
	if item.has("power") and int(item.power)>0: b.tooltip_text += "\nPoder +%d"%int(item.power)
	if item.get("kind")=="equip":
		var cls:=clampi(int(item.get("class",0)),0,game.CLASSES.size()-1)
		b.tooltip_text+="\nClasse: "+str(game.CLASSES[cls])+" • "+str(item.get("slot",""))
		if float(item.get("parry",0))>0:b.tooltip_text+="\nAparar +%.1f%%"%float(item.parry)
		if float(item.get("block",0))>0:b.tooltip_text+="\nBloquear +%.1f%%"%float(item.block)
	if item.get("two_handed",false): b.tooltip_text += "\nDuas mãos"
	if float(item.get("healing",0))>0: b.tooltip_text += "\nCura +%d%%"%int(float(item.healing)*100.0)
	if item.has("source_boss"): b.tooltip_text += "\nTomado do "+str(item.source_boss)
	if item.get("kind")=="equip": b.tooltip_text += "\nIncompatível com sua classe" if incompatible else "\nArraste para equipar ou clique direito"
	elif item.get("kind")=="consume": b.tooltip_text += "\nBotão direito para consumir"
	if game.is_trade_open(): b.tooltip_text += "\nVender por %d gold (1 unidade)\nBotão direito ou arraste à loja"%int(item.get("price",0))
	b.tooltip_text += "\nArraste para fora para descartar"
	var amount := int(entry.count)
	if amount>1 or item.get("kind")=="material":
		var quantity := Label.new()
		quantity.text = str(amount)
		quantity.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		quantity.offset_left = -36
		quantity.offset_top = -20
		quantity.offset_right = -3
		quantity.offset_bottom = -2
		quantity.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		quantity.add_theme_font_size_override("font_size",13)
		quantity.add_theme_color_override("font_outline_color",Color.BLACK)
		quantity.add_theme_constant_override("outline_size",4)
		quantity.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(quantity)
	return b

func apply_search(query: String) -> void:
	game.bag_search = query
	for b in slots:
		var item_name := str(b.get_meta("item_name",""))
		var matching := query.strip_edges().is_empty() or item_name.to_lower().contains(query.strip_edges().to_lower())
		b.modulate = Color.WHITE if matching else Color(1,1,1,0.22)
		b.disabled = not item_name.is_empty() and not matching


func _can_drop_data(_at:Vector2,data:Variant)->bool:
	return data is Dictionary and data.has("mythoria_equipped") and game.can_unequip(str(data.mythoria_equipped),data.get("expected",{}))
func _drop_data(_at:Vector2,data:Variant)->void:
	if _can_drop_data(_at,data):game.unequip_item(str(data.mythoria_equipped))
