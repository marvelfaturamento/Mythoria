extends SceneTree
const Roads = preload("res://scripts/maps/region_roads.gd")
const Assets = preload("res://scripts/maps/expansion_assets.gd")
const NPC = preload("res://scripts/characters/npc_model.gd")
func _initialize(): call_deferred("run")
func run():
 var test_parent := Node3D.new()
 root.add_child(test_parent)
 var path:=Roads.build(test_parent,Vector2.ZERO,[[Vector2.ZERO,Vector2(8,5),Vector2(12,6)]],func(x:float,z:float):return 0.2*sin(x)+0.1*cos(z))
 assert(path!=null)
 var a:=path.mesh.surface_get_arrays(0)
 var vertices:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
 var normals:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
 assert(vertices.size()>500)
 for v in vertices:
  assert(absf(v.y-0.035-0.2*sin(v.x)-0.1*cos(v.z))<0.001)
 print("Road samples: ",vertices.size()," normal: ",normals[0])
 assert(normals[0].y>0.0)
 var cliff:=Roads.build(test_parent,Vector2.ZERO,[[Vector2.ZERO,Vector2(10,0)]],func(x:float,z:float):return x*4)
 assert(cliff==null)
 for spec in [["nature","Flower_4_Group.gltf"],["props","Stall_Empty.gltf"],["props","Anvil_Log.gltf"],["weapons","sword_A.gltf"],["buildings","Wolfhold_Barracks_II.glb"],["buildings","Avonmere_House_II.glb"],["buildings","Granite_Legion_Watchtower_III.glb"]]:
  var model:=Assets.spawn(test_parent,spec[0],spec[1],Vector3.ZERO,1.0)
  assert(model!=null,spec[1])
  print(spec[1]," OK")
 for spec in ["monsters/Imp.glb","monsters/Puglin.glb","races/Elf_Female.glb","races/Elf_Male.glb","races/Orc_Female.glb","races/Orc_Male.glb"]:
  var npc:=NPC.new()
  test_parent.add_child(npc)
  assert(npc.setup(Assets.ROOT+spec),spec)
  for clip in ["Idle","Walk","Attack_Punch","Cast_Spell","Death"]:
   assert(npc.play_clip(clip,0),spec+" "+clip)
   npc.animation_player.advance(0)
  npc.free()
  print(spec," rig OK")
 test_parent.free()
 var game=load("res://vale.tscn").instantiate()
 root.add_child(game)
 await process_frame
 assert(game.forest!=null)
 assert(game.get_node_or_null("RegionalRoads")!=null)
 assert(game.mobs.size()>5)
 assert(game.herb_nodes.size()>0)
 assert(is_instance_valid(game.merchant_station) and is_instance_valid(game.forge_station))
 var animated:=0
 for m in game.mobs:
  if is_instance_valid(m.get("visual")): animated+=1
 print("Animated enemies: ",animated," of ",game.mobs.size())
 assert(animated>=4)
 game.select(root.get_node("RaceDB").order.find("corvo"))
 game.play()
 assert(game.hero.uses_shared_gait)
 assert(game.hero.position.distance_to(game.spawn_point)<1.0)
 var enemy=game.mobs[0]
 game.damage(enemy,9999)
 assert(enemy.hp<=0 and enemy.has("loot"))
 assert(enemy.visual.current=="Death")
 game.reset_enemy(enemy)
 assert(enemy.visual.current=="Idle")
 print("EXPANSION_ASSETS_OK")
 game.free()
 quit()
