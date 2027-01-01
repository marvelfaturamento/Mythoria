extends SceneTree
const Routine = preload("res://scripts/characters/npc_routine.gd")
func _initialize(): call_deferred("run")
func run():
 var game=load("res://vale.tscn").instantiate()
 root.add_child(game)
 await physics_frame
 assert(game.world_expansion.imported_worlds.size()==2)
 for place in game.world_expansion.imported_worlds:
  assert(place.find_children("*","StaticBody3D",true,false).size()>0)
 var bosses=game.mobs.filter(func(m):return m.big and not game.BossMoves.known(m.kind))
 assert(bosses.size()==2)
 for boss in bosses:
  assert(is_instance_valid(boss.visual))
  assert(boss.visual.source_path.begins_with("res://assets/new_world/"))
  assert(boss.visual.native_player.has_animation("Jog"))
  assert(boss.visual.play_clip("Run"))
  assert(boss.visual.play_clip("Attack_Punch"))
  assert(boss.visual.play_clip("Death"))
 game.select(root.get_node("RaceDB").order.find("corvo"))
 game.play()
 game.set_process(false)
 await physics_frame
 var mob=game.mobs.filter(func(m):return not m.big and is_instance_valid(m.visual))[0]
 for m in game.mobs:
  if m!=mob:
   m.hp=0
   m["respawn_at"]=INF
 var position:=Vector3(320,game.land_height(320,184),184)
 mob.node.position=position
 mob.home=position
 mob["aggro"]=false
 game.hero.position=position+Vector3(5,0,0)
 game.enemies(0.05)
 assert(mob.node.position.x>320.18,"Enemy did not run "+str(mob.node.position))
 assert(mob.visual.current=="Run")
 for i in range(8):game.enemies(0.05)
 game.hero.position=position+Vector3(40,0,0)
 game.enemies(0.05)
 assert(mob.get("returning",false))
 for i in range(20):game.enemies(0.05)
 assert(not mob.get("returning",false))
 var npc=game.residents.filter(func(n):return not n.service)[0]
 npc.node.global_position=position
 npc.home=position
 npc.patrol_radius=3.0
 npc["routine"]="patrol"
 npc["routine_left"]=99.0
 npc["routine_goal"]=position+Vector3(2,0,0)
 game.hero.position=position+Vector3(7,0,0)
 Routine.tick(game,npc,0.05)
 assert(npc.node.position.x>320.05)
 assert(npc.visual.current=="Walk")
 assert(Routine.activity("farmer")=="Bend and pick up")
 assert(Routine.activity("forge")=="Attack_Punch")
 print("NEW_WORLD_ROUTINES_OK locations=",game.world_expansion.imported_worlds.size()," bosses=",bosses.size()," residents=",game.residents.size())
 game.free()
 quit()
