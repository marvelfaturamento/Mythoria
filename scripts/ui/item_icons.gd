extends RefCounted
## Original illustrated inventory icons. Cached, no external textures needed.
const Catalog=preload("res://scripts/characters/item_catalog.gd")
const Portraits=preload("res://scripts/ui/item_portraits.gd")
static var cache: Dictionary = {}
static var portraits:Dictionary={}
static var studio:Node


static func icon(key: String,variant:String="") -> Texture2D:
	var cache_key:=key+"|"+variant
	if cache.has(cache_key): return cache[cache_key]
	var palette := {"potion":"#cf443d","rune":"#9b72ed","herb":"#79c76b","copper":"#cd8456","tin":"#a4c4d0","iron":"#8c95a3","copper_bar":"#d49359","bronze_bar":"#d2aa65","iron_bar":"#9caac2","gold":"#eac45b" }
	var color: String = palette.get(key,"#88a8be")
	var gem:="#62b6c7"
	if not variant.is_empty():
		var tones:=["#9b9b96","#c6b28f","#72bd9c","#649cdb","#bd82e0","#e8a65f","#e36c77"]
		var parts:=variant.split("|")
		var tier:=clampi(int(parts[0]),0,6)
		color=tones[tier]
		var gems:=["#67bcb6","#d07b49","#7fabee","#d5bc60","#bb86e3","#8cd5b0","#df737f","#88b4e1"]
		gem=gems[posmod((int(parts[1]) if parts.size()>1 else 0)+tier,gems.size())]

	var art := ""
	match key:
		"potion":
			art = '<path d="M25 9h14v14l11 12q11 18-5 23H19Q3 53 14 35l11-12Z" fill="#9da9c0" stroke="#e0f4ff" stroke-width="2"/><path d="M15 39q17-8 34 0l3 9q0 9-20 9T12 48Z" fill="url(#g)"/><rect x="23" y="5" width="18" height="12" rx="3" fill="#a8753d" stroke="#e1bd7f" stroke-width="2"/><path d="M20 36q-5 10 0 15" stroke="#fff" stroke-opacity=".8" stroke-width="3" fill="none"/>'
		"rune":
			art = '<path d="M19 8 45 5 56 28 44 55 20 59 7 34Z" fill="url(#g)" stroke="#dabaff" stroke-width="2"/><path d="m32 13 17 18-16 19-17-19Zm0 0v37m-16-19h33" fill="none" stroke="#f4dcff" stroke-width="3"/><path d="m19 8 13 5-12 46" fill="#fff" opacity=".17"/>'
		"herb":
			art = '<path d="M20 57Q35 35 39 8M28 44 12 17M34 35 54 18" stroke="#e1c573" stroke-width="3" fill="none"/><path d="M30 36Q9 36 10 14Q31 14 30 36M37 27Q30 9 47 5Q57 23 37 27M34 44Q43 23 59 27Q53 45 34 44M24 49Q7 48 6 32Q27 32 24 49" fill="url(#g)" stroke="#d5e6aa" stroke-width="1.3"/><circle cx="45" cy="13" r="5" fill="#f4d76d"/>'
		"copper","tin","iron":
			art = '<path d="M5 41 14 17 35 8 53 21 60 42 43 56 18 58Z" fill="#464b51" stroke="#b2afaa" stroke-width="2"/><path d="m14 17 21-9 18 13-15 13-22-3Zm24 17 15-13 7 21-17 14Zm-33 7 11-10 22 3 5 22-25 2Z" fill="url(#g)" stroke="#6a6468" stroke-width="1.5"/><path d="M20 20 30 14 39 20 29 25M45 39l8-6 2 9-9 8" fill="#fff" opacity=".55"/>'
		"copper_bar","bronze_bar","iron_bar":
			art = '<path d="m7 25 15-12h29l8 12-11 25H5Z" fill="url(#g)" stroke="#e1c7a2" stroke-width="2"/><path d="m7 25 15-12h29l8 12-37 6Z" fill="#fff" opacity=".32"/><path d="m5 50 17-19 37-6-11 25Z" fill="#161923" opacity=".28"/><path d="M18 41h24" stroke="#fff" opacity=".35" stroke-width="2"/>'
		"gold":
			art = '<ellipse cx="28" cy="39" rx="20" ry="15" fill="#835315" stroke="#f2cc71" stroke-width="2"/><ellipse cx="34" cy="28" rx="20" ry="17" fill="url(#g)" stroke="#ffe6a2" stroke-width="2"/><ellipse cx="34" cy="28" rx="14" ry="11" fill="none" stroke="#84601c" stroke-width="2"/><path d="M34 19v18m-7-13h13l-13 8h13" stroke="#ffe6a2" fill="none" stroke-width="2"/>'
		"sword","dagger":
			art = '<path d="m14 47 28-36 14-6-4 15-29 34Z" fill="url(#g)" stroke="#e8e9ef" stroke-width="2"/><path d="m42 11-26 39" stroke="#fff" stroke-width="2" opacity=".7"/><path d="m9 37 20 19-5 5L4 42Z" fill="#c8934b" stroke="#f5d38a" stroke-width="1.5"/><path d="m16 48-9 11" stroke="#80513d" stroke-width="7" stroke-linecap="round"/>'
		"hammer":
			art = '<path d="m15 54 26-37" stroke="#76503b" stroke-width="9" stroke-linecap="round"/><path d="m22 9 14-5 23 16-9 14-23-16Z" fill="url(#g)" stroke="#dbe2eb" stroke-width="2"/><path d="m27 12 22 15" stroke="#edf1f4" stroke-width="3"/>'
		"axe":
			art = '<path d="m12 55 28-42" stroke="#885c3b" stroke-width="7" stroke-linecap="round"/><path d="M25 9 44 4 58 21 45 35 32 26 36 17Z" fill="url(#g)" stroke="#eef1ef" stroke-width="2"/>'
		"shield":
			art = '<path d="M9 12 32 5 55 12v24Q50 49 32 59 14 49 9 36Z" fill="url(#g)" stroke="#e5c38b" stroke-width="3"/><path d="M32 10v43M14 20h36" stroke="#d1ab72" stroke-width="3"/><path d="m32 19 10 12-10 12-10-12Z" fill="#e1b660" stroke="#fff1c6"/>'
		"bow":
			art = '<path d="M12 7Q60 5 54 53L12 7" fill="none" stroke="#d1a06a" stroke-width="5"/><path d="M12 7 54 53" stroke="#e7dec8" stroke-width="1.5"/><path d="M8 53 54 11m-12 3 12-3-2 13" stroke="#c5e0e8" stroke-width="3" fill="none"/>'
		"staff":
			art = '<path d="m13 58 30-40" stroke="#b98d56" stroke-width="6" stroke-linecap="round"/><path d="m43 7 11 10-9 12-11-12Z" fill="#ad7cf2" stroke="#f0d9ff" stroke-width="2"/><path d="m34 17-3-10 10-2m13 12 5 10-10 4" stroke="#d8b175" fill="none" stroke-width="3"/>'
		"helmet":
			art = '<path d="M9 35Q9 8 32 7q23 1 23 28v16l-13 6-10-15-10 15L9 51Z" fill="url(#g)" stroke="#dee2e8" stroke-width="2"/><path d="M14 31h36v8H14Z" fill="#1b2433"/><path d="M32 8v23" stroke="#ebce8a" stroke-width="3"/><path d="M16 23q3-9 12-11" stroke="#fff" stroke-opacity=".5" fill="none" stroke-width="2"/>'
		"shirt":
			art = '<path d="m8 15 15-8 9 8 9-8 15 8 6 17-14 6-4-8v27H20V30l-4 8-14-6Z" fill="url(#g)" stroke="#c9c0ab" stroke-width="2"/><path d="M24 10q8 13 16 0M21 39h22" stroke="#eee0c3" stroke-width="2" fill="none"/>'
		"tabard":
			art = '<path d="m17 7 15 8 15-8-2 27 8 23-21-7-21 7 8-23Z" fill="url(#g)" stroke="#d4b779" stroke-width="2"/><path d="m32 20 8 8-8 17-8-17Z" fill="#e4c382" stroke="#f6deab" stroke-width="1.5"/>'
		"armor":
			art = '<path d="m8 16 13-9 11 10 11-10 13 9 5 15-13 6-4 21H20l-4-21L3 31Z" fill="url(#g)" stroke="#c8c5bc" stroke-width="2"/><path d="M20 18 32 25 44 18 41 40 32 47 23 40Z" fill="#273d55" stroke="#d5b277" stroke-width="2"/><path d="M32 25v22" stroke="#e4c988" stroke-width="2"/>'
		"shoulders":
			art = '<path d="M5 28 13 12 27 18 30 42 12 53 5 45ZM59 28 51 12 37 18 34 42 52 53 59 45Z" fill="url(#g)" stroke="#e1c18d" stroke-width="2"/><path d="m7 30 17-10m33 10-17-10M9 39l17-9m29 9-17-9" stroke="#d9e5ec" stroke-width="2"/>'
		"boots":
			art = '<path d="M10 8h17v34l-9 12H5V43l5-7ZM35 8h17v30l7 5v11H44L35 42Z" fill="url(#g)" stroke="#d7c29f" stroke-width="2"/><path d="M10 20h17m8 0h17M10 28h17m8 0h17" stroke="#292d38" stroke-width="4"/>'
		"bracer":
			art = '<path d="m8 9 20 6-3 35-19 5 3-27Zm48 0-20 6 3 35 19 5-3-27Z" fill="url(#g)" stroke="#d5c6a8" stroke-width="2"/><path d="m8 22 19 5M7 40l19-3m31-15-19 5m20 13-19-3" stroke="#e4c489" stroke-width="3"/>'
		"gloves":
			art = '<path d="m9 56-3-23 2-15 5 1 2 12 2-21 5-1 1 19 3-18 5 2v22l-5 22Z" fill="url(#g)" stroke="#d2baa1" stroke-width="2"/><path d="m38 56-5-22V12l5-2 3 18 1-19 5 1 2 21 2-12 5-1 2 15-3 23Z" fill="url(#g)" stroke="#d2baa1" stroke-width="2"/><path d="M8 44h19m10 0h19" stroke="#cfad65" stroke-width="3"/>'
		"belt":
			art = '<path d="M5 22h54v20H5Z" fill="#87563d" stroke="#e1bd8d" stroke-width="2"/><rect x="22" y="17" width="20" height="30" rx="3" fill="#d9b66d" stroke="#ffdf93" stroke-width="2"/><rect x="27" y="23" width="10" height="18" rx="2" fill="#392e24"/>'
		"pants":
			art = '<path d="M13 7h38l5 49H36l-4-29-4 29H8Z" fill="url(#g)" stroke="#c8c5b8" stroke-width="2"/><path d="M13 17h38M32 19v8M16 26 13 50m35-24 3 24" stroke="#283e54" stroke-width="3"/>'
		"cape":
			art = '<path d="M22 8h20l13 49-23-7-23 7Z" fill="#8b4967" stroke="#edbc9a" stroke-width="2"/><path d="m25 13-8 35m15-36v36m7-35 8 35" stroke="#d6829b" stroke-width="2" fill="none"/>'
		"necklace":
			art = '<path d="M8 6q3 38 24 43Q53 44 56 6" fill="none" stroke="#d9b76b" stroke-width="3"/><path d="m32 30 11 13-11 15-11-15Z" fill="#62b6c7" stroke="#ffdfa3" stroke-width="3"/>'
		"ring":
			art = '<ellipse cx="32" cy="36" rx="19" ry="19" fill="none" stroke="#d2a959" stroke-width="8"/><ellipse cx="32" cy="35" rx="19" ry="19" fill="none" stroke="#fff0b7" stroke-width="2"/><path d="m21 15 11-9 11 9-11 13Z" fill="#62b6c7" stroke="#c9f6fa" stroke-width="2"/>'
		_: art = '<path d="M12 14 32 6 52 14 57 42 32 58 7 42Z" fill="url(#g)" stroke="#e2c283" stroke-width="2"/><path d="M12 14 32 24 52 14M32 24v34" stroke="#e6cc98" stroke-width="2" fill="none"/>'
	art=art.replace("#62b6c7",gem)
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 64 64"><defs><linearGradient id="g" x1="0" y1="0" x2="1" y2="1"><stop stop-color="%s"/><stop offset="1" stop-color="#263143"/></linearGradient></defs>%s</svg>'%[color,art]
	var im := Image.new()
	if im.load_svg_from_string(svg)!=OK: return null
	var texture := ImageTexture.create_from_image(im)
	cache[cache_key]=texture
	return texture

