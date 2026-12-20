extends SceneTree
const Model := preload("res://scripts/characters/character_model.gd")
func _initialize():
	call_deferred("run")

func run():
	var m := Model.new()
	root.add_child(m)
	if not m.setup("corvo","M") or not m.uses_marrow or m.skeleton.get_bone_count() != 22:
		push_error("Corvo masculino não carregou")
		quit(1)
		return
	for alias in Model.SHARED.ALIASES:
		if not m.has_clip(alias):
			push_error("Movimento ausente: "+alias)
			quit(1)
			return
		m.play(alias,0.0)
		m.anim.advance(0.15)
	var catalog := Model.SHARED.catalog()
	if catalog.size() != 142:
		push_error("Catálogo incompleto")
		quit(1)
		return
	for name in catalog:
		var state := StringName("shared/"+name)
		m.play(state,0.0)
		if m.current != state:
			push_error("Movimento não carregado: "+name)
			quit(1)
			return
		m.anim.advance(0.1)
	print("Corvo: 142 movimentos carregados e reproduzidos.")
	for race_sex in [["corvo","F"],["orc","M"],["anao","F"],["kitsune","M"]]:
		if not m.setup(race_sex[0],race_sex[1]) or m.uses_marrow:
			push_error("Modelo existente alterado")
			quit(1)
			return
		for name in ["Walk","Jog","Jump airborne","Sword slash","Shield bash","Spell cast","Fishing cast"]:
			var state := StringName("shared/"+name)
			m.play(state,0.0)
			if m.current != state:
				push_error("Retarget falhou: "+str(race_sex)+" "+name)
				quit(1)
				return
			m.anim.advance(0.15)
		print("Retarget OK: ",race_sex)
	m.free()
	quit()
