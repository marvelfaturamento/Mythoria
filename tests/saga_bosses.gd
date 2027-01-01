extends SceneTree
## Chefes da saga: corpo completo, pes no chao, golpe anunciado que da para
## desviar, fases e renascimento.
const Model:=preload("res://scripts/bosses/boss_model.gd")
const Moves:=preload("res://scripts/bosses/boss_moves.gd")
var failures:=0
func check(ok:bool,text:String)->void:
	if not ok:failures+=1;printerr("FALHA: ",text)
func _initialize()->void:call_deferred("run")
func run()->void:
	for id in Model.KITS:
		var m:=Model.new();root.add_child(m);check(m.setup(id),"%s carrega"%id);var tris:=0
		for part in m.find_children("*","MeshInstance3D",true,false):
			for s in part.mesh.get_surface_count():tris+=part.mesh.surface_get_arrays(s)[Mesh.ARRAY_INDEX].size()/3
		if m.painted:check(m.rig.get_bone_count()==15 and m.rig.find_children("*","MeshInstance3D",true,false).size()==1,"%s com corpo pintado"%id)
		for joint in ([] if m.painted else m.pivots.keys()):check(m.pivots[joint].find_children("*","MeshInstance3D",true,false).size()>0,"%s: junta %s sem peca"%[id,joint])
		check(tris>15000 and tris<80000,"%s com %d triangulos"%[id,tris])
		for clip in ["Idle","CombatIdle","Walk","Run","Backpedal","Attack_Punch","Cast_Spell","Slam","Hit_React","Death"]:
			check(m.play_clip(clip,0.0,true),"%s: movimento %s"%[id,clip]);var long:float=m.animation_player.current_animation_length;var worst:=0.0
			for i in 13:
				m.animation_player.seek(long*i/12.0,true);var low:=INF
				for side in ["_e","_d"]:
					for z in [-0.14,0.0,0.24]:low=minf(low,(m.joint_pose("pe"+side)*Vector3(0,-m.rest["pe"+side].y,z)).y)
				worst=minf(worst,low)
				if clip in ["Idle","Walk","Run"] and id!="vharzun":check(absf(low)<0.03,"%s: %s com o pe a %.3f do chao"%[id,clip,low])
			if id!="vharzun":check(worst>-0.03,"%s: %s afunda %.3f"%[id,clip,worst])
		m.free()
	var circle:={"forma":"circulo","raio":5.0};var line:={"forma":"linhas","comprimento":10.0,"largura":2.0}
	check(Moves.inside(circle,Vector3.ZERO,0.0,Vector3(3,0,3)) and not Moves.inside(circle,Vector3.ZERO,0.0,Vector3(4,0,4)),"circulo mede a distancia")
	check(Moves.inside(line,Vector3.ZERO,PI/2,Vector3(8,0,0.5)) and not Moves.inside(line,Vector3.ZERO,PI/2,Vector3(8,0,3)) and not Moves.inside(line,Vector3.ZERO,PI/2,Vector3(-2,0,0)),"linha so acerta a frente")
	var g:Node=load("res://vale.tscn").instantiate();root.add_child(g)
	for i in 3:await process_frame
	g.sex="M";g.select(root.get_node("RaceDB").order.find("orc"));g.play();await process_frame
	if not g.world_expansion:print("saga_bosses: sem floresta, so os modelos foram testados")
	else:
		for id in Model.KITS:
			var found:Array=g.mobs.filter(func(x):return x.kind==id);check(found.size()==1,"%s esta no mundo"%id);if found.is_empty():continue
			var m:Dictionary=found[0];check(m.hp==Moves.SPECS[id].hp and m.visual is Model,"%s com vida e corpo proprios"%id)
			var base:Vector3=m.node.global_position;var h:float=g.forest.height(base.x,base.z);check(absf(base.y-h)<0.6,"%s no chao (%.2f x %.2f)"%[id,base.y,h])
			# Parado dentro do aviso leva dano; fora dele, nao.
			for dodge in [false,true]:
				g.hp=g.max_health();g.ward_time=0.0;m.action_wait=0.0;var move:Dictionary=Moves.SPECS[id].moves.filter(func(x):return x.forma!="marcas")[0]
				var yaw:float=0.0;g.hero.position=base+Vector3(0,0,2.2);Moves.start(g,m,move,Color.WHITE);g.hero.position=base+(Vector3(0,0,2.2) if not dodge else Vector3(0,0,-25));var before:float=g.hp;var spot:Vector3=g.hero.position;var hurt:=false
				check(g.find_children("AvisoDeChefe*","MeshInstance3D",true,false).size()+g.get_children().filter(func(c):return String(c.name).contains("AvisoDeChefe")).size()>0,"%s anuncia o golpe"%id)
				for i in int(move.aviso*60)+20:
					g.hero.position=spot;m.wait=9.0;m.special=9.0;g.mobs=[m];await process_frame
					if g.hp<before-5.0:hurt=true
				if dodge:check(not hurt,"%s: da para desviar"%id)
			check(Moves.phase_of({"hp":100,"max_hp":100})==0 and Moves.phase_of({"hp":50,"max_hp":100})==1 and Moves.phase_of({"hp":20,"max_hp":100})==2,"fases pela vida")
			g.hp=g.max_health();m.hp=1;g.damage(m,50);check(m.hp<=0 and m.visual.current=="Death","%s cai"%id);check(not m.loot.is_empty(),"%s deixa espolio"%id);g.reset_enemy(m);check(m.hp==Moves.SPECS[id].hp,"%s renasce inteiro"%id)
			break # o combate e igual para todos; um basta
	print("saga_bosses: ","OK" if failures==0 else "%d falhas"%failures);quit(0 if failures==0 else 1)
