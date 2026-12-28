extends SceneTree
const C=preload("res://scripts/characters/item_catalog.gd")
const M=preload("res://scripts/characters/character_model.gd")
const V=preload("res://scripts/characters/equipment_visuals.gd")
func _initialize():call_deferred("run")
func run():
 var m=M.new();root.add_child(m);assert(m.setup("elfa_noturna","F"))
 var models=C.library_entries(8);var uniq:Dictionary={}
 for item in models:
  uniq[item.model_source+"|"+item.model_asset]=true
 print("LIBRARY ",models.size()," models ",uniq.size())
 for key in ["sword_epee","sword_viking","dagger_misericordia","shield_round","shield_kite","hammer_medieval","axe_A","staff_A","bow_A_withString"]:
  var item:Dictionary={}
  for it in models:
   if it.get("weapon_key","")==key:item=it;break
  assert(not item.is_empty())
  var weapon=V.weapon_model(key,3,item);print(key," ",weapon.get_meta("model_asset","FALLBACK"));assert(weapon.has_meta("model_asset"));weapon.free()
 var data=V.geometry(m.skeleton,m.model_mesh,"elfa_noturna")
 var holder=Node3D.new();m.model_mesh.add_child(holder)
 for spec in [["Stuffin3D","knight-breastplate","Peitoral"],["Stuffin3D","knight-pauldrons","Ombreiras"],["Seahill","breastplate","Peitoral"],["Seahill","chain_mail","Calças"],["Seahill","helmet","Capacete"]]:
  var item={"model_source":spec[0],"model_asset":spec[1],"slot":spec[2],"rarity":3,"class":1,"kind":"equip"}
  var piece=V.Stuffin.fit(m.skeleton,m.model_mesh,holder,data,spec[2],item,"Placas","elfa_noturna",V.mask(spec[2])) if spec[0]=="Stuffin3D" else V.Sea.fit(m.skeleton,m.model_mesh,holder,data,spec[2],item,"Placas","elfa_noturna",V.mask(spec[2]))
  print(spec," -> ",piece)
  assert(piece!=null)
  piece.free()
 print("LIBRARY_MODELS_OK")
 quit()
