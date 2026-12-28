extends "res://scripts/ui/floating_panel.gd"
const Icons=preload("res://scripts/ui/item_icons.gd")
const PAGE:=16
var game
var all:Array=[]
var filtered:Array=[]
var grid:GridContainer
var page_label:Label
var search:LineEdit
var category:OptionButton
var classes:OptionButton
var sources:OptionButton
var page:=0
func setup(owner_game)->void:
	game=owner_game;name="AdminCatalog";position=Vector2(90,100);size=Vector2(570,485)
	var style:=StyleBoxFlat.new();style.bg_color=Color("131e2a");style.border_color=Color("b68b50");style.set_border_width_all(1);style.set_corner_radius_all(12);add_theme_stylebox_override("panel",style)
	var title:=Label.new();title.text="Catálogo de testes • Admin";title.position=Vector2(14,10);title.add_theme_font_size_override("font_size",21);title.mouse_filter=Control.MOUSE_FILTER_IGNORE;add_child(title)
	game.item_button(self,"×",Vector2(524,9),Vector2(32,30),func():game.close_player_window("admin"))
	search=LineEdit.new();search.placeholder_text="Buscar item, raridade ou tipo...";search.position=Vector2(14,49);search.size=Vector2(332,32);add_child(search)
	sources=OptionButton.new();sources.position=Vector2(354,49);sources.size=Vector2(202,32)
	for source in ["Modelos 3D reais","Todos os itens","Stuffin3D","Seahill","KayKit","Gerados"]:sources.add_item(source)
	sources.select(0);add_child(sources)
	classes=OptionButton.new();classes.position=Vector2(14,87);classes.size=Vector2(230,34);classes.add_item("Todas as classes",0)
	for i in game.CLASSES.size():classes.add_item(game.CLASSES[i],i+1)
	classes.select(0);add_child(classes)
	category=OptionButton.new();category.position=Vector2(253,87);category.size=Vector2(303,34);category.add_item("Todos os tipos")
	for slot in game.EQUIP_SLOTS:category.add_item(slot)
	for kind in ["Consumíveis","Materiais","Bolsas"]:category.add_item(kind)
	add_child(category)
	grid=GridContainer.new();grid.columns=2;grid.position=Vector2(14,132);grid.add_theme_constant_override("h_separation",6);grid.add_theme_constant_override("v_separation",3);add_child(grid)
	page_label=Label.new();page_label.position=Vector2(103,444);page_label.size=Vector2(364,25);page_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;add_child(page_label)
	game.item_button(self,"‹",Vector2(14,437),Vector2(72,33),func():page=maxi(0,page-1);draw_page())
	game.item_button(self,"›",Vector2(484,437),Vector2(72,33),func():page=mini(maxi(0,ceili(float(filtered.size())/PAGE)-1),page+1);draw_page())
	all=game.admin_items()
	search.text_changed.connect(func(_value):filter_items())
	classes.item_selected.connect(func(_index):filter_items())
	category.item_selected.connect(func(_index):filter_items())
	sources.item_selected.connect(func(_index):filter_items())
	filter_items();enable_floating()
func filter_items()->void:
	filtered=[]
	var query:=search.text.strip_edges().to_lower()
	var cls:=classes.selected-1
	var type:=category.get_item_text(category.selected)
	for item in all:
		var kind:String=item.get("kind","")
		var source:String=item.get("model_source","")
		if sources.selected==0 and source.is_empty():continue
		if sources.selected in [2,3,4] and source!=sources.get_item_text(sources.selected):continue
		if sources.selected==5 and not source.is_empty():continue
		if cls>=0 and kind=="equip" and int(item.get("class",-1))!=cls:continue
		if category.selected>0 and type!=str(item.get("slot","")) and not ((type=="Consumíveis" and kind=="consume") or (type=="Materiais" and kind=="material") or (type=="Bolsas" and kind=="bag")):continue
		var rank:int=clampi(int(item.get("rarity",1)),0,game.RARITY_NAMES.size()-1)
		var haystack: String=(str(item.name)+" "+str(item.get("slot",""))+" "+str(game.RARITY_NAMES[rank])+" "+str(item.get("model_asset",""))+" "+str(item.get("model_source",""))).to_lower()
		if not query.is_empty() and not haystack.contains(query):continue
		filtered.append(item)
	page=0;draw_page()
func draw_page()->void:
	for node in grid.get_children():grid.remove_child(node);node.queue_free()
	for i in range(page*PAGE,mini(filtered.size(),(page+1)*PAGE)):
		var item:Dictionary=filtered[i]
		var b:=Button.new();b.custom_minimum_size=Vector2(267,34);b.size_flags_horizontal=Control.SIZE_EXPAND_FILL;b.focus_mode=Control.FOCUS_NONE;b.text=str(item.name);b.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		b.icon=Icons.for_item(item,game);b.add_theme_constant_override("icon_max_width",28);b.add_theme_font_size_override("font_size",11)
		var rank:int=clampi(int(item.get("rarity",1)),0,game.RARITY_NAMES.size()-1)
		b.add_theme_color_override("font_color",Color("ff7070") if item.get("kind")=="equip" and not game.item_compatible(item) else Color(game.RARITY_COLORS[rank]))
		var available:bool=game.admin_model_available(item)
		b.tooltip_text=str(item.name)+"\n"+str(game.RARITY_NAMES[rank])+" • Clique para adicionar gratuitamente à bolsa" if available else str(item.name)+"\nModelo não encontrado ou não compatível com a raça. Verifique os arquivos do pacote."
		if item.get("kind")=="equip":b.tooltip_text+="\nClasse: "+str(game.CLASSES[int(item.get("class",0))])
		if not available:b.disabled=true;b.modulate=Color("f0a099")
		b.pressed.connect(game.admin_grant.bind(item));grid.add_child(b)
	page_label.text="%d itens • Página %d/%d"%[filtered.size(),page+1,maxi(1,ceili(float(filtered.size())/PAGE))]
