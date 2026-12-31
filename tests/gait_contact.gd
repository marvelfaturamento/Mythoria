extends SceneTree
## O pe de apoio deve varrer o chao na velocidade do corpo. Reproduz a escolha
## de passada de vale.gd para Shift, corrida e recuo em cada modelo instalado.
const LIMIT := 0.10
const SPEEDS := {"Walk":2.55,"Run":5.7,"Backpedal":3.32}

func _initialize(): call_deferred("run")

func run():
	var db=root.get_node("RaceDB")
	var model=load("res://scripts/characters/character_model.gd").new()
	root.add_child(model)
	var count := 0
	for id in db.order:
		for sex in ["M","F"]:
			if not db.model_exists(id,sex): continue
			assert(model.setup(id,sex))
			assert(model._names.has(&"Trot") and model._names.has(&"TrotBack"),id+sex)
			var line := "%s %s"%[id,sex]
			for request in SPEEDS:
				var speed: float=SPEEDS[request]*(model.HEAVY_MOVE_MULTIPLIER if model.heavy_gait else 1.0)
				var gait: StringName=model.fitted_gait(StringName(request),speed)
				var rate: float=clampf(speed/model.ref_speed(gait),0.65,model.max_gait_rate())
				model.play(gait,0.0,rate)
				# O Sprint feminino aprovado conserva a cadencia propria.
				if gait==&"Run" and model.uses_female_motion:
					line += "  %s=Sprint"%request
					continue
				var foot: float=model.ground_speed(gait)*model.anim.speed_scale
				var slip := absf(foot-speed)/speed
				line += "  %s=%s %.0f%% (x%.2f)"%[request,gait,slip*100.0,model.anim.speed_scale]
				assert(slip<=LIMIT,line)
			print(line)
			count += 1
	print("GAIT_CONTACT_OK: ",count," modelos")
	model.free()
	quit()
