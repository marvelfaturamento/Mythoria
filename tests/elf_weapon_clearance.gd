extends SceneTree
const M=preload("res://scripts/characters/character_model.gd")
const V=preload("res://scripts/characters/equipment_visuals.gd")
func _initialize():call_deferred("run")
func run():
 var m=M.new();root.add_child(m);assert(m.setup("elfa_noturna","F"))
 V.apply(m,{"Arma principal":{"name":"Martelo","slot":"Arma principal","rarity":4,"class":1,"weapon_key":"hammer_A"},"Arma secundária":{"name":"Escudo","slot":"Arma secundária","rarity":4,"class":1,"weapon_key":"shield_tower"},"Ombreiras":{"slot":"Ombreiras","rarity":4}},"Placas","elfa_noturna")
 var rig=m.skeleton
 var hammer:Node3D;var shield:Node3D
 for part in rig.get_node("EquippedAttachments").get_children():
  if part.get_meta("slot")=="Arma principal":hammer=part
  else:shield=part
 var head=V.bone(rig,"Head");var arm=V.bone(rig,"LeftUpperArm")
 var best_h=INF;var best_s=INF
 m.anim.play(m._names[&"Run"],0.0);m.anim.advance(0)
 for i in 40:
  m.anim.seek(float(i)/40*m.anim.current_animation_length,true);rig.force_update_all_bone_transforms()
  V.update_sword_carry(rig,true,1.0)
  for part in [hammer,shield]:
   var root_node=part.get_child(0);var pose=rig.get_bone_global_pose(rig.find_bone(part.bone_name))
   var center=rig.get_bone_global_pose(head if part==hammer else arm).origin
   for node in root_node.find_children("*","MeshInstance3D",true,false):
    var mesh_xf=root_node.transform*node.transform
    for surf in node.mesh.get_surface_count():
     var arrays=node.mesh.surface_get_arrays(surf)
     if arrays[Mesh.ARRAY_VERTEX]==null:continue
     for v in arrays[Mesh.ARRAY_VERTEX]:
      var dist=(pose*mesh_xf*v).distance_to(center)
      if part==hammer:best_h=minf(best_h,dist)
      else:best_s=minf(best_s,dist)
 print("CLEARANCES head ",best_h," shoulder ",best_s)
 assert(best_h>0.24 and best_s>0.15)
 print("ELF_WEAPON_CLEARANCE_OK")
 quit()
