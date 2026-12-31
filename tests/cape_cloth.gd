extends SceneTree
## Pano da capa com as placas geradas pelo proprio jogo, em varios corpos:
## gola fixa, repouso calmo, queda por gravidade com o tronco inclinado,
## arrasto na corrida, salto, pulso de magia e ausencia de penetracao.
const Visual := preload("res://scripts/characters/equipment_visuals.gd")
const Catalog := preload("res://scripts/characters/item_catalog.gd")
const STEP := 1.0/60.0

func _initialize(): call_deferred("run")

func outfit() -> Dictionary:
	var items := {}
	for slot in ["Ombreiras","Peitoral","Calças","Botas","Cinto","Capa"]:
		items[slot]=Catalog.enrich({"name":slot,"kind":"equip","slot":slot,"class":0,"power":5,"rarity":3,"price":5})
	return items

func hem(cape) -> Vector3:
	var sum := Vector3.ZERO
	for c in cape.CHAINS: sum += cape.nodes[(c+1)*cape.NODES-1]
	return sum/float(cape.CHAINS)

func collar(cape) -> Vector3: return cape.nodes[cape.NODES]

func advance(hero,cape,travel := Vector3.ZERO) -> void:
	hero.position += travel*STEP
	hero.anim.advance(STEP)
	hero.skeleton.force_update_all_bone_transforms()
	cape._rebuild(STEP)

# Quanto o pano entra no corpo, em metros.
func depth(cape) -> float:
	var worst := 0.0
	for shape in cape._collision_shapes():
		for k in cape.nodes.size():
			if k%cape.NODES<2: continue
			var near := Geometry3D.get_closest_point_to_segment(cape.nodes[k],shape[0],shape[1])
			worst = maxf(worst,shape[2]-cape.nodes[k].distance_to(near))
	return worst

func run():
	var db=root.get_node("RaceDB")
	for entry in [["corvo","M"],["kitsune","M"],["minotauro","M"],["minotauro","F"],["humano","F"],["velyriano","F"],["elfa_noturna","F"],["orc","M"]]:
		if not db.model_exists(entry[0],entry[1]): continue
		var hero=load("res://scripts/characters/character_model.gd").new()
		root.add_child(hero)
		assert(hero.setup(entry[0],entry[1]))
		hero.set_process(false)
		Visual.apply(hero,outfit(),"Placas",entry[0],true)
		var cape=hero.model_mesh.get_node("EquippedArmor/Cape")
		cape.set_process(false)
		var name: String=entry[0]+" "+entry[1]
		hero.play(&"Idle",0.0)
		for i in 60: advance(hero,cape)
		var top: PackedVector3Array=cape.drawn.slice(0,cape.COLS*2)
		# Parado: brisa leve, sem tremor de um quadro para o outro.
		var calm := 0.0
		var start := hem(cape)
		var previous := start
		var shake := 0.0
		for i in 120:
			advance(hero,cape)
			calm=maxf(calm,hem(cape).distance_to(start))
			shake=maxf(shake,hem(cape).distance_to(previous))
			previous=hem(cape)
		assert(calm<0.06 and shake<0.006,"%s parado: ondula %.3f, treme %.4f"%[name,calm,shake])
		# Corrida: o tronco se inclina e a capa cai, aberta mas nao horizontal.
		var forward: Vector3=-hero.global_basis.z
		hero.play(&"Run",0.0)
		for i in 60: advance(hero,cape,forward*5.7)
		var widest := 0.0
		var narrow := 180.0
		var inside := 0.0
		for i in 90:
			advance(hero,cape,forward*5.7)
			var line: Vector3=hem(cape)-collar(cape)
			var angle := rad_to_deg(line.angle_to(Vector3.DOWN))
			assert(line.dot(forward)<0.0,name+": capa passou para a frente")
			widest=maxf(widest,angle)
			narrow=minf(narrow,angle)
			inside=maxf(inside,depth(cape))
		# A capa curta da kitsune repousa sobre o quadril e a base da cauda.
		assert(widest<(80.0 if cape.length_ratio<0.35 else 62.0) and narrow>8.0,"%s corrida: %.0f a %.0f graus"%[name,narrow,widest])
		assert(inside<0.035,"%s: pano %.3f m dentro do corpo"%[name,inside])
		# Pulso de magia: afasta e volta.
		hero.play(&"Idle",0.0)
		for i in 150: advance(hero,cape)
		start=hem(cape)
		cape.gust(-forward*3.0)
		var pushed := 0.0
		for i in 30:
			advance(hero,cape)
			pushed=maxf(pushed,hem(cape).distance_to(start))
		assert(pushed>0.03 and pushed<0.6,"%s pulso: %.3f"%[name,pushed])
		for i in 150: advance(hero,cape)
		assert(hem(cape).distance_to(start)<0.07,name+": nao assentou depois do pulso")
		# Salto: a barra atrasa na subida e volta ao lugar.
		var fall := 7.0
		var lift := 0.0
		for i in 47:
			fall-=18.0*STEP
			advance(hero,cape,Vector3.UP*fall)
			lift=maxf(lift,hem(cape).y-collar(cape).y) if i>0 else hem(cape).y-collar(cape).y
		for i in 150: advance(hero,cape)
		assert(lift<(-0.03 if cape.length_ratio<0.35 else -0.10),"%s: barra a %.2f m da gola no salto"%[name,lift])
		for k in top.size(): assert(cape.drawn[k].is_equal_approx(top[k]),name+": gola se moveu")
		# Teleporte nao estica o pano.
		hero.position+=Vector3(40,0,0)
		cape._rebuild(STEP)
		assert(hem(cape).distance_to(collar(cape))<2.0,name)
		hero.play(&"Run",0.0)
		var t := Time.get_ticks_usec()
		for i in 60: cape._rebuild(STEP)
		print("%-15s brisa %.1f cm  corrida %.0f-%.0f graus  dentro %.1f cm  pulso %.0f cm  %.2f ms/quadro"%[name,calm*100,narrow,widest,inside*100,pushed*100,(Time.get_ticks_usec()-t)/60000.0])
		hero.free()
	print("CAPE_CLOTH_OK")
	quit()
