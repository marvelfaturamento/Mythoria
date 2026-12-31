extends SceneTree
## Respingos, rastro, energia da arma e reacao ao dano existem e se limpam.
const FX=preload("res://scripts/effects/combat_fx.gd")
const Legendaries=preload("res://scripts/combat/legendaries.gd")
var bad:Array[String]=[]
func check(ok:bool,text:String)->void:
	if not ok:bad.append(text);print("ERRO ",text)
func _initialize()->void:call_deferred("run")
func wait(seconds:float)->void:await create_timer(seconds).timeout
func count(game:Node,key:String)->int:return game.find_children(key+"*","",true,false).size()
func run()->void:
	var game=load("res://vale.tscn").instantiate();root.add_child(game);await process_frame
	game.selected_class=0
	game.play();await process_frame
	game.forest=null
	# Margem do rio do mapa simples: agua a frente do heroi.
	var z:=-20.0;var river:=35.0+7.0*sin(z*0.045)
	game.hero.position=Vector3(river-4.4,game.land_height(river-4.4,z),z);game.hero.rotation.y=-PI/2;game.face=-PI/2
	check(is_finite(game.water_at(Vector3(river,0,z))) and is_nan(game.water_at(Vector3(river-9,0,z))),"agua no lugar errado")
	game.equipped_items={"Arma principal":Legendaries.make(Legendaries.COLOSSUS,0,0)};game.refresh_equipment_visuals()
	await process_frame
	var arm:Node3D=game.main_weapon()
	check(arm!=null and arm.has_meta("aura"),"lendaria sem energia")
	game.combat_target=null;game.melee_cd=0.0;game.grounded=true;game.mobs=[]
	check(game._reachable_water().is_finite(),"agua ao alcance nao encontrada")
	game.basic_attack()
	await wait(0.40)
	check(count(game,"WaterSplash")>0,"golpe na agua sem respingo")
	check(is_instance_valid(game.weapon_trail) and game.weapon_trail.mesh.get_surface_count()>0,"golpe sem rastro")
	# Dano recebido.
	var before:float=game.hp
	game.ward_time=0.0;game.receive_enemy_attack(16,99.9)
	await process_frame
	check(game.hp<before,"golpe sem dano")
	check(game.hero.model_mesh.material_overlay!=null and game.camera_shake>0.0,"dano sem reacao visual")
	# Muitos respingos ficam limitados.
	for i in 40:FX.splash(game,Vector3(river,-0.36,z),0.8)
	check(get_nodes_in_group("splash").size()<=FX.MAX_SPLASHES,"respingos demais")
	await wait(2.4)
	check(count(game,"WaterSplash")==0 and count(game,"WaterRing")==0 and count(game,"HitShards")==0,"efeitos nao foram limpos")
	check(game.hero.model_mesh.material_overlay==null,"contorno de dano ficou preso")
	check(game.weapon_trail.mesh.get_surface_count()==0,"rastro ficou preso")
	print("COMBAT_EFFECTS_OK" if bad.is_empty() else "FALHAS %d"%bad.size())
	quit(0 if bad.is_empty() else 1)
