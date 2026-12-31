extends SceneTree
## Saves da versao 1 abrem sem perda, racas novas nao mudam o caminho e um
## arquivo corrompido recupera a copia anterior. Usa uma pasta propria.
const Store := preload("res://scripts/save_store.gd")
const FOLDER := "user://test_saves/"

func _initialize(): call_deferred("run")

func clean() -> void:
	var dir := DirAccess.open(FOLDER)
	if not dir: return
	for file in dir.get_files(): dir.remove(file)

func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(FOLDER))
	clean()
	# A lista congelada precisa bater com a que gerou os saves existentes.
	var order: Array=root.get_node("RaceDB").order
	for i in Store.LEGACY_RACES.size(): assert(order.has(Store.LEGACY_RACES[i]))
	var classes: Array=load("res://scripts/combat/class_skills.gd").CLASSES
	for id in Store.LEGACY_CLASSES: assert(classes.has(id))
	# Nome do arquivo como a versao 1 o calculava: velyriano=14, Paladino=1.
	var old := FOLDER+"inventory_"+"auren|14|F|1".sha256_text()+".cfg"
	var cfg := ConfigFile.new()
	var items := [{"name":"Espada de teste","kind":"equip","slot":"Arma principal","class":1,"power":8,"rarity":2}]
	cfg.set_value("inventory","items",items)
	cfg.set_value("inventory","coins",47)
	cfg.set_value("progress","xp",350)
	assert(cfg.save(old)==OK)
	var original := FileAccess.get_file_as_string(old)
	var path := Store.character_path(" Auren ","velyriano","F","Paladino",FOLDER)
	var loaded := Store.read(path)
	assert(loaded!=null and loaded.get_value("inventory","coins")==47 and loaded.get_value("progress","xp")==350)
	assert(loaded.get_value("inventory","items")==items and loaded.get_value("save","version")==Store.VERSION)
	assert(FileAccess.get_file_as_string(old)==original,"O save antigo deve ficar intacto")
	# Outro personagem nao herda nada; raca futura funciona sem save antigo.
	assert(Store.read(Store.character_path("auren","velyriano","F","Mago",FOLDER))==null)
	assert(Store.read(Store.character_path("auren","ogro","M","Xamã",FOLDER))==null)
	# Progresso novo nao e sobrescrito por uma segunda migracao.
	loaded.set_value("inventory","coins",90)
	assert(Store.write(path,loaded)==OK)
	assert(Store.character_path("auren","velyriano","F","Paladino",FOLDER)==path)
	assert(Store.read(path).get_value("inventory","coins")==90)
	# Arquivo cortado: volta a copia anterior em vez de zerar o personagem.
	var broken := FileAccess.open(path,FileAccess.WRITE)
	broken.store_string("[inventory]\nitems=[{")
	broken.close()
	var recovered := Store.read(path)
	assert(recovered!=null and recovered.get_value("inventory","coins")==47)
	clean()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FOLDER))
	print("SAVE_MIGRATION_OK")
	quit()
