extends SceneTree
## As 80 habilidades e os ataques basicos: o efeito precisa nascer no contato
## (ou na soltura) do clip que esta tocando, com tolerancia de 0,05 s.
const Skills := preload("res://scripts/combat/class_skills.gd")
const Timing := preload("res://scripts/combat/action_timing.gd")
const TOLERANCE := 0.05
var worst := 0.0

func _initialize(): call_deferred("run")

func idle(game) -> void:
	await create_timer(0.9).timeout
	game.combat_target=null
	game.casting_slot=-1
	game.action_time=0.0
	game.melee_cd=0.0
	game.hero.play(&"Idle",0.0)

func fired(game,mob,before: int,seen: Dictionary) -> bool:
	if mob.hp<before or mob.stun>0 or mob.get("fear",0.0)>0 or mob.get("root",0.0)>0: return true
	for pattern in ["MagicProjectile*","PhysicalProjectile*","ClassEffect_*","MagicBurst*"]:
		for node in game.find_children(pattern,"Node3D",false,false):
			if not seen.has(node.get_instance_id()): return true
	return false

func watch(game,mob,action: Callable,label: String) -> void:
	var seen := {}
	for node in game.get_children(): seen[node.get_instance_id()]=true
	var before: int=mob.hp
	action.call()
	assert(not fired(game,mob,before,seen),label+": efeito no mesmo quadro do comando")
	for i in 4000:
		await process_frame
		if not fired(game,mob,before,seen): continue
		var clip: StringName=game.hero.current
		assert(Timing.CONTACT.has(clip),label+": efeito fora do gesto ("+String(clip)+")")
		var error: float=absf(game.hero.anim.current_animation_position-float(Timing.CONTACT[clip]))
		worst=maxf(worst,error)
		print("%-24s %-20s erro %.3f s"%[label,clip,error])
		assert(error<=TOLERANCE,label)
		return
	assert(false,label+": nenhum efeito")

func run():
	var game=load("res://vale.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.select(root.get_node("RaceDB").order.find("corvo"))
	game.play()
	game.set_process(false)
	game.inventory_save_path=""
	game.equipped_items.clear()
	var mob=game.mobs[0]
	for other in game.mobs: other.node.position=game.hero.position+Vector3(0,0,-70)
	var checked := 0
	for c in Skills.CLASSES.size():
		game.selected_class=c
		game.equipped_items.clear()
		if c==3: game.equipped_items["Arma à distância"]={"name":"Arco","slot":"Arma à distância","class":3,"kind":"equip","power":1,"icon_key":"bow"}
		for i in Skills.TABLE[c].size():
			var spec: Array=Skills.TABLE[c][i]
			if spec[Skills.DELIVERY]=="self": continue
			mob.hp=9999
			for key in ["stun","fear","root","slow","poison"]: mob[key]=0.0
			mob.node.position=game.hero.position+Vector3(0,0,-minf(2.4,float(spec[Skills.RANGE])-0.3) if spec[Skills.DELIVERY] in ["melee","area"] else -minf(9.0,float(spec[Skills.RANGE])-0.5))
			game.cd.fill(0.0);game.combat_epoch+=0;game.skill_state.clear()
			game.mp=100
			var name: String=spec[Skills.NAME]
			if spec[Skills.CAST]>0:
				game.cast(i)
				assert(game.casting_slot==i,name)
				await watch(game,mob,func(): game._tick_cast(5.0),name)
			else: await watch(game,mob,func(): game.cast(i),name)
			if spec[Skills.DELIVERY]=="dash":
				await create_timer(0.1).timeout
				assert(absf(game.hero.position.distance_to(mob.node.position)-Timing.DASH_GAP)<0.4,"A Investida nao chegou ao alvo")
			checked+=1
			await idle(game)
	for armed in [false,true]:
		game.selected_class=0
		game.equipped_items.clear()
		if armed: game.equipped_items["Arma principal"]={"name":"Espada","slot":"Arma principal","class":0,"kind":"equip","power":1}
		for n in (1 if armed else 3):
			mob.hp=9999
			mob.node.position=game.hero.position+Vector3(0,0,-2)
			await watch(game,mob,func(): game.basic_attack(),"Basico "+("espada" if armed else str(n)))
			await idle(game)
	print("COMBAT_SYNC_OK: ",checked," habilidades, pior erro %.3f s"%worst)
	game.free()
	quit()
