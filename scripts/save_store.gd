extends RefCounted
## Arquivos de personagem identificados por nomes estaveis (raca e classe em
## texto), nao pela posicao nas listas: inserir uma raca ou classe nova nunca
## pode separar um jogador do seu progresso.
const VERSION := 2
const FOLDER := "user://"
## Ordem usada pelos saves da versao 1. Congelada: nao acompanhar races.json.
const LEGACY_RACES := ["dragonide","anao","orc","lupareo","kitsune","minotauro","driade","golem","vampiro","corvo","felino","atlante","humano","elfa_noturna","velyriano"]
const LEGACY_CLASSES := ["Guerreiro","Paladino","Mago","Caçador","Ladino","Sacerdote","Bruxo","Druida"]

static func _clean(nick) -> String:
	return str(nick).strip_edges().to_lower()

static func _legacy_path(nick,race_id: String,sex: String,class_id: String,folder := FOLDER) -> String:
	var race := LEGACY_RACES.find(race_id)
	var role := LEGACY_CLASSES.find(class_id)
	if race<0 or role<0: return ""
	return folder+"inventory_"+("%s|%s|%s|%s"%[_clean(nick),race,sex,role]).sha256_text()+".cfg"

## Caminho atual do personagem. Na primeira vez, copia o save antigo; o
## arquivo original permanece como copia de seguranca.
static func character_path(nick,race_id: String,sex: String,class_id: String,folder := FOLDER) -> String:
	var path := folder+"character_"+("%s|%s|%s|%s"%[_clean(nick),race_id,sex,class_id]).sha256_text()+".cfg"
	if not FileAccess.file_exists(path) and not FileAccess.file_exists(path+".bak"):
		var old := _legacy_path(nick,race_id,sex,class_id,folder)
		if not old.is_empty() and FileAccess.file_exists(old):
			var cfg := ConfigFile.new()
			if cfg.load(old)==OK and write(path,cfg)!=OK: push_warning("Falha ao migrar o save antigo: "+old)
	return path

## Le o save; se o principal estiver ausente ou corrompido, usa o anterior.
static func read(path: String) -> ConfigFile:
	for candidate in [path,path+".bak"]:
		if not FileAccess.file_exists(candidate): continue
		var cfg := ConfigFile.new()
		if cfg.load(candidate)==OK and not cfg.get_sections().is_empty(): return cfg
		push_warning("Save ilegivel, tentando a copia anterior: "+candidate)
	return null

## Grava ao lado e so entao troca: queda de energia nao deixa meio arquivo.
static func write(path: String,cfg: ConfigFile) -> Error:
	cfg.set_value("save","version",VERSION)
	var temporary := path+".tmp"
	var error := cfg.save(temporary)
	if error!=OK: return error
	if FileAccess.file_exists(path):
		if FileAccess.file_exists(path+".bak"): DirAccess.remove_absolute(ProjectSettings.globalize_path(path+".bak"))
		error = DirAccess.rename_absolute(ProjectSettings.globalize_path(path),ProjectSettings.globalize_path(path+".bak"))
		if error!=OK: return error
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(temporary),ProjectSettings.globalize_path(path))
