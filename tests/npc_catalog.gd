extends SceneTree
const NPC = preload("res://scripts/characters/npc_model.gd")
const IDS = ["orc","orc-female","skeleton-warrior","skeleton-mage","elf-ranger","elf-female","farmer","elf","scout","forest-ranger","miller","villager","hooded-ranger","marcus","dante","amara","elena","kofi","erik"]
func _initialize(): call_deferred("run")
func run():
 var count := 0
 for id in IDS:
  var npc := NPC.new()
  root.add_child(npc)
  assert(npc.setup("res://assets/npcs/"+id+"/model.glb"),id)
  for clip in ["Idle","Walk","Run","Attack_Punch","Cast_Spell","Hit_React","Death"]:
   assert(npc.play_clip(clip,0),id+" "+clip)
   npc.animation_player.advance(0)
   var a := npc.animation_player.get_animation(npc.animation_player.current_animation)
   assert(a.get_track_count()>=17)
   for phase in [0.0,0.33,0.66,0.99]:
    npc.animation_player.seek(a.length*phase,true)
    npc.skeleton.force_update_all_bone_transforms()
    for bone in npc.skeleton.get_bone_count():
     assert(npc.skeleton.get_bone_global_pose(bone).origin.is_finite())
  print(id," ",npc.skeleton.get_bone_count()," bones, seven clips OK")
  count+=1
  npc.free()
 assert(count==19)
 print("NPC_CATALOG_OK")
 quit()
