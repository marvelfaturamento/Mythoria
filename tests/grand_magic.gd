extends SceneTree
## Escudos por classe, bonus com prazo, magias de lugar, agua e movimentos.
const Skills:=preload("res://scripts/combat/class_skills.gd")
const Gestures:=preload("res://scripts/combat/skill_gestures.gd")
const Timing:=preload("res://scripts/combat/action_timing.gd")
var failures:=0
func check(ok:bool,text:String)->void:
	if not ok:failures+=1;printerr("FALHA: ",text)
func _initialize()->void:call_deferred("run")
func slot(c:int,title:String)->int:
	for i in Skills.TABLE[c].size():
		if Skills.TABLE[c][i][Skills.NAME]==title:return i
	return -1
func run()->void:
	# Toda classe tem escudo com prazo e recarga maior que o prazo.
	for c in Skills.TABLE.size():
		var found:=0;var clips:={}
		for s in Skills.TABLE[c]:
			if s[Skills.STATUS] in ["absorb","ward"]:found+=1;check(s[Skills.COOLDOWN]>=15,"%s sem recarga"%s[Skills.NAME])
			if s[Skills.STATUS] in ["might","vigor","grace"]:check(s[Skills.COOLDOWN]>=s[Skills.DURATION]*2.5,"%s fica ligado demais"%s[Skills.NAME])
			var clip:=Gestures.release(s[Skills.ICON],&"");clips[clip]=true
			if clip!=&"":check(Timing.CONTACT.has(clip),"%s sem instante de contato"%clip)
		check(found>=1,"%s sem escudo"%Skills.CLASSES[c]);check(c==3 or clips.size()>=6,"%s com poucos movimentos (%d)"%[Skills.CLASSES[c],clips.size()])
	var g:Node=load("res://vale.tscn").instantiate();root.add_child(g);await process_frame
	g.select(root.get_node("RaceDB").order.find("corvo"));g.selected_class=2;g.play();await process_frame;g.inventory_save_path="";g.equipped_items.clear();g.set_process(false)
	var mob=g.mobs[0];g.mobs=[mob];mob.node.position=g.hero.position+Vector3(0,0,-9);var full:float=g.max_health()
	for name in ["Escudo de Gelo","Escudo de Fogo","Escudo Arcano"]:
		g.cd.fill(0.0);g.mp=60;g.hp=full;g.cast(slot(2,name));check(g.skill_state.absorb>0 and is_instance_valid(g.skill_state.bubble),"%s aparece"%name);check(g.skill_state.running().has(name),"%s aparece na barra"%name)
		var other:=slot(2,"Escudo de Fogo" if name!="Escudo de Fogo" else "Escudo de Gelo");check(g.cd[other]>=8.0,"um escudo por vez (%s)"%name)
		var mana:float=g.mp;g.last_attacker=mob;mob["burn"]=0.0;g.receive_enemy_attack(20,99.0);g.last_attacker=null;check(is_equal_approx(g.hp,full),"%s segura o golpe"%name)
		if name=="Escudo de Fogo":check(mob.burn>0,"fogo queima o atacante")
		if name=="Escudo Arcano":check(g.mp>mana,"arcano devolve mana")
		g.skill_state.tick(10.5);check(g.skill_state.absorb==0.0 and not g.skill_state.running().has(name),"%s acaba no prazo"%name)
	# Bonus de dano e de vida.
	g.cd.fill(0.0);g.mp=100;g.cast(slot(2,"Poder Arcano"));mob.hp=500;g.damage(mob,40,false);var strong:int=500-mob.hp;g.skill_state.tick(12.5);mob.hp=500;g.damage(mob,40,false);var plain:int=500-mob.hp;check(strong==int(plain*1.25),"bonus de dano acaba (%d e %d)"%[strong,plain])
	g.selected_class=5;g.cd.resize(Skills.TABLE[5].size());g.cd.fill(0.0);g.mp=100;g.cast(slot(5,"Bênção dos Anjos"));check(is_equal_approx(g.max_health(),full*1.25),"vida maxima sobe");g.skill_state.tick(21.0);check(is_equal_approx(g.max_health(),full) and g.hp<=full,"vida maxima volta")
	g.cd.fill(0.0);g.mp=100;g.hp=40.0;g.cast(slot(5,"Santuário"));g.skill_state.tick(0.1);check(g.hp>40.0,"santuario cura");g.skill_state.clear()
	# Magia de lugar: mira, custo e dano so dentro da area.
	g.selected_class=2;g.cd.resize(Skills.TABLE[2].size())
	for name in ["Nevasca","Chuva de Fogo","Chuva Arcana","Meteoro"]:
		g.cd.fill(0.0);g.mp=100;mob.hp=9000;var i:=slot(2,name);var at:Vector3=g.hero.global_position+Vector3(6,0,-6);mob.node.position=at+Vector3(1,0,0);g.cast_at(i,at);check(g.casting_slot==i and g.cast_point.is_finite(),"%s prepara no lugar"%name);check(g.cast_effort!=null and g.cast_effort.active,"%s com esforco no corpo"%name)
		g._tick_cast(5.0);check(g.casting_slot==-1 and g.mp<100,"%s sai"%name);check(not g.cast_point.is_finite(),"mira limpa")
		for k in 90:await process_frame;g.skill_state.tick(1.0/60.0)
		check(mob.hp<9000,"%s acerta quem esta na area"%name);g.skill_state.clear();mob.stun=0.0
		g.cd.fill(0.0);g.mp=100;mob.hp=9000;mob.node.position=at+Vector3(12,0,0);g.cast_at(i,at);g._tick_cast(5.0)
		for k in 90:await process_frame;g.skill_state.tick(1.0/60.0)
		check(mob.hp==9000,"%s poupa quem esta fora"%name);g.skill_state.clear()
	g.selected_class=1;g.cd.resize(Skills.TABLE[1].size());g.cd.fill(0.0);g.mp=100;var floor:Vector3=g.hero.global_position+Vector3(0,0,-5);mob.node.position=floor;mob.hp=9000;g.cast_at(slot(1,"Chão Ardente"),floor);check(g.casting_slot==-1 and g.mp<100,"chao ardente e instantaneo")
	for k in 60:await process_frame;g.skill_state.tick(1.0/60.0)
	check(mob.hp<9000 and mob.burn>0,"chao ardente queima");g.skill_state.clear()
	# Agua: gelo congela, fogo solta vapor, meteoro arremessa.
	var wet:=Vector3.INF
	for x in range(20,60):
		var p:Vector3=Vector3(x,g.hero.global_position.y,g.hero.global_position.z)
		if is_finite(g.water_at(p)):wet=Vector3(p.x,g.water_at(p),p.z);break
	if not wet.is_finite() and g.forest and g.forest.river:
		for q in g.forest.river.wet_cells:
			if g.forest.river.depth_at(q)>0.8:wet=Vector3(q.x,g.forest.river.LEVEL,q.y);break
	if wet.is_finite():
		var W=g.Art.Water;W.react(g,wet,g.Art.Sigil.ICE,4.0,false,0.3);check(g.get_tree().get_nodes_in_group("gelo_no_rio").size()==1,"rio congela");W.react(g,wet,g.Art.Sigil.FIRE,4.0);check(g.get_tree().get_nodes_in_group("vapor").size()==1,"rio solta vapor");W.react(g,wet,g.Art.Sigil.FIRE,4.0,true);check(g.find_child("ErupcaoDeAgua*",false,false)!=null,"meteoro arremessa agua")
		for k in 220:await process_frame;g.clock+=1.0/60.0
		check(g.get_tree().get_nodes_in_group("gelo_no_rio").is_empty(),"gelo derrete")
	else:check(false,"sem agua para testar")
	# O corpo nunca fica parado enquanto carrega.
	g.selected_class=2;g.cd.resize(Skills.TABLE[2].size())
	for name in ["Bola de Fogo","Meteoro","Evocação"]:
		g.cd.fill(0.0);g.mp=100;mob.node.position=g.hero.position+Vector3(0,0,-6);mob.hp=900;g.cast(slot(2,name));var rig:Skeleton3D=g.hero.skeleton;var b:int=g.hero.SHARED.target_bone(rig,"RightHand");var walked:=0.0;var last:=rig.get_bone_global_pose(b).origin;var still:=0
		for k in 60:
			g._tick_cast(1.0/60.0);g.cast_effort.advance(1.0/60.0);await process_frame;rig.force_update_all_bone_transforms();var now:=rig.get_bone_global_pose(b).origin;walked+=now.distance_to(last);still=still+1 if now.distance_to(last)<0.0004 else still;last=now
		check(walked>0.2 and still<40,"%s: mao andou %.2f m, parada %d quadros"%[name,walked,still]);g._cancel_cast()
	print("grand_magic: ","OK" if failures==0 else "%d falhas"%failures);quit(0 if failures==0 else 1)
