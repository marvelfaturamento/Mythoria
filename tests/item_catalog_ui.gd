extends SceneTree
const Catalog=preload("res://scripts/characters/item_catalog.gd")
const Visual=preload("res://scripts/characters/equipment_visuals.gd")
const Icons=preload("res://scripts/ui/item_icons.gd")
const Equipment=preload("res://scripts/ui/equipment_panel.gd")
const Backpack=preload("res://scripts/ui/backpack.gd")
class MockGame extends Node:
	const CLASSES=["Guerreiro","Paladino"]
	const ARMOR_TYPES=["Placas","Placas"]
	const RARITY_NAMES=["Inferior","Comum","Incomum","Raro","Épico","Lendário","Mítico"]
	const RARITY_COLORS=["999999","ffffff","45db63","459cff","c76bff","ff9b39","ff4545"]
	var nick="Teste"
	var selected_class=1
	var equipped_items:Dictionary={}
	var hero
	func defense_stats()->Vector2:return Vector2(10,5)
	func item_power()->int:return 50
	func close_items()->void:pass
	func unequip_item(_slot:String)->void:pass
	func item_button(parent:Control,text:String,at:Vector2,extent:Vector2,action:Callable)->Button:
		var b:=Button.new();b.text=text;b.position=at;b.size=extent;b.pressed.connect(action);parent.add_child(b);return b
func _initialize():call_deferred("run")
func run():
	var game:=MockGame.new();root.add_child(game)
	var common:=Catalog.enrich({"name":"Peitoral de Paladino","slot":"Peitoral","class":1,"kind":"equip","rarity":1},true)
	var epic:=Catalog.enrich({"name":"Peitoral de Paladino","slot":"Peitoral","class":1,"kind":"equip","rarity":4},true)
	assert(common.item_id!=epic.item_id)
	assert(common.visual_set!=epic.visual_set)
	assert(Icons.for_item(common,game)!=Icons.for_item(epic,game))
	assert(Icons.key_for({"kind":"equip","slot":"Arma principal","class":1,"name":"Martelo de ferro"})=="hammer")
	assert(Icons.key_for({"kind":"equip","slot":"Arma principal","class":1,"name":"Espada de ferro"})=="sword")
	game.equipped_items={"Peitoral":epic}
	var panel:=Equipment.new();root.add_child(panel);panel.setup(game)
	var buttons:=panel.find_children("*","Button",true,false)
	var equipment_slots:=0
	for b in buttons:
		if String(b.name).begins_with("Equipment_"):
			assert(b.icon!=null);equipment_slots+=1
	assert(equipment_slots==18)
	assert(not panel.find_child("Equipment_Camisa",true,false))
	assert(Catalog.enrich({"kind":"equip","slot":"Camisa","name":"Camisa","class":1}).slot=="Peitoral")
	panel.free();game.free()
	print("ITEM_CATALOG_UI_OK")
	quit()
