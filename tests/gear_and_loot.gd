extends SceneTree
## Pecas pintadas, saque por nivel e lendarios unicos por classe.
const Catalog=preload("res://scripts/characters/item_catalog.gd")
const Gear=preload("res://scripts/characters/gear_art.gd")
const Legendaries=preload("res://scripts/combat/legendaries.gd")
const Visual=preload("res://scripts/characters/equipment_visuals.gd")
const Model=preload("res://scripts/characters/character_model.gd")
const STYLES=["Placas","Placas","Tecido","Malha","Couro","Tecido","Tecido","Couro"]
var bad:Array[String]=[]
func check(ok:bool,text:String)->void:
	if not ok:bad.append(text);print("ERRO ",text)
func _initialize()->void:call_deferred("run")
func run()->void:
	# Toda peca citada existe, e leve e tem textura pintada.
	var assets:Dictionary={}
	for item in Legendaries.all_items():assets[item.model_asset]=true
	for cls in 8:
		for rank in 7:
			for slot in ["Ombreiras","Arma principal","Arma secundária"]:
				var item:=Catalog.fresh({"kind":"equip","slot":slot,"class":cls,"rarity":rank,"power":1},true)
				if Gear.is_ours(item):assets[item.model_asset]=true
				else:check(false,"%s classe %d sem peca nova"%[slot,cls])
	var heaviest:=0
	for asset in assets:
		var mesh:=Gear.mesh_of(asset)
		check(mesh!=null,"falta "+asset)
		if not mesh:continue
		var tris:=0
		for i in mesh.get_surface_count():tris+=mesh.surface_get_array_index_len(i)/3
		heaviest=maxi(heaviest,tris)
		check(tris<=4600,"%s pesada: %d triangulos"%[asset,tris])
		check((mesh.surface_get_material(0) as StandardMaterial3D).albedo_texture!=null,asset+" sem textura")
	for style in ["placas","malha","couro","tecido"]:
		for t in 3:
			for slot in ["Peitoral","Calças"]:
				for kind in ["cor"]:check(Gear.suit_texture({"model_source":"Mythoria","model_asset":"traje_%s_%d"%[style,t]},slot,kind)!=null,"falta relevo %s %s %d"%[slot,style,t])
	# Itens de saves antigos e das bibliotecas nao mudam de visual.
	var old:=Catalog.enrich({"name":"Espada velha","kind":"equip","slot":"Arma principal","class":0,"rarity":1})
	check(not old.has("model_source"),"item antigo mudou de visual")
	# Lendarios: um conjunto proprio por classe em cada chefe, sem repetir nome.
	for boss in Legendaries.DROPS:
		var seen:Dictionary={}
		for cls in 8:
			check(Legendaries.DROPS[boss][cls].size()>0,"classe %d sem lendario de %s"%[cls,boss])
			for i in Legendaries.DROPS[boss][cls].size():
				var item:=Legendaries.make(boss,cls,i,10)
				check(item.rarity==5 and item["class"]==cls,"lendario invalido "+str(item.name))
				seen[item.name]=int(seen.get(item.name,0))+1
				if item.has("two_handed"):check(item.slot=="Arma principal","duas maos no encaixe errado")
		for name in seen:check(seen[name]==1 or name=="Baluarte da Forja Viva","nome repetido "+name)
	var first:=Legendaries.roll(Legendaries.COLOSSUS,1,[],10,0.99)
	check(not first.is_empty(),"o primeiro lendario deve cair sempre")
	check(Legendaries.roll(Legendaries.COLOSSUS,1,[first.legendary],10,0.99).is_empty(),"repeticao sem sorte deveria falhar")
	var second:=Legendaries.roll(Legendaries.COLOSSUS,1,[first.legendary],10,0.0)
	check(not second.is_empty() and second.legendary!=first.legendary,"segundo lendario repetido")
	check(Legendaries.roll("orc",1,[],10,0.0).is_empty(),"criatura comum nao da lendario")
	# As pecas assentam em todas as racas disponiveis.
	var db:=root.get_node("RaceDB")
	for race in db.order:
		for sex in ["M","F"]:
			var model:=Model.new();root.add_child(model)
			if not model.setup(race,sex):model.free();continue
			for cls in [0,2,3,4]:
				var items:Dictionary={}
				for slot in ["Ombreiras","Peitoral","Calças","Capa","Arma principal"]:items[slot]=Catalog.fresh({"kind":"equip","slot":slot,"class":cls,"rarity":4,"power":1},true)
				Visual.apply(model,items,STYLES[cls],race,false)
				var part:=model.model_mesh.get_node_or_null("EquippedArmor/Gear_Ombreiras") as MeshInstance3D
				check(part!=null,"%s %s classe %d sem ombreira nova"%[race,sex,cls])
				if part:
					var h:float=Visual.geometry(model.skeleton,model.model_mesh,race)[0].height
					var box:AABB=part.get_aabb()
					var width:float=box.size.length()
					check(is_finite(width) and width>0.0,"%s %s ombreira degenerada"%[race,sex])
			model.free()
	# Regras do jogo: raridade por nivel e arma de duas maos.
	var game=load("res://vale.tscn").instantiate();root.add_child(game);await process_frame
	var low:=0.0;var high:=0.0
	for i in 400:
		low+=game.loot_rarity(false,1,i/400.0);high+=game.loot_rarity(false,15,i/400.0)
	check(high/400.0>low/400.0+0.5,"nivel alto deveria render itens melhores")
	check(game.loot_rarity(false,1,0.0)<=2,"nivel 1 nao deve dar item raro")
	game.nick="Teste Lendario";game.selected_class=0;game.menu=false;game.inventory_save_path=""
	game.equipped_items={"Arma secundária":Legendaries.make(Legendaries.COLOSSUS,0,1)}
	game.bag_items=[Legendaries.make(Legendaries.COLOSSUS,0,0)]
	game.equip_from_bag(0,"Arma principal")
	check(game.equipped_items.has("Arma principal") and not game.equipped_items.has("Arma secundária"),"duas maos deveria soltar o escudo")
	check(game.bag_items.size()==1,"o escudo deveria voltar a bolsa")
	game.equip_from_bag(0,"Arma secundária")
	check(game.equipped_items.has("Arma secundária") and not game.equipped_items.has("Arma principal"),"escudo deveria soltar a arma de duas maos")
	game.bag_items=[];game.equipped_items={}
	var drops:Array=game.item_loot(true,Legendaries.COLOSSUS,7)
	check(drops[0].has("legendary") and drops[0]["class"]==0,"Colosso deveria dar lendario da classe")
	print("PECAS %d, mais pesada %d triangulos"%[assets.size(),heaviest])
	print("GEAR_AND_LOOT_OK" if bad.is_empty() else "FALHAS %d"%bad.size())
	quit(0 if bad.is_empty() else 1)
