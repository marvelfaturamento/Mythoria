extends Node
## Banco de dados de raças (autoload "RaceDB"), orientado a dados: data/races/races.json

const DATA_PATH := "res://data/races/races.json"

var races: Dictionary = {}
var order: Array[String] = []


func _ready() -> void:
	var text := FileAccess.get_file_as_string(DATA_PATH)
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("RaceDB: não foi possível ler " + DATA_PATH)
		return
	races = parsed.get("races", {})
	for id in parsed.get("order", []):
		order.append(String(id))


func get_race(id: String) -> Dictionary:
	return races.get(id, {})


static func model_path(id: String, sex: String) -> String:
	# Os arquivos exportados pelo Blender têm o mesmo nome no editor e no jogo.
	var custom := custom_model_path(id, sex)
	if not custom.is_empty() and (FileAccess.file_exists(custom) or ResourceLoader.exists(custom)):
		return custom
	return prototype_model_path(id, sex)


static func prototype_model_path(id: String, sex: String) -> String:
	var path := "res://assets/Mythoria_%s_%s_Rig.glb" % [id, sex]
	if FileAccess.file_exists(path) or ResourceLoader.exists(path):
		return path
	return "res://assets/characters/%s/%s_%s.glb" % [id, id, sex]


static func custom_model_path(id: String, sex: String) -> String:
	# New rigged-only imports override prototypes automatically; no individual animation work.
	var rigged := "res://assets/characters/%s/%s_%s_rigged.glb" % [id,id,sex]
	if FileAccess.file_exists(rigged) or ResourceLoader.exists(rigged):
		return rigged
	if id == "corvo" and sex == "M":
		return "res://assets/characters/corvo/corvo_M_marrow.glb"
	if id == "kitsune" and sex == "M":
		return "res://assets/characters/kitsune/runtime_model/kitsune_M.gltf"
	return ""


static func model_exists(id: String, sex: String) -> bool:
	var path := model_path(id, sex)
	return FileAccess.file_exists(path) or ResourceLoader.exists(path)


## Altura em metros (a versão feminina é 7% menor, igual ao script do Blender).
func height_of(id: String, sex: String) -> float:
	var h: float = get_race(id).get("height", 1.8)
	return h * (0.93 if sex == "F" else 1.0)
