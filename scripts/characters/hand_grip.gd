extends SkeletonModifier3D
## Animation is evaluated first; only fingers on an equipped hand are posed.
const Shared=preload("res://scripts/characters/shared_animations.gd")
var grip_sides:Array[String]=[]

static func fingers(rig:Skeleton3D,side:String)->Dictionary:
	var found:Dictionary={}
	for b in rig.get_bone_count():
		var name:=Shared.source_bone(rig.get_bone_name(b),rig)
		var normalized:=name.to_lower().replace("_","").replace(".","")
		for f in ["Index","Middle","Ring","Pinky","Thumb"]:
			for k in range(1,4):
				if normalized== (side+"Hand"+f+str(k)).to_lower():found[f+str(k)]=b
				elif normalized== (f+str(k)+side).to_lower():found[f+str(k)]=b
	return found

static func palm(rig:Skeleton3D,side:String)->Dictionary:
	var f:=fingers(rig,side)
	var hand:=Shared.target_bone(rig,side+"Hand")
	if hand<0 or not f.has("Index1") or not f.has("Pinky1"):return {}
	var wrist:=rig.get_bone_global_rest(hand).origin
	var index:=rig.get_bone_global_rest(f.Index1).origin
	var pinky:=rig.get_bone_global_rest(f.Pinky1).origin
	var across:=(index-pinky).normalized()
	var along:=((index+pinky)*0.5-wrist).normalized()
	if across.length_squared()<0.01 or along.length_squared()<0.01:return {}
	var sign_side:= -1.0 if side=="Left" else 1.0
	var palm_normal:=(across.cross(along)*sign_side).normalized()
	return {"fingers":f,"across":across,"along":along,"center":wrist.lerp((index+pinky)*0.5,0.80)+palm_normal*index.distance_to(pinky)*0.20,"normal":palm_normal}

func _process_modification()->void:
	var rig:=get_skeleton()
	if not rig:return
	for side in grip_sides:
		var p:=palm(rig,side)
		if p.is_empty():continue
		var f:Dictionary=p.fingers
		var sign_side:= -1.0 if side=="Left" else 1.0
		for name in f:
			var b:int=f[name]
			var joint:=int(str(name).right(1))
			var thumb:=str(name).begins_with("Thumb")
			var curl:float=[63.0,82.0,58.0][joint-1]
			var rest:=rig.get_bone_rest(b).basis.get_rotation_quaternion()
			var axis:Vector3=(rig.get_bone_global_rest(b).basis.inverse()*p.across).normalized()
			if thumb:
				# Oppose the index across the handle, in the animated wrist frame.
				var hand:=Shared.target_bone(rig,side+"Hand")
				var wrist:=rig.get_bone_global_pose(hand)*rig.get_bone_global_rest(hand).affine_inverse()
				var span:=rig.get_bone_global_rest(f.Index1).origin.distance_to(rig.get_bone_global_rest(f.Pinky1).origin)
				var target:Vector3=wrist*(p.center+p.normal*span*0.29+p.across*span*(0.48-0.15*joint))
				var base:=rig.get_bone_global_pose(rig.get_bone_parent(b))*rig.get_bone_rest(b)
				var children:=rig.get_bone_children(b)
				var local:=rig.get_bone_rest(children[0]).origin.normalized() if not children.is_empty() else Vector3.UP
				var aim:Vector3=(base.affine_inverse()*target).normalized()
				if aim.is_zero_approx() or local.is_zero_approx():continue
				var turn:=Quaternion(local,aim)
				var limit:=deg_to_rad(68.0 if joint==1 else 55.0)
				var bend:=Quaternion.IDENTITY.slerp(turn,minf(1.0,limit/maxf(0.001,turn.get_angle())))
				rig.set_bone_pose_rotation(b,(rest*bend).normalized())
			else:
				var children:=rig.get_bone_children(b)
				var global_rest:=rig.get_bone_global_rest(b)
				var direction:Vector3=p.along
				if not children.is_empty():direction=(rig.get_bone_global_rest(children[0]).origin-global_rest.origin).normalized()
				var bend_axis:=direction.cross(p.normal).normalized()
				if bend_axis.length_squared()>0.01:axis=(global_rest.basis.inverse()*bend_axis).normalized()
				else:axis*=sign_side
				var adduct:=Quaternion.IDENTITY
				if joint==1:
					var wanted:=direction.lerp(p.along,0.42).normalized()
					adduct=Quaternion((global_rest.basis.inverse()*direction).normalized(),(global_rest.basis.inverse()*wanted).normalized())
				rig.set_bone_pose_rotation(b,(rest*adduct*Quaternion(axis,deg_to_rad(curl))).normalized())
