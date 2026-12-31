extends RefCounted
## Stable identity and visual metadata, independent of inventory index.
const STYLES:=["Placas","Placas","Tecido","Malha","Couro","Tecido","Tecido","Couro"]
const SET_NAMES:=["Desgastado","de Ferro","da Guarda","do Juramento","da Fortaleza","do Sol Partido","do Eclipse"]
const WEAPON_LABELS:={"sword_A":"Espada","sword_C":"Espada rúnica","hammer_A":"Martelo","axe_A":"Machado","dagger_A":"Adaga","shield_A":"Escudo","shield_bastion":"Escudo de Bastião","shield_tower":"Escudo de Torre","staff_A":"Cajado","staff_B":"Cajado","wand_A":"Varinha","bow_A_withString":"Arco"}
const WEAPON_ASSETS:={"sword_A":"medieval-longsword","sword_C":"runic-fantasy-sword","hammer_A":"medieval-war-hammer","shield_A":"heraldic-shield","dagger_A":"short-crossguard-sword"}
# Explicit library entries retain their original mesh identity.
const LIBRARY_WEAPONS:={"sword_longsword":"Espada longa","sword_runic":"Espada rúnica antiga","sword_viking":"Espada viking","sword_viking_helix":"Espada helicoidal viking","sword_epee":"Espada nórdica","sword_training":"Espada de madeira","dagger_crossguard":"Espada curta","dagger_misericordia":"Misericórdia","hammer_medieval":"Martelo de guerra medieval","shield_heraldic":"Escudo heráldico","shield_knight":"Escudo de cavaleiro","shield_kite":"Escudo lágrima","shield_round":"Escudo redondo viking"}
const LIBRARY_ASSETS:={"sword_longsword":"medieval-longsword","sword_runic":"runic-fantasy-sword","sword_viking":"viking-sword","sword_viking_helix":"viking-sword-helicoidal","sword_epee":"epee-viking","sword_training":"wooden-training-sword","dagger_crossguard":"short-crossguard-sword","dagger_misericordia":"knight-misericordia","hammer_medieval":"medieval-war-hammer","shield_heraldic":"heraldic-shield","shield_knight":"knight-shield","shield_kite":"medieval-shield-kite","shield_round":"viking-round-shield"}
const KAYKIT_KEYS:=["sword_A","sword_C","hammer_A","axe_A","dagger_A","shield_A","staff_A","staff_B","wand_A","bow_A_withString"]
const STUFFIN_ARMOR:={"knight-breastplate":["Peitoral","Calças","Cinto","Ombreiras"],"knight-breastplate-legendary":["Peitoral","Calças","Cinto","Ombreiras"],"boss-knight-pauldrons":["Peitoral","Calças","Cinto","Ombreiras"],"knight-pauldrons":["Ombreiras"],"knight-great-helm":["Capacete"],"dwarven-helmet-hammered":["Capacete"],"knight-gauntlets":["Luvas","Munhequeiras"],"steel-greaves":["Botas"]}
const SEA_ARMOR:={"breastplate":["Peitoral"],"plate":["Peitoral","Calças","Ombreiras","Munhequeiras"],"half_plate":["Peitoral","Calças","Ombreiras","Munhequeiras"],"chain_mail":["Peitoral","Calças","Ombreiras","Munhequeiras"],"chain_shirt":["Peitoral"],"ring_mail":["Peitoral"],"scale_mail":["Peitoral"],"splint":["Peitoral"],"hide":["Peitoral"],"leather":["Peitoral"],"studded_leather":["Peitoral"],"padded":["Peitoral"],"helmet":["Capacete"],"leather_cap":["Capacete"],"sabatons":["Botas"],"boots":["Botas"],"gauntlets":["Luvas"],"gloves":["Luvas"],"cape":["Capa"]}
const LOOT_WEAPONS:=[["sword_A","axe_A","hammer_A"],["hammer_A","sword_A"],["wand_A","dagger_A","staff_A"],["axe_A","dagger_A"],["dagger_A","sword_A"],["wand_A","dagger_A","staff_B"],["wand_A","dagger_A"],["staff_A","dagger_A"]]

