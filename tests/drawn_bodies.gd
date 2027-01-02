extends SceneTree
## Corpos montados pela arte aprovada: todas as linhagens existem nos dois sexos,
## usam os movimentos comuns, pisam no chao, vestem equipamento e mudam de aparencia.
const Catalog:=preload("res://scripts/characters/item_catalog.gd")
const Visuals:=preload("res://scripts/characters/equipment_visuals.gd")
const Look:=preload("res://scripts/characters/appearance.gd")
const Shared:=preload("res://scripts/characters/shared_animations.gd")
const ART:={"M":["dragonide","anao","lupareo","driade","golem","vampiro","felino","atlante","humano","elfa_noturna","velyriano","elfo_claro"],
	"F":["dragonide","anao","orc","lupareo","kitsune","driade","golem","vampiro","corvo","felino","atlante","elfo_claro"]}
const TAILS:=["dragonide","lupareo","felino","kitsune"]
func _initialize()->void:
	create_timer(280.0 if OS.get_environment("TUDO")!="1" else 1800.0,true,false,true).timeout.connect(func():push_error("tempo esgotado");quit(1))
	call_deferred("run")
func run()->void:
	var db:=root.get_node("RaceDB");assert(db.order.size()==16)
	for id in db.order:
		for sex in ["M","F"]:
			assert(db.model_exists(id,sex),"%s %s sem modelo"%[id,sex])
			assert(ResourceLoader.exists(db.get_race(id)["portrait_"+sex]) or FileAccess.file_exists(db.get_race(id)["portrait_"+sex]))
	var style:=["Placas","Malha","Couro","Tecido"];var turn:=0
	for sex in ART:
		for id in ART[sex]:
			var t0:=Time.get_ticks_msec();var model:Node3D=load("res://scripts/characters/character_model.gd").new();root.add_child(model)
			assert(model.setup(id,sex));print(id," ",sex," ",Time.get_ticks_msec()-t0," ms");assert(model.from_art and model.uses_shared_gait,"%s %s sem os movimentos comuns"%[id,sex])
			assert(model.model_height>1.2 and model.model_height<2.7)
			var triangles:=0
			for s in model.model_mesh.mesh.get_surface_count():triangles+=model.model_mesh.mesh.surface_get_array_index_len(s)/3
			assert(triangles<38000)
			if id in TAILS:
				var tail:Node=model.skeleton.get_node_or_null("TailMotion");assert(tail and tail.tail_bones.size()==6,"%s %s sem cauda viva"%[id,sex])
			for clip in [&"Idle",&"Walk",&"Run",&"Attack_Slap",&"Cast_Spell",&"Death"]:assert(model.has_clip(clip),"%s %s sem %s"%[id,sex,clip])
			# Maos para baixo ao lado do corpo e um pe no chao durante a caminhada.
			model.play(&"Walk",0.0);var low:=INF
			for i in 8:
				model.anim.seek(model.anim.current_animation_length*i/8.0,true)
				for side in ["Left","Right"]:
					var hand:Vector3=_at(model,side+"Hand");var shoulder:Vector3=_at(model,side+"UpperArm");assert(hand.y<shoulder.y-model.model_height*0.10,"%s %s braco aberto"%[id,sex])
					low=minf(low,_at(model,side+"Toes").y)
			assert(low<model.model_height*0.09 and low>-model.model_height*0.05,"%s %s pe fora do chao %.3f"%[id,sex,low])
			assert(Look.ready_for(model),"%s %s sem opcoes de aparencia"%[id,sex])
			var look:=Look.blank();look.olhos=2;look.musculos=0.5;look.porte=0.3;Look.apply(model,look)
			assert(model.skeleton.find_children("Olhos*","MeshInstance3D",true,false).size()+model.model_mesh.find_children("Olhos*","MeshInstance3D",true,false).size()>0)
			if turn%4!=0 and OS.get_environment("TUDO")!="1":turn+=1;model.free();continue # vestir todos leva minutos: TUDO=1
			var items:={};for slot in ["Ombreiras","Peitoral","Calças","Capa","Luvas","Botas","Cinto","Capacete","Arma principal"]:items[slot]=Catalog.fresh({"kind":"equip","slot":slot,"class":[0,3,4,2][(turn/4)%4],"rarity":3,"power":1},true)
			Visuals.apply(model,items,style[(turn/4)%4],id,false)
			var worn:Node=model.model_mesh.get_node_or_null("EquippedArmor");assert(worn and worn.get_child_count()>=3,"%s %s nao vestiu"%[id,sex])
			assert(model.skeleton.get_node_or_null("EquippedAttachments").get_child_count()>=1,"%s %s sem arma na mao"%[id,sex])
			turn+=1;model.free()
	print("drawn_bodies OK");quit()
static func _at(model:Node3D,name:String)->Vector3:
	var b:=Shared.target_bone(model.skeleton,name);return model.global_transform.affine_inverse()*model.skeleton.global_transform*model.skeleton.get_bone_global_pose(b).origin
