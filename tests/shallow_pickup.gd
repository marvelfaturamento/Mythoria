extends SceneTree
const Model=preload("res://scripts/characters/character_model.gd")
func _initialize(): call_deferred("run")
func run():
	var model:=Model.new()
	root.add_child(model)
	model.set_process(false)
	var skeleton:=Skeleton3D.new()
	model.add_child(skeleton)
	model.skeleton=skeleton
	var player:=AnimationPlayer.new()
	model.add_child(player)
	model.anim=player
	for name in ["Hips","LeftUpperLeg","LeftLowerLeg","LeftFoot","Spine","LeftUpperArm"]:
		skeleton.add_bone(name)
	var clip:=Animation.new()
	clip.length=2.0
	var pos:=clip.add_track(Animation.TYPE_POSITION_3D)
	clip.track_set_path(pos,NodePath("Skeleton3D:Hips"))
	clip.position_track_insert_key(pos,0,Vector3(0,1,0))
	clip.position_track_insert_key(pos,1,Vector3(0,0.5,0))
	clip.position_track_insert_key(pos,2,Vector3(0,1,0))
	for name in ["LeftLowerLeg","Spine","LeftUpperArm"]:
		var track:=clip.add_track(Animation.TYPE_ROTATION_3D)
		clip.track_set_path(track,NodePath("Skeleton3D:"+name))
		clip.rotation_track_insert_key(track,0,Quaternion.IDENTITY)
		clip.rotation_track_insert_key(track,1,Quaternion(Vector3.RIGHT,deg_to_rad(90)))
		clip.rotation_track_insert_key(track,2,Quaternion.IDENTITY)
	model._shallow_pickup(clip)
	assert(is_equal_approx(clip.position_track_interpolate(pos,1).y,0.71))
	assert(is_equal_approx(rad_to_deg(clip.rotation_track_interpolate(1,1).get_angle()),54.0))
	assert(is_equal_approx(rad_to_deg(clip.rotation_track_interpolate(2,1).get_angle()),66.6))
	assert(is_equal_approx(rad_to_deg(clip.rotation_track_interpolate(3,1).get_angle()),90.0))
	assert(is_equal_approx(clip.position_track_interpolate(pos,2).y,1.0))
	assert(is_equal_approx(clip.length,2.0))
	print("SHALLOW_PICKUP_OK")
	model.free()
	quit()
