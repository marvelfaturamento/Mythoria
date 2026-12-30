extends RefCounted
## Equipment skeleton contract: use the hero's ORIGINAL global rest joints.
## A plate is attached to one anatomical bone, never to a clothing mask.
## Keeping the deforming skeleton and inverse bind matrices intact avoids
## breaking its skin, finger animations and the shared animation retargeter.
const Shared=preload("res://scripts/characters/shared_animations.gd")
const Grip=preload("res://scripts/characters/hand_grip.gd")

static func joint(rig:Skeleton3D,name:String)->Vector3:
	var bone:=Shared.target_bone(rig,name)
	return rig.get_bone_global_rest(bone).origin if bone>=0 else Vector3.ZERO

static func shoulder_bone(rig:Skeleton3D,side:String)->String:
	for name in [side+"Shoulder","UpperChest","Chest",side+"UpperArm"]:
		if Shared.target_bone(rig,name)>=0:return name
	return side+"UpperArm"

static func frame(origin:Vector3,direction:Vector3,forward:Vector3)->Transform3D:
	var y:=direction.normalized()
	if y.is_zero_approx():y=Vector3.UP
	var z:=(forward-y*forward.dot(y)).normalized()
	if z.is_zero_approx():z=(Vector3.RIGHT-y*Vector3.RIGHT.dot(y)).normalized()
	var x:=y.cross(z).normalized()
	return Transform3D(Basis(x,y,x.cross(y).normalized()),origin)

static func volume(xf:Transform3D,center:Vector3,size:Vector3,binding:String)->Dictionary:
	return {"frame":xf,"bounds":AABB(xf.affine_inverse()*center-size*0.5,size),"binding":binding}

## Calibrated humanoid volumes. Measurements scale with joint lengths rather
## than the imported armor's original character or a vertex weight spill.
static func limbs(rig:Skeleton3D,slot:String,forward:Vector3,height:float,key:String,data:Array=[])->Dictionary:
	var result:Dictionary={}
	var hips:=joint(rig,"Hips")
	for side in ["Left","Right"]:
		var shoulder:=joint(rig,side+"UpperArm")
		var elbow:=joint(rig,side+"LowerArm")
		var wrist:=joint(rig,side+"Hand")
		var hip:=joint(rig,side+"UpperLeg")
		var knee:=joint(rig,side+"LowerLeg")
		var ankle:=joint(rig,side+"Foot")
		var outward:=Vector3(signf(shoulder.x-hips.x),0,0)
		if outward.is_zero_approx():outward=Vector3.RIGHT if side=="Left" else Vector3.LEFT
		var arm:=shoulder.distance_to(elbow)
		var forearm:=elbow.distance_to(wrist)
		var thigh:=hip.distance_to(knee)
		match slot:
			"Ombreiras":
				if arm<height*0.04 or Shared.target_bone(rig,side+"UpperArm")<0 or Shared.target_bone(rig,side+"LowerArm")<0:continue
				var xf:=frame(shoulder,elbow-shoulder,forward)
				# The pivot is inside the deltoid, NOT at the outer surface.
				# Place the shell outboard of this pivot, proportional to the
				# real upper-arm length, and measure only the deltoid region.
				var center:=shoulder+outward*arm*0.28+Vector3.UP*arm*0.11
				var size:=Vector3(0.80,0.79,0.83)*arm
				var rx:=0.0;var rz:=0.0
				var inv:=xf.affine_inverse()
				for d in data:
					for i in d.vertices.size():
						if d.names[i] not in [side+"Shoulder",side+"UpperArm"] or d.hair[i]:continue
						var p:Vector3=d.to_rig*d.vertices[i]
						var local:=inv*p
						if local.y< -arm*0.16 or local.y>arm*0.40 or (p-shoulder).dot(outward)< -arm*0.12:continue
						if absf(local.x)>arm*0.55 or absf(local.z)>arm*0.60:continue
						rx=maxf(rx,absf(local.x));rz=maxf(rz,absf(local.z))
				size.x=clampf(maxf(size.x,rx*1.75),arm*0.80,arm*0.99)
				size.z=clampf(maxf(size.z,rz*1.80),arm*0.83,arm*1.10)
				if key.begins_with("boss"):size*=1.08
				result[side+"UpperArm"]=volume(xf,center,size,shoulder_bone(rig,side))
			"Calças":
				if thigh<height*0.08:continue
				var xf:=frame(hip,knee-hip,forward)
				var center:=hip.lerp(knee,0.16)+outward*thigh*0.025+forward*thigh*0.038
				result[side+"ThighPlate"]=volume(xf,center,Vector3(0.43,0.50,0.42)*thigh,side+"UpperLeg")
				var kf:=frame(knee,ankle-knee,forward)
				result[side+"Knee"]=volume(kf,knee+Vector3.UP*thigh*0.012+forward*thigh*0.08,Vector3(0.34,0.32,0.29)*thigh,side+"LowerLeg")
			"Luvas":
				var palm:=Grip.palm(rig,side)
				if palm.is_empty():continue
				var index:Vector3=rig.get_bone_global_rest(palm.fingers.Index1).origin
				var pinky:Vector3=rig.get_bone_global_rest(palm.fingers.Pinky1).origin
				var knuckles:Vector3=(index+pinky)*0.5
				var length:=knuckles.distance_to(wrist)
				var width:=index.distance_to(pinky)
				if length<height*0.01 or width<height*0.01:continue
				var y:Vector3=-palm.along
				var x:Vector3=palm.across
				if x.cross(y).dot(forward)<0:x=-x
				var z:=x.cross(y).normalized()
				x=y.cross(z).normalized()
				var xf:=Transform3D(Basis(x,y,z),wrist)
				result[side+"Hand"]=volume(xf,wrist.lerp(knuckles,0.50),Vector3(width*1.55,length*1.10,width*1.03),side+"Hand")
			"Munhequeiras":
				if forearm<height*0.04:continue
				var xf:=frame(elbow,wrist-elbow,forward)
				result[side+"LowerArm"]=volume(xf,elbow.lerp(wrist,0.53),Vector3(0.60,0.78,0.57)*forearm,side+"LowerArm")
	return result
