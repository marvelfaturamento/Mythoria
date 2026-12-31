extends SceneTree
## Toda raca com ossos de cauda precisa mexe-la; e a pele em volta da raiz
## nao pode rasgar na corrida (esticamento medido aresta por aresta).
var skeleton: Skeleton3D
var bones: Array[int] = []
var swing := 0.0
var last: Dictionary = {}
var jerk := 0.0

func _initialize(): call_deferred("run")

func observe() -> void:
	for b in bones:
		var q := skeleton.get_bone_pose_rotation(b)
		swing = maxf(swing,rad_to_deg(q.angle_to(skeleton.get_bone_rest(b).basis.get_rotation_quaternion())))
		if last.has(b): jerk = maxf(jerk,rad_to_deg(q.angle_to(last[b])))
		last[b] = q

# Maior distancia extra entre dois vertices vizinhos na regiao do quadril.
func tear(model) -> float:
	var actor: MeshInstance3D=model.model_mesh
	var binds: Array[Transform3D]=[]
	var rests: Array[Transform3D]=[]
	for i in actor.skin.get_bind_count():
		var b := actor.skin.get_bind_bone(i)
		if b<0: b=skeleton.find_bone(actor.skin.get_bind_name(i))
		binds.append(skeleton.get_bone_global_pose(b)*actor.skin.get_bind_pose(i) if b>=0 else Transform3D.IDENTITY)
		rests.append(skeleton.get_bone_global_rest(b)*actor.skin.get_bind_pose(i) if b>=0 else Transform3D.IDENTITY)
	var masks: Dictionary=actor.get_meta("tail_region_masks",{})
	var worst := 0.0
	for s in masks:
		var a := actor.mesh.surface_get_arrays(s)
		var v: PackedVector3Array=a[Mesh.ARRAY_VERTEX]
		var j: PackedInt32Array=a[Mesh.ARRAY_BONES]
		var w: PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS]
		var index: PackedInt32Array=a[Mesh.ARRAY_INDEX]
		var stride := int(j.size()/v.size())
		var posed := {}
		for t in range(0,index.size(),3):
			var touches := false
			for e in 3: touches=touches or masks[s][index[t+e]]!=0
			if not touches: continue
			for e in 3:
				var i := index[t+e]
				if posed.has(i): continue
				var p := Vector3.ZERO
				var r := Vector3.ZERO
				for q in stride:
					p+=(binds[j[i*stride+q]]*v[i])*w[i*stride+q]
					r+=(rests[j[i*stride+q]]*v[i])*w[i*stride+q]
				posed[i]=[p,r]
			for e in 3:
				var x := index[t+e]
				var y := index[t+(e+1)%3]
				worst=maxf(worst,posed[x][0].distance_to(posed[y][0])-posed[x][1].distance_to(posed[y][1]))
	return worst

func run():
	var db=root.get_node("RaceDB")
	var count := 0
	for id in db.order:
		for sex in ["M","F"]:
			if not db.model_exists(id,sex): continue
			var model=load("res://scripts/characters/character_model.gd").new()
			root.add_child(model)
			assert(model.setup(id,sex))
			skeleton=model.skeleton
			bones.clear()
			for b in skeleton.get_bone_count():
				if "tail" in skeleton.get_bone_name(b).to_lower(): bones.append(b)
			if bones.is_empty():
				model.free()
				continue
			assert(skeleton.has_node("TailMotion"),id+" "+sex+": cauda sem movimento")
			swing=0.0
			jerk=0.0
			last.clear()
			skeleton.skeleton_updated.connect(observe)
			model.play(&"Run",0.0)
			var torn := 0.0
			for i in 150:
				# Corre, faz curva e salta.
				model.rotation.y+=2.4/60.0 if i>50 and i<95 else 0.0
				model.position+=-model.global_basis.z*5.7/60.0
				if i>100: model.position.y=maxf(0.0,7.0*(i-100)/60.0-9.0*pow((i-100)/60.0,2))
				await process_frame
				if i%10==0: torn=maxf(torn,tear(model))
			print("%-12s %s ossos %d  gira %.1f graus  por quadro %.1f  rasgo %.1f cm"%[id,sex,bones.size(),swing,jerk,torn*100])
			assert(swing>4.0 and swing<40.0,id+" "+sex)
			assert(jerk<6.0,id+" "+sex+": cauda em chicote")
			assert(torn<0.045,id+" "+sex+": malha rasgada")
			count+=1
			model.free()
	print("TAIL_MOTION_OK: ",count)
	quit()