## Item novo do mundo (saque, loja, forja) com a peca pintada do seu nivel.
static func fresh(item:Dictionary,generated:=false)->Dictionary:
	item=enrich(item,generated)
	if item.get("kind")!="equip":return item
	preload("res://scripts/characters/gear_art.gd").dress(item,style(item),str(item.get("weapon_key","")))
	item.erase("item_id")
	return enrich(item)

static func library_entries(classes:int)->Array:
	var out:Array=[]
	for cls in classes:
		for key in LIBRARY_WEAPONS:
			var shield:bool=str(key).begins_with("shield")
			if shield and cls not in [0,1]:continue
			if not shield and cls not in [0,1,3,4]:continue
			out.append(enrich({"kind":"equip","class":cls,"slot":"Arma secundária" if shield else "Arma principal","name":LIBRARY_WEAPONS[key]+" • Stuffin3D","rarity":3,"power":8,"price":10,"weapon_key":key,"model_source":"Stuffin3D","model_asset":LIBRARY_ASSETS[key]}))
		for key in KAYKIT_KEYS:
			var shield:bool=str(key).begins_with("shield")
			if shield and cls not in [0,1]:continue
			if str(key).begins_with("bow") and cls!=3:continue
			out.append(enrich({"kind":"equip","class":cls,"slot":"Arma secundária" if shield else ("Arma à distância" if str(key).begins_with("bow") else "Arma principal"),"name":WEAPON_LABELS[key]+" • KayKit ("+key+")","rarity":3,"power":8,"price":10,"weapon_key":key,"model_source":"KayKit","model_asset":key}))
		if cls in [0,1]:
			for asset in STUFFIN_ARMOR:
				for slot in STUFFIN_ARMOR[asset]:
					out.append(enrich({"kind":"equip","class":cls,"slot":slot,"name":slot+" • "+str(asset).replace("-"," ")+" • Stuffin3D","rarity":3,"power":8,"price":10,"model_source":"Stuffin3D","model_asset":asset}))
		for variant in SEA_ARMOR:
			var allowed:Array= [0,1] if variant in ["breastplate","plate","half_plate","splint","sabatons","gauntlets"] else ([0,1,3] if variant in ["chain_mail","chain_shirt","ring_mail","scale_mail","helmet"] else ([3,4,7] if variant in ["hide","leather","studded_leather","leather_cap"] else range(classes)))
			if cls not in allowed:continue
			for slot in SEA_ARMOR[variant]:
				out.append(enrich({"kind":"equip","class":cls,"slot":slot,"name":slot+" • "+str(variant).replace("_"," ")+" • Seahill","rarity":2,"power":6,"price":10,"model_source":"Seahill","model_asset":variant}))
	return out

static func weapon_key(item:Dictionary)->String:
	if item.get("model_source","") in ["Stuffin3D","KayKit"] and item.get("weapon_key","") in (LIBRARY_WEAPONS.keys()+KAYKIT_KEYS):return str(item.weapon_key)
	if item.get("weapon_key","") in WEAPON_LABELS and item.get("weapon_key")!="shield_A":return str(item.weapon_key)
	if item.get("weapon_key","")=="shield_A":return shield_variant(item)
	var cls:=clampi(int(item.get("class",0)),0,7)
	var name:=str(item.get("name","")).to_lower()
	var slot:=str(item.get("slot",""))
	if slot=="Arma à distância":return "bow_A_withString"
	if "escudo" in name:return shield_variant(item)
	if "martelo" in name:return "hammer_A"
	if "machado" in name:return "axe_A"
	if "adaga" in name:return "dagger_A"
	if "arco" in name:return "bow_A_withString"
	if "espada" in name:return "sword_C" if int(item.get("rarity",1))>=3 else "sword_A"
	if "cajado" in name:return "staff_B" if cls==5 else "staff_A"
	if slot=="Arma secundária":return shield_variant(item) if cls in [0,1] else "dagger_A"
	return ["sword_A","hammer_A","staff_A","bow_A_withString","dagger_A","staff_B","wand_A","staff_A"][cls]
