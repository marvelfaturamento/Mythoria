extends SceneTree
func _initialize(): call_deferred("run")
func run():
	var game=load("res://vale.tscn").instantiate()
	root.add_child(game)
	game.sex="F"
	game.select(root.get_node("RaceDB").order.find("humano"))
	var hero=game.hero
	hero.play(&"shared/Dance",0.0)
	hero.anim.advance(0.0)
	var last=Vector3.ZERO
	var previous_support=-1
	var distance=0.0
	var count=0
	for frame in 120:
		hero.anim.seek(fmod(frame/60.0,hero.anim.current_animation_length),true)
		hero.anim.advance(0.0)
		hero._update_floor_contact(1.0/60.0)
		var f=hero.dance_support
		assert(f in [0,1])
		var point=hero._dance_contact_point(f)+Vector3(hero.dance_offset.x,0,hero.dance_offset.y)
		if previous_support==f and frame%60!=0:
			distance+=Vector2(point.x-last.x,point.z-last.z).length()
			count+=1
		previous_support=f
		last=point
		assert(hero.dance_offset.length()<=hero.model_height*0.151)
	assert(count>20)
	print("Dance ground support drift/frame: ",distance/count)
	assert(distance/count<0.003)
	hero.play(&"Idle",0.0)
	for i in 30: hero._update_floor_contact(1.0/60.0)
	assert(hero.dance_support==-1 and hero.dance_offset.length()<0.001)
	hero.play(&"Fall",0.0)
	hero.anim.advance(0.0)
	hero.anim.seek(0.50,true)
	hero.anim.advance(0)
	hero.skeleton.force_update_all_bone_transforms()
	var hip=hero.skeleton.get_bone_global_pose(hero.skeleton.find_bone("LeftUpperLeg")).origin
	var knee=hero.skeleton.get_bone_global_pose(hero.skeleton.find_bone("LeftLowerLeg")).origin
	assert(knee.y<hip.y-0.20 if hero.uses_female_motion else knee.y<hip.y-0.30)
	print("DANCE_FOOT_CONTACT_OK")
	game.free()
	quit()
