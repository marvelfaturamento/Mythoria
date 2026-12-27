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
	return {"fingers":f,"across":across,"center":wrist.lerp((index+pinky)*0.5,0.80)+palm_normal*index.distance_to(pinky)*0.20,"normal":palm_normal}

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
			var curl:float=([44.0,65.0,43.0] if not thumb else [14.0,25.0,18.0])[joint-1]
			var rest:=rig.get_bone_rest(b).basis.get_rotation_quaternion()
			var axis:Vector3=(rig.get_bone_global_rest(b).basis.inverse()*p.across).normalized()
			rig.set_bone_pose_rotation(b,(rest*Quaternion(axis,deg_to_rad(curl*sign_side))).normalized())
