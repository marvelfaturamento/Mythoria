extends SceneTree
func _initialize(): call_deferred("run")
func run():
 var game=load("res://vale.tscn").instantiate()
 root.add_child(game)
 await process_frame
 assert(game.forest!=null)
 assert(game.mobs.size()==5)
 assert(game.residents.size()==3)
 for m in game.mobs:
  assert(is_instance_valid(m.visual))
  assert(m.visual.current=="Idle")
  assert(m.home.is_finite())
 assert(game.hero!=null)
 game.play()
 var m=game.mobs[0]
 game.damage(m,9999)
 assert(m.hp<=0 and m.node.visible and m.visual.current=="Death")
 game.enemies(0.1)
 assert(m.node.visible)
 game.enemies(m.death_wait+0.1)
 assert(not m.node.visible)
 print("NPC_WORLD_OK")
 game.free()
 quit()