static func key_for(item: Dictionary) -> String:
	if item.has("icon_key"): return str(item.icon_key)
	if item.get("kind")=="consume": return "potion"
	if item.get("kind")=="material": return "rune"
	var slot := str(item.get("slot",""))
	if slot.begins_with("Anel"): return "ring"
	if slot.begins_with("Amuleto"): return "necklace"
	if Catalog.is_weapon(slot):
		var key:=Catalog.weapon_key(item)
		for prefix in ["hammer","axe","shield","staff","wand","bow","dagger","sword"]:
			if key.begins_with(prefix):return "staff" if prefix=="wand" else prefix

	return str({"Capacete":"helmet","Colar":"necklace","Ombreiras":"shoulders","Capa":"cape","Peitoral":"armor","Camisa":"shirt","Munhequeiras":"bracer","Tabardo":"tabard","Luvas":"gloves","Cinto":"belt","Calças":"pants","Botas":"boots","Arma secundária":"shield","Arma à distância":"bow"}.get(slot,"chest"))



static func for_item(item:Dictionary,owner:Node)->Texture2D:
	var custom:=str(item.get("icon_path",""))
	if not custom.is_empty() and ResourceLoader.exists(custom,"Texture2D"):
		var art:=load(custom) as Texture2D
		if art:return art
	if item.get("kind")!="equip":return icon(key_for(item))
	var metadata:=Catalog.enrich(item.duplicate())
	var variant:="%d|%d"%[int(item.get("rarity",1)),int(item.get("class",0))]
	var base:=icon(key_for(metadata),variant)
	var slot:=str(item.get("slot",""))
	if not item.has("model_asset") and not Catalog.is_weapon(slot) and (Catalog.style(item)!="Placas" or slot not in ["Peitoral","Ombreiras","Calças","Cinto","Luvas","Munhequeiras","Botas","Capacete"]):return base
	if not is_instance_valid(owner) or not owner.is_inside_tree() or DisplayServer.get_name()=="headless":return base
	# Sharing one rendered thumbnail per actual model avoids thousands
	# of GPU textures when many stat rolls use the same equipment art.
	var id:=str(metadata.visual_id)
	if Catalog.is_weapon(slot):
		var weapon:=Catalog.weapon_key(item)
		if Catalog.WEAPON_ASSETS.has(weapon):id=weapon
	elif Catalog.style(item)=="Placas":
		id=Catalog.plate_set(metadata)+"|"+slot
		if slot in ["Luvas","Munhequeiras","Botas","Capacete"]:id="plate|"+slot
	if item.has("model_asset"):
		var state:=owner.get_node_or_null("/root/GameState")
		metadata["portrait_race"]=state.selected_race if state else "humano"
		id=str(item.model_source)+"|"+str(item.model_asset)+"|"+slot+"|"+str(metadata.portrait_race)
	if portraits.has(id):return portraits[id]
	var texture:=ImageTexture.create_from_image(base.get_image())
	if portraits.size()>=192:portraits.erase(portraits.keys()[0])
	portraits[id]=texture
	if not is_instance_valid(studio):
		studio=Portraits.new()
		owner.get_tree().root.add_child.call_deferred(studio)
	studio.enqueue(metadata,texture)
	return texture
