extends RefCounted
## Stable identity and visual metadata, independent of inventory index.
const STYLES:=["Placas","Placas","Tecido","Malha","Couro","Tecido","Tecido","Couro"]
const SET_NAMES:=["Desgastado","de Ferro","da Guarda","do Juramento","da Fortaleza","do Sol Partido","do Eclipse"]
const WEAPON_LABELS:={"sword_A":"Espada","sword_C":"Espada rúnica","hammer_A":"Martelo","axe_A":"Machado","dagger_A":"Adaga","shield_A":"Escudo","shield_bastion":"Escudo de Bastião","shield_tower":"Escudo de Torre","staff_A":"Cajado","staff_B":"Cajado","wand_A":"Varinha","bow_A_withString":"Arco"}
const WEAPON_ASSETS:={"sword_A":"medieval-longsword","sword_C":"runic-fantasy-sword","hammer_A":"medieval-war-hammer","shield_A":"heraldic-shield","dagger_A":"short-crossguard-sword"}
static func weapon_key(item:Dictionary)->String:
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
	if generated:
		var label:String=WEAPON_LABELS.get(item.get("weapon_key",""),slot.trim_suffix(" 1").trim_suffix(" 2"))
		item["name"]=label+" "+SET_NAMES[rarity]
		if slot in ["Peitoral","Camisa"]:item["name"]+=" • Manga longa" if item.sleeve=="long" else " • Manga curta"
	if not item.has("item_id"):item["item_id"]=(str(item.visual_id)+"|"+str(item.get("name",""))).sha256_text().substr(0,20)
	return item
