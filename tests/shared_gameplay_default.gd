extends SceneTree
const Model := preload("res://scripts/characters/character_model.gd")
const RIG_ONLY_ID := "_rig_only_test"
const RIG_ONLY_DIR := "res://assets/characters/"+RIG_ONLY_ID
const RIG_ONLY_PATH := RIG_ONLY_DIR+"/"+RIG_ONLY_ID+"_M_rigged.glb"

func _initialize():
	call_deferred("run")

func run():
	var m := Model.new()
	root.add_child(m)
	var count := 0
	for race in root.get_node("RaceDB").order:
		for sex in ["M","F"]:
			if not root.get_node("RaceDB").model_exists(race,sex):
				# Modelos locais (humano/elfa) e o Velyriano masculino, ainda nao criado.
				assert(race in ["humano","elfa_noturna"] or (race=="velyriano" and sex=="M"), "Modelo esperado ausente: "+race+" "+sex)
				continue
			assert(m.setup(race,sex),race+" "+sex)
			if race == "kitsune" and sex == "M":
				assert(m.uses_fox)
			assert(m.uses_shared_gait,race+" "+sex+" não usa padrão Corvino")
			for clip in ["Idle","Walk","Run","Backpedal","TurnLeft","TurnRight","Jump","Fall","Land","CombatIdle","RangedIdle","MagicIdle","Attack_Punch","Parry","Block","Death"]:
				m.play(StringName(clip),0)
				assert(m.current == StringName(clip),race+" "+clip)
				m.anim.advance(0.05)
			count += 1
			print(race," ",sex," : OK")
	# Strip animations from a copy of the model, demonstrating a genuine rig-only import.
	var bytes := FileAccess.get_file_as_bytes(Model.SHARED.SOURCE)
	var length := bytes.decode_u32(12)
	var data: Dictionary = JSON.parse_string(bytes.slice(20,20+length).get_string_from_utf8())
	data.erase("animations")
	var raw := JSON.stringify(data).to_utf8_buffer()
	while raw.size()%4: raw.append(32)
	var bin := bytes.slice(20+length)
	var glb := bytes.slice(0,20)
	glb.encode_u32(8,20+raw.size()+bin.size())
	glb.encode_u32(12,raw.size())
	glb.append_array(raw)
	glb.append_array(bin)
	DirAccess.make_dir_recursive_absolute(RIG_ONLY_DIR)
	var file := FileAccess.open(RIG_ONLY_PATH,FileAccess.WRITE)
	file.store_buffer(glb)
	file.close()
	var loaded := m.setup(RIG_ONLY_ID,"M")
	DirAccess.remove_absolute(RIG_ONLY_PATH)
	DirAccess.remove_absolute(RIG_ONLY_DIR)
	assert(loaded and m.uses_shared_gait and not m.uses_marrow)
	for clip in ["Idle","Walk","Run","Backpedal","TurnLeft","TurnRight","Jump","Cast_Spell","Death"]:
		m.play(StringName(clip),0)
		assert(m.current == StringName(clip),clip)
		m.anim.advance(0.1)
	print(count," personagens com biblioteca Corvino, incluindo Kitsune; GLB sem animações: OK")
	m.free()
	quit()
