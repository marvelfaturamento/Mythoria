extends SceneTree
func _initialize():call_deferred("run")
func run():
 var game=load("res://vale.tscn").instantiate()
 root.add_child(game)
 await process_frame
 assert(game.forest!=null)
 var w=game.world_expansion
 assert(w!=null)
 assert(w.towns.size()==2 and w.residents.size()>=8)
 assert(game.forest.terrain.get("data").get_region_locations().size()==3)
 assert(w.approach.size()>25)
 assert(game.forest.clamp_position(Vector3(670,0,144)).x==670)
 var route=w.highway
 var max_grade:=0.0
 for i in range(route.size()-1):
  var a:Vector2=route[i]
  var b:Vector2=route[i+1]
  var steps:=ceili(a.distance_to(b))
  var last:float=game.forest.height(a.x,a.y)
  for j in range(1,steps+1):
   var p:=a.lerp(b,float(j)/steps)
   var h:float=game.forest.height(p.x,p.y)
   assert(is_finite(h))
   max_grade=maxf(max_grade,absf(h-last))
   last=h
 assert(max_grade<0.7,"Grade "+str(max_grade))
 assert(game.merchant_stations.size()==3 and game.forge_stations.size()==3)
 var d=game.forest.terrain.get("data")
 assert(d.get_control_base_id(Vector3(365,0,184))==2)
 assert(d.get_control_base_id(Vector3(320,0,150)) in [0,1])
 game.select(root.get_node("RaceDB").order.find("corvo"))
 game.play()
 await physics_frame
 for x in [254.0,255.0,256.0,257.0,510.0,511.0,512.0,513.0,670.0]:
  var z:=184.0 if x<500.0 else (132.0 if x<600.0 else 144.0)
  var h:float=game.forest.height(x,z)
  game.hero.position=Vector3(x,h,z)
  game.grounded=true
  game.vy=0.0
  game.move_hero(0.016)
  assert(game.grounded and absf(game.hero.position.x-x)<0.2)
 game.hero.position=game.merchant_stations[1].position
 assert(game.near_merchant() and game.merchant_station==game.merchant_stations[1])
 game.hero.position=game.forge_stations[2].position
 assert(game.near_forge() and game.forge_station==game.forge_stations[2])
 print("WORLD_EXPANSION_OK maxgrade ",max_grade," NPCs ",w.residents.size()," mobs ",game.mobs.size())
 game.free();quit()
