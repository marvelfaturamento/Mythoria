extends SkeletonModifier3D
## Native humanoid hand/hip clearance. Runs after animation, before skinning.
## Bone-local ellipsoids are fitted to the actual body, not to a human preset.
var regions: Array[Dictionary] = []
var arms: Array[Dictionary] = []
var hip := -1
var margin := 0.008

func install(rig: Skeleton3D, mesh: MeshInstance3D, height: float) -> bool:
	hip=rig.find_bone("Hips")
	if hip<0 or not mesh.skin or not mesh.mesh: return false
	margin=height*0.004
	var binds: Array[int]=[]
	for i in mesh.skin.get_bind_count():
		var b:=mesh.skin.get_bind_bone(i)
		if b<0:b=rig.find_bone(mesh.skin.get_bind_name(i))
		binds.append(b)
	var pelvis:=rig.get_bone_global_rest(hip).origin
	for side in ["Left","Right"]:
		var thigh:=rig.find_bone(side+"UpperLeg")
		var knee:=rig.find_bone(side+"LowerLeg")
		var arm:=rig.find_bone(side+"UpperArm")
		var hand:=rig.find_bone(side+"Hand")
		if mini(mini(thigh,knee),mini(arm,hand))<0:return false
		var top:=rig.get_bone_global_rest(thigh).origin
		var bottom:=rig.get_bone_global_rest(knee).origin
		var sign_side:=signf(top.x-pelvis.x)
		var length:=top.distance_to(bottom)
		# Cross sections of the real thigh, then a separate pelvis section.
		for fraction in [0.15,0.45,0.75,-0.20]:
			var anchor:=hip if fraction<0.0 else thigh
			var y:=lerpf(top.y,bottom.y,fraction)
			var low:=Vector3(INF,y,INF)
			var high:=Vector3(-INF,y,-INF)
			var samples:=0
			for s in mesh.mesh.get_surface_count():
				var data:=mesh.mesh.surface_get_arrays(s)
				var v:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
				var ids:PackedInt32Array=data[Mesh.ARRAY_BONES]
				var weights:PackedFloat32Array=data[Mesh.ARRAY_WEIGHTS]
				var slots:=int(ids.size()/v.size())
				for i in v.size():
					var p:=v[i]
					if absf(p.y-y)>length*0.10 or (p.x-pelvis.x)*sign_side<0.0:continue
					var body_weight:=0.0
					for k in slots:
						var bone:=binds[ids[i*slots+k]]
						if bone==hip or bone==thigh or bone==knee or (bone>=0 and ("Spine" in rig.get_bone_name(bone) or "Chest" in rig.get_bone_name(bone))):
							body_weight+=weights[i*slots+k]
					if body_weight<0.85:continue
					low.x=minf(low.x,p.x);low.z=minf(low.z,p.z)
					high.x=maxf(high.x,p.x);high.z=maxf(high.z,p.z)
					samples+=1
			if samples<12:continue
			var center:=(low+high)*0.5
			var radii:=Vector3(maxf((high.x-low.x)*0.5,0.03),length*0.23,maxf((high.z-low.z)*0.5,0.03))
			regions.append({"bone":anchor,"rest_inv":rig.get_bone_global_rest(anchor).affine_inverse(),"center":center,"radii":radii})
		var probes:Array[Dictionary]=[]
		# Wrist, palm, and actual articulated finger joints.
		probes.append({"bone":hand,"offset":Vector3.ZERO,"radius":height*0.023})
		var palm:=Vector3.ZERO
		var count:=0
		for digit in ["Index","Middle","Ring","Pinky","Thumb"]:
			for number in [1,2,3]:
				var finger:=rig.find_bone(side+"Hand"+digit+str(number))
				if finger<0:continue
				probes.append({"bone":finger,"offset":Vector3.ZERO,"radius":height*0.011})
				if number==1:
					palm+=rig.get_bone_global_rest(finger).origin
					count+=1
		if count>0:
			var local:=rig.get_bone_global_rest(hand).affine_inverse()*(palm/float(count))
			probes.append({"bone":hand,"offset":local,"radius":height*0.025})
		arms.append({"arm":arm,"sign":sign_side,"probes":probes})
	return regions.size()>=6 and arms.size()==2

func _process_modification() -> void:
	var rig:=get_skeleton()
	if rig:solve(rig)

func _exit_distance(point: Vector3, direction: Vector3, probe_radius: float, region: Dictionary, rig: Skeleton3D) -> float:
	var move:Transform3D=rig.get_bone_global_pose(region.bone)*region.rest_inv
	var inv:=move.affine_inverse()
	var radii:Vector3=region.radii+Vector3.ONE*(probe_radius+margin)
	var p:Vector3=(inv*point-region.center)/radii
	var d:Vector3=(inv.basis*direction)/radii
	var c:=p.length_squared()-1.0
	if c>=0: return 0.0
	var a:=d.length_squared()
	var b:=p.dot(d)
	return maxf(0.0,(-b+sqrt(maxf(0.0,b*b-a*c)))/maxf(a,0.0001))

func _worst(rig: Skeleton3D, entry: Dictionary, outward: Vector3) -> Dictionary:
	var worst:=0.0
	var sample:=Vector3.ZERO
	for probe in entry.probes:
		var point:Vector3=rig.get_bone_global_pose(probe.bone)*probe.offset
		for region in regions:
			var distance:=_exit_distance(point,outward,probe.radius,region,rig)
			if distance>worst:
				worst=distance;sample=point
	return {"distance":worst,"point":sample}

func max_penetration(rig: Skeleton3D) -> float:
	var lateral:=_lateral(rig)
	var worst:=0.0
	for entry in arms:
		worst=maxf(worst,_worst(rig,entry,lateral*float(entry.sign)).distance)
	return worst

func _lateral(rig: Skeleton3D) -> Vector3:
	var rest:=rig.get_bone_global_rest(hip)
	return (rig.get_bone_global_pose(hip).basis*rest.basis.inverse()*Vector3.RIGHT).normalized()

func solve(rig: Skeleton3D) -> void:
	rig.force_update_all_bone_transforms()
	var lateral:=_lateral(rig)
	for entry in arms:
		var outward:=lateral*float(entry.sign)
		var arm:int=entry.arm
		var parent:=rig.get_bone_parent(arm)
		for iteration in 7:
			var result:=_worst(rig,entry,outward)
			var distance:float=result.distance
			if distance<0.001:break
			var pose:=rig.get_bone_global_pose(arm)
			var vector:Vector3=result.point-pose.origin
			if vector.length()<0.001:break
			var target:Vector3=vector+outward*(distance+margin)
			var delta:=Quaternion(vector.normalized(),target.normalized())
			# Rotate the upper arm only. Children (elbow, wrist, fingers,
			# held equipment) follow their existing hierarchy and animation.
			var parent_basis:=rig.get_bone_global_pose(parent).basis if parent>=0 else Basis.IDENTITY
			var local_delta:Basis=parent_basis.inverse()*Basis(delta)*parent_basis
			rig.set_bone_pose_rotation(arm,(local_delta.get_rotation_quaternion()*rig.get_bone_pose_rotation(arm)).normalized())
			rig.force_update_all_bone_transforms()