static func shield_variant(item:Dictionary)->String:
	var rank:=int(item.get("rarity",1))
	return "shield_tower" if rank>=4 else ("shield_bastion" if rank>=2 else "shield_A")
static func is_weapon(slot:String)->bool:return slot.begins_with("Arma")
static func style(item:Dictionary)->String:return STYLES[clampi(int(item.get("class",0)),0,7)]
static func plate_set(item:Dictionary)->String:
	var explicit:=str(item.get("visual_set",""))
	if explicit in ["knight-breastplate","knight-breastplate-legendary","boss-knight-pauldrons"]:return explicit
	var rarity:=int(item.get("rarity",1))
	return "boss-knight-pauldrons" if rarity>=4 else ("knight-breastplate-legendary" if rarity==3 else "knight-breastplate")
static func sleeve_mode(item:Dictionary)->String:
	var explicit:=str(item.get("sleeve",""))
	if explicit in ["short","long"]:return explicit
	var label:=str(item.get("name","")).to_lower()
	if "manga longa" in label:return "long"
	if "manga curta" in label:return "short"
	return "long" if style(item) in ["Tecido","Malha"] else "short"

static func enrich(item:Dictionary,generated:=false)->Dictionary:
	if item.get("kind")!="equip":return item
	var slot:=str(item.get("slot",""))
	if slot=="Camisa":slot="Peitoral";item["slot"]=slot
	var rarity:=clampi(int(item.get("rarity",1)),0,6)
	if is_weapon(slot):
		item["weapon_key"]=weapon_key(item)
		item["visual_id"]=item.weapon_key+"_"+str(rarity)
	else:
		if style(item)=="Placas":item["visual_set"]=plate_set(item)
		if slot in ["Peitoral","Camisa"]:
			if generated and not item.has("sleeve"):item["sleeve"]="long" if randi()%2==0 else "short"
			else:item["sleeve"]=sleeve_mode(item)
		item["visual_id"]=str(item.get("visual_set",style(item)))+"|"+slot+"|"+str(rarity)+"|"+str(item.get("class",0))
	if slot in ["Peitoral","Camisa"]:item["visual_id"]+="|"+item.sleeve
	if item.has("model_asset"):item["visual_id"]+="|"+str(item.model_source)+"|"+str(item.model_asset)
	if generated:
		var label:String=WEAPON_LABELS.get(item.get("weapon_key",""),slot.trim_suffix(" 1").trim_suffix(" 2"))
		item["name"]=label+" "+SET_NAMES[rarity]
		if slot in ["Peitoral","Camisa"]:item["name"]+=" • Manga longa" if item.sleeve=="long" else " • Manga curta"
	if not item.has("item_id"):item["item_id"]=(str(item.visual_id)+"|"+slot+"|"+str(item.get("class",0))+"|"+str(item.get("name",""))).sha256_text().substr(0,20)
	return item

