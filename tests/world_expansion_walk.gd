extends SceneTree
func _initialize():call_deferred("run")
func run():
 var game=load("res://vale.tscn").instantiate()
 root.add_child(game)
 await process_frame
 game.select(root.get_node("RaceDB").order.find("corvo"))
 game.play()
 await physics_frame
 var w=game.world_expansion
 var path:PackedVector2Array=w.approach.duplicate()
 path.append_array(w.highway)
 var reached=0
 var blocked=0
 var maxgap=0.0
 for target in path:
  var at:=Vector2(game.hero.position.x,game.hero.position.z)
  var dist:=at.distance_to(target)
  for i in range(ceili(dist/0.20)+40):
   at=Vector2(game.hero.position.x,game.hero.position.z)
   var delta:=target-at
   if delta.length()<0.5: break
   game.face=atan2(-delta.x,-delta.y)
   game.yaw=game.face
   game.auto_run=true
   game.move_hero(0.05)
  var gap:=Vector2(game.hero.position.x,game.hero.position.z).distance_to(target)
  if gap>1.0:
   print("BLOCKED ",target," at ",game.hero.position," gap ",gap)
   blocked+=1
   if blocked>=5: break
  else: reached+=1
  maxgap=maxf(maxgap,gap)
 assert(blocked==0 and reached==path.size(),"Percurso bloqueado: "+str(blocked))
 print("WORLD_WALK_OK ",reached,"/",path.size()," maxgap=",maxgap," final=",game.hero.position)
 game.free();quit()
