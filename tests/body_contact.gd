extends SceneTree
## O corpo ocupa lugar: nao atravessa morador, inimigo nem parede, e a capa
## fica sempre atras do corpo e da armadura durante os movimentos.
const C=preload("res://scripts/characters/item_catalog.gd")
const V=preload("res://scripts/characters/equipment_visuals.gd")
var where:=""
const Shared=preload("res://scripts/characters/shared_animations.gd")
var bad:Array[String]=[]
func _initialize()->void:call_deferred("run")
func drive(game,goal:Vector3,frames:int)->void:
	for i in frames:
		var d:Vector3=(goal-game.hero.global_position)*Vector3(1,0,1)
		if d.length()<0.3:break
		game.yaw=atan2(-d.x,-d.z);game.face=game.yaw;game.auto_run=true;await process_frame
	game.auto_run=false
## Pontos do corpo e da armadura que aparecem atras do pano, na pose do quadro.
func leaks(cape)->float:
	var rig:Skeleton3D=cape.rig;var pose:=rig.get_bone_global_pose(cape.chest);var back:Vector3=(pose.basis*rig.get_bone_global_rest(cape.chest).basis.inverse()*cape.back).normalized()
	var to_pose:=pose*rig.get_bone_global_rest(cape.chest).affine_inverse();var worst:=0.0;var side:=back.cross(Vector3.UP).normalized()
	var grid:Array[Vector3]=[]
	for p in cape.drawn:grid.append(to_pose*p)
	for b in cape.obstacles:
		if Shared.source_bone(rig.get_bone_name(b),rig) not in ["Hips","Spine","Chest","UpperChest","LeftShoulder","RightShoulder","LeftUpperLeg","RightUpperLeg","LeftLowerLeg","RightLowerLeg"]:continue
		var n:=0
		for local in cape.obstacles[b].values():
			n+=1
			if n%4:continue
			var q:Vector3=rig.get_bone_global_pose(b)*local
			for row in range(4,17):
				for column in range(1,11):
					var a:=grid[row*13+column];var c:=grid[(row+1)*13+column+1]
					var x:=q.dot(side);var ax:=a.dot(side);var cx:=c.dot(side)
					if (x-ax)*(x-cx)>0.0 or (q.y-a.y)*(q.y-c.y)>0.0:continue
					var gap:=minf(q.dot(back)-maxf(a.dot(back),c.dot(back)),0.2)
					if gap>worst:worst=gap;where=Shared.source_bone(rig.get_bone_name(b),rig)
	return worst
func capes()->void:
	var Model=load("res://scripts/characters/character_model.gd")
	for who in [["orc","M",0,"Placas"],["humano","F",1,"Placas"],["corvo","M",4,"Couro"]]:
		var m=Model.new();root.add_child(m);m.setup(who[0],who[1]);var items:={}
		for slot in ["Ombreiras","Peitoral","Calças","Capa","Luvas","Botas","Cinto"]:items[slot]=C.fresh({"kind":"equip","slot":slot,"class":who[2],"rarity":4,"power":1},true)
		V.apply(m,items,who[3],who[0],false);var cape=null
		for n in m.model_mesh.get_node("EquippedArmor").get_children():
			if n.get_meta("dynamic_cape",false):cape=n
		for clip in [&"CombatIdle",&"Run",&"Walk",&"Backpedal",&"Jump",&"TurnLeft",&"Attack",&"Attack2",&"Spin",&"MagicAttack",&"RangedAttack",&"Parry",&"Hit",&"Loot",&"Sit",&"shared/Dance"]:
			if not m.has_clip(clip):continue
			m.play(clip,0.0);var worst:=0.0
			for i in 70:
				if clip==&"Run":m.position.z-=0.09
				elif clip==&"Backpedal":m.position.z+=0.055
				elif clip==&"TurnLeft":m.rotation.y+=0.05
				await process_frame
				if i>10 and i%6==0:worst=maxf(worst,leaks(cape))
			print("capa %s %s: corpo para fora %.1f cm %s"%[who[0],clip,worst*100.0,where])
			if worst>0.045:bad.append("capa atravessada: %s %s %.1f cm"%[who[0],clip,worst*100.0])
		m.free()
func run()->void:
	var game=load("res://vale.tscn").instantiate();root.add_child(game);await process_frame
	game.select(root.get_node("RaceDB").order.find("corvo"));await process_frame;game.play();await process_frame
	var hero=game.hero;var start:Vector3=hero.global_position
	var flat:=func(a:Vector3,b:Vector3)->float:return ((a-b)*Vector3(1,0,1)).length()
	for big in [false,true]:
		var body:=Node3D.new();game.add_child(body);body.global_position=start+Vector3(0,0,-3)
		body.global_position.y=game.support_height(body.global_position,start.y+0.5)
		game.mobs=[];game.residents.clear()
		# Sem IA: so o volume importa aqui.
		var entry:={"node":body,"visual":null,"role":"teste","home":body.global_position,"patrol_radius":0.0,"service":"","routine_left":999.0}
		var need:=0.60
		if big:need=1.30
		hero.global_position=start;game.velocity=Vector3.ZERO;var least:=INF
		for i in 90:
			if big:game.mobs=[{"node":body,"hp":10,"big":true}]
			elif i==0:game.residents.append(entry)
			var d:Vector3=(body.global_position-hero.global_position)*Vector3(1,0,1)
			var next:Vector3=game.push_from_bodies(hero.global_position+d.normalized()*0.095,0.0167)
			hero.global_position=Vector3(next.x,hero.global_position.y,next.z);least=minf(least,flat.call(hero.global_position,body.global_position))
		if least<need:bad.append("atravessou corpo %s: %.2f"%["grande" if big else "comum",least])
		game.mobs=[];game.residents.clear();body.free()
	# Parede: entra em angulo, desliza e nunca cruza.
	var wall:=StaticBody3D.new();wall.collision_layer=2;var shape:=CollisionShape3D.new();shape.shape=BoxShape3D.new();shape.shape.size=Vector3(12,4,0.2);wall.add_child(shape);game.add_child(wall);wall.global_position=start+Vector3(0,1,-2)
	await physics_frame;await physics_frame
	var at:=start;var first:=at.x
	for i in 90:at=game.slide_on_walls(at,at+Vector3(0.05,0,-0.08))
	if at.z<start.z-2+0.1+0.30:bad.append("entrou na parede %.2f"%(start.z-at.z))
	if at.x-first<2.5:bad.append("grudou na parede em vez de deslizar: %.2f"%(at.x-first))
	wall.free()
	game.hide();await capes()
	for b in bad:print("ERRO ",b)
	print("BODY_CONTACT_OK" if bad.is_empty() else "FALHAS");quit(0 if bad.is_empty() else 1)
