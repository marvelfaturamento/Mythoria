extends SceneTree
## O robe nunca deixa coxa, joelho ou canela sairem pelo pano durante os
## movimentos, balanca quando o corpo anda e o capacete assenta no cranio.
const C=preload("res://scripts/characters/item_catalog.gd")
const V=preload("res://scripts/characters/equipment_visuals.gd")
const Shared=preload("res://scripts/characters/shared_animations.gd")
var bad:Array[String]=[]
var spot:=""
func _initialize()->void:call_deferred("run")
## Maior distancia (m) que um ponto real da perna passa para fora do pano.
func leak(m,robe,data:Array,lo:float)->float:
	var rig:Skeleton3D=m.skeleton;var worst:=0.0;var inv:Dictionary={}
	for d in data:
		for i in range(0,d.vertices.size(),7):
			var name:String=d.names[i]
			if not (name.ends_with("UpperLeg") or name.ends_with("LowerLeg")) or d.protected[i]:continue
			if not inv.has(name):
				var b:=Shared.target_bone(rig,name);inv[name]=rig.get_bone_global_pose(b)*rig.get_bone_global_rest(b).affine_inverse()
			var p:Vector3=inv[name]*(d.to_rig*d.vertices[i])
			var t:float=(robe.origin_now.y-robe.waist_drop-p.y)/robe.length
			if t<0.14 or t>lo:continue
			var need:float=robe.reach(p)
			if need>0.0:
				var over:=Vector2(p.x-robe.origin_now.x,p.z-robe.origin_now.z).length()-need
				if over>worst:worst=over;spot="%s t=%.2f"%[name,t]
	return worst
func run()->void:
	var Model=load("res://scripts/characters/character_model.gd")
	for who in [["corvo","M",2],["humano","F",5],["velyriano","F",5],["kitsune","M",6],["orc","M",6],["minotauro","M",2]]:
		var m=Model.new();root.add_child(m)
		if not m.setup(who[0],who[1]):m.free();continue
		var items:={}
		for slot in ["Peitoral","Calças","Botas","Cinto","Capacete"]:items[slot]=C.fresh({"kind":"equip","slot":slot,"class":who[2],"rarity":4,"power":1},true)
		V.apply(m,items,"Tecido",who[0],false);var robe=null;var helm=null
		for n in m.model_mesh.get_node("EquippedArmor").get_children():
			if n.get_meta("robe_hem",false):robe=n
			if n.get_meta("slot","")=="Capacete":helm=n
		if not robe:bad.append("sem robe: "+who[0]);m.free();continue
		if not helm or not helm.has_meta("volume_set"):bad.append("sem capacete: "+who[0])
		var data:=V.geometry(m.skeleton,m.model_mesh,who[0]);var swing:=0.0
		for clip in [&"CombatIdle",&"Run",&"Walk",&"Backpedal",&"Jump",&"MagicAttack",&"shared/Dance"]:
			if not m.has_clip(clip):continue
			m.play(clip,0.0);var worst:=0.0
			for i in 48:
				if clip==&"Run":m.position.z-=0.09
				await process_frame
				if clip==&"Run":swing=maxf(swing,robe.offsets[robe.offsets.size()-1].length())
				if i%6==5:worst=maxf(worst,leak(m,robe,data,0.97))
			print("robe %s %s: perna para fora %.1f cm %s"%[who[0],clip,worst*100.0,spot])
			if worst>0.04:bad.append("perna atravessa o robe: %s %s %.1f cm"%[who[0],clip,worst*100.0])
		if swing<0.01:bad.append("robe sem balanco: "+who[0])
		m.free()
	for b in bad:print("ERRO ",b)
	print("ROBE_MOTION_OK" if bad.is_empty() else "FALHAS");quit(0 if bad.is_empty() else 1)
