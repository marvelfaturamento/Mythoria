extends SceneTree
func _initialize(): call_deferred("run")
func hero_width(h) -> float:
	return h.original_shoulder_width
func run():
	var game=load("res://vale.tscn").instantiate()
	root.add_child(game)
	var db=root.get_node("RaceDB")
	game.sex="F"
	for id in ["elfa_noturna","humano"]:
		if not db.model_exists(id,"F"): continue
		game.select(db.order.find(id))
		var h=game.hero
		var s: Skeleton3D=h.skeleton
		var chest:=s.find_bone("UpperChest")
		var arm:=s.find_bone("LeftUpperArm")
		var center:=s.get_bone_global_rest(chest).origin
		var width:=maxf(hero_width(h),absf(s.get_bone_global_rest(arm).origin.x-center.x))
		var a=h.model_mesh.mesh.surface_get_arrays(0)
		var vs:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
		var js:PackedInt32Array=a[Mesh.ARRAY_BONES]
		var ws:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS]
		var slots:=int(js.size()/vs.size())
		var indices:=PackedInt32Array()
		for i in vs.size():
			var v:=vs[i]-center
			if absf(v.x)<width*0.78 and v.y> -0.15 and v.y<0.06 and v.z>0.045: indices.append(i)
		print(id," chest samples ",indices.size()," width ",width)
		assert(indices.size()>100)
		var count:=0
		var amount:=0.0
		var max_amount:=0.0
		for i in indices:
			var w:=0.0
			var weights_sum:=0.0
			for k in slots:
				var j:=i*slots+k
				var bn:=s.get_bone_name(h.contact_binds[js[j]][0])
				weights_sum+=ws[j]
				if "Arm" in bn or "Shoulder" in bn: w+=ws[j]
			assert(absf(weights_sum-1.0)<0.002)
			amount+=w
			max_amount=maxf(max_amount,w)
			count+=1
		print("arm weights ",amount/maxi(count,1)," max ",max_amount)
		assert(amount/maxi(count,1)<0.015)
		for state in ["shared/Dance","shared/Freestyle dance","shared/The twist","shared/Arms folded","shared/Shaking head no"]:
			h.play(StringName(state),0)
			var clip: Animation=h.anim.get_animation(h._names[StringName(state)])
			var rotations={}
			var positions={}
			for track in clip.get_track_count():
				var bone:=s.find_bone(String(clip.track_get_path(track)).get_slice(":",1))
				if clip.track_get_type(track)==Animation.TYPE_ROTATION_3D: rotations[bone]=track
				elif clip.track_get_type(track)==Animation.TYPE_POSITION_3D: positions[bone]=track
			var maxi_m:=0.0
			var sum:=0.0
			var n:=0
			var rest:=s.get_bone_global_rest(chest).affine_inverse()
			for t in 24:
				var p=h._clip_pose(clip,clip.length*t/24.0,rotations,positions)
				var inv:Transform3D=p[chest].affine_inverse()
				var transforms:Array[Transform3D]=[]
				for bind in h.contact_binds: transforms.append(inv*p[bind[0]]*bind[1])
				for k in range(0,indices.size(),maxi(1,indices.size()/250)):
					var i:=indices[k]
					var v:=vs[i]
					var pos:=Vector3.ZERO
					for j in slots: pos+=(transforms[js[i*slots+j]]*v)*ws[i*slots+j]
					var err:=pos.distance_to(rest*v)
					maxi_m=maxf(maxi_m,err)
					sum+=err
					n+=1
			print(state," chest-relative mean/max deformation ",sum/maxi(1,n)," ",maxi_m)
			assert(sum/maxi(1,n)<0.005 and maxi_m<0.025)
			if state.trim_prefix("shared/") in h.GROUNDED_DANCES or state=="shared/Arms folded":
				for track in clip.get_track_count():
					var kind:=clip.track_get_type(track)
					if clip.track_get_key_count(track)<2: continue
					var first:Variant=clip.track_get_key_value(track,0)
					var last:Variant=clip.track_get_key_value(track,clip.track_get_key_count(track)-1)
					if kind==Animation.TYPE_ROTATION_3D:
						assert((first as Quaternion).angle_to(last)<0.001)
					elif kind==Animation.TYPE_POSITION_3D:
						assert((first as Vector3).distance_to(last)<0.0001)
	print("TORSO_SOCIAL_QUALITY_OK")
	game.free()
	quit()
