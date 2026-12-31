extends SceneTree
## Salto parado, salto correndo e deslizamento real do pe durante a corrida,
## usando move_hero e o esqueleto tocando, sem depender da medida do clip.
const STEP := 1.0/60.0

func _initialize(): call_deferred("run")

func advance(game) -> void:
	game.action_time=maxf(0.0,game.action_time-STEP)
	game.move_hero(STEP)
	game.hero.anim.advance(STEP)
	game.hero.skeleton.force_update_all_bone_transforms()

func toe(game,side: int) -> Vector3:
	var hero=game.hero
	var bone: int=hero.dance_toes[side] if hero.dance_toes[side]>=0 else hero.dance_feet[side]
	return hero.skeleton.to_global(hero.skeleton.get_bone_global_pose(bone).origin)

# Mediana da velocidade do dedo no mundo enquanto o pe carrega o peso.
func slip(game) -> float:
	for i in 40: advance(game)
	var hero=game.hero
	var moved: Array[float]=[]
	var last: Array=[null,null]
	for i in 160:
		advance(game)
		var phase: float=hero.anim.current_animation_position/hero.anim.current_animation_length
		var window: Array=hero.STANCE[hero.current]
		for side in 2:
			var u:=fposmod(phase-0.5*side,1.0)
			var p:=toe(game,side)
			if u<float(window[0]) or u>float(window[1]): last[side]=null
			else:
				if last[side]!=null: moved.append(Vector2(p.x-last[side].x,p.z-last[side].z).length()/STEP)
				last[side]=p
	moved.sort()
	return moved[int(moved.size()/2)]

func run():
	var game=load("res://vale.tscn").instantiate()
	root.add_child(game)
	await process_frame
	# Chao aberto e sem rio: aqui se mede o corpo, nao o mapa.
	game.forest=null
	var db=root.get_node("RaceDB")
	for entry in [["corvo","M"],["kitsune","M"],["minotauro","M"],["humano","F"],["velyriano","F"]]:
		if not db.model_exists(entry[0],entry[1]): continue
		game.creation() if not game.menu else null
		await process_frame
		game.sex=entry[1]
		game.select(db.order.find(entry[0]))
		if game.sex!=entry[1]: continue
		game.play()
		game.set_process(false)
		game.inventory_save_path=""
		var hero=game.hero
		hero.set_process(false)
		var label: String=entry[0]+" "+entry[1]
		for i in 20: advance(game)
		# Parado: flexiona no chao, sobe, cai e absorve.
		game.start_jump()
		assert(game.grounded and hero.current==&"Jump",label)
		advance(game)
		assert(game.grounded,label+": saiu do chao sem flexionar")
		var seen:={}
		var peak:=0.0
		var ground: float=hero.position.y
		for i in 90:
			advance(game)
			seen[hero.current]=true
			peak=maxf(peak,hero.position.y-ground)
		assert(seen.has(&"Fall") and seen.has(&"Land") and not seen.has(&"Leap"),label+str(seen.keys()))
		assert(game.grounded and hero.current==&"Idle" and peak>1.1 and peak<1.6,label)
		# Correndo: abre a passada no ar e volta a correr sem pose agachada.
		game.auto_run=true
		var world_slip:=slip(game)
		var speed: float=game.velocity.length()
		game.start_jump()
		assert(game.leaping,label)
		seen.clear()
		var slowest:=INF
		for i in 80:
			advance(game)
			seen[hero.current]=true
			slowest=minf(slowest,game.velocity.length())
		assert(seen.has(&"Leap") and not seen.has(&"Land") and not seen.has(&"Jump"),label+str(seen.keys()))
		assert(game.grounded and not game.leaping and slowest>speed*0.95,label)
		print("%-14s salto %.2f m  corrida %s a %.2f m/s, pe escorrega %.2f m/s"%[label,peak,hero.current,speed,world_slip])
		if not hero.uses_female_motion: assert(world_slip<speed*0.20,label)
		game.auto_run=false
	print("JUMP_FLOW_OK")
	game.free()
	quit()