## Enumerate each available class/slot/rarity and the existing weapon models.
static func test_catalog(slots:Array,classes:int)->Array:
	var list:Array=library_entries(classes)
	for cls in classes:
		for rank in SET_NAMES.size():
			for slot in slots:
				var variants:Array=["short","long"] if slot=="Peitoral" else [""]
				for sleeve in variants:
					var item:Dictionary={"kind":"equip","slot":slot,"class":cls,"rarity":rank,"power":(rank+1)*2,"price":(rank+1)*5}
					if sleeve!="":item["sleeve"]=sleeve
					if slot in ["Arma principal","Luvas","Munhequeiras"]:item["parry"]=float(rank+1)*0.5
					if slot in ["Arma secundária","Peitoral"] and cls in [0,1]:item["block"]=float(rank+1)*0.75
					list.append(enrich(item,true))
			var keys:Array=["sword_A","sword_C","hammer_A","axe_A","dagger_A"] if cls in [0,1] else (["bow_A_withString","axe_A","dagger_A"] if cls==3 else (["dagger_A","sword_A"] if cls==4 else ["staff_A","staff_B","wand_A","dagger_A"]))
			if cls in [0,1]:keys.append_array(["shield_A","shield_bastion","shield_tower"])
			for key in keys:
				var slot:="Arma secundária" if str(key).begins_with("shield") else ("Arma à distância" if str(key).begins_with("bow") else "Arma principal")
				list.append(enrich({"kind":"equip","slot":slot,"class":cls,"rarity":rank,"power":(rank+1)*2,"price":(rank+1)*5,"weapon_key":key},true))
	# Pecas pintadas do Mythoria: um exemplo por classe, encaixe e acabamento.
	for cls in classes:
		for rank in [1,3,4]:
			for slot in ["Ombreiras","Capa","Peitoral","Calças","Luvas","Botas","Cinto"]:
				list.append(fresh({"kind":"equip","slot":slot,"class":cls,"rarity":rank,"power":(rank+1)*2,"price":(rank+1)*5},true))
			for key in LOOT_WEAPONS[cls]:
				list.append(fresh({"kind":"equip","slot":"Arma principal","class":cls,"rarity":rank,"power":(rank+1)*2,"price":(rank+1)*5,"weapon_key":key},true))
	list.append_array(load("res://scripts/combat/legendaries.gd").all_items())
	# Explicit merchant and crafted items alongside generated loot.
	var apprentice:=["Espada de treino","Espada de aprendiz","Cajado de aprendiz","Arco de aprendiz","Adaga de aprendiz","Cajado devoto","Cajado sombrio","Cajado da floresta"]
	var upgraded:=["Espada de ferro","Espada de ferro polido","Cajado de mago","Arco reforçado","Adaga de ferro","Cajado sagrado","Cajado do abismo","Cajado ancestral"]
	var class_names:=["Guerreiro","Paladino","Mago","Caçador","Ladino","Sacerdote","Bruxo","Druida"]
	for cls in classes:
		for grade in [0,1]:
			list.append(enrich({"name":apprentice[cls] if grade==0 else upgraded[cls],"kind":"equip","slot":"Arma à distância" if cls==3 else "Arma principal","class":cls,"power":3+grade*4,"rarity":1+grade,"price":5+grade*5}))
			list.append(enrich({"name":("Arma de bronze" if grade==0 else "Arma de ferro")+" • "+class_names[cls],"kind":"equip","slot":"Arma principal","class":cls,"power":6+grade*4,"rarity":1+grade,"price":10+grade*5}))
		if cls in [0,1]:list.append(enrich({"name":"Escudo de madeira","kind":"equip","slot":"Arma secundária","class":cls,"power":2,"block":1.5,"rarity":1,"price":6}))
	list.append({"name":"Poção de vida","kind":"consume","rarity":1,"power":45,"price":4})
	list.append({"name":"Fragmento rúnico","kind":"material","rarity":2,"power":0,"price":6})
	list.append({"name":"Bolsa de 12 espaços","kind":"bag","rarity":1,"power":0,"price":30})
	for key in {"herb":"Erva-dourada","copper":"Minério de cobre","tin":"Minério de estanho","iron":"Minério de ferro","copper_bar":"Barra de cobre","bronze_bar":"Barra de bronze","iron_bar":"Barra de ferro"}:
		var names:Dictionary={"herb":"Erva-dourada","copper":"Minério de cobre","tin":"Minério de estanho","iron":"Minério de ferro","copper_bar":"Barra de cobre","bronze_bar":"Barra de bronze","iron_bar":"Barra de ferro"}
		list.append({"name":names[key],"kind":"material","resource_key":key,"icon_key":key,"rarity":1,"power":0,"price":1})
	var distinct:Dictionary={}
	for item in list:distinct[JSON.stringify(item)]=item
	return distinct.values()
