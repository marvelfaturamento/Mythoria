extends SceneTree
const Visual=preload("res://scripts/characters/equipment_visuals.gd")
func _initialize():call_deferred("run")
func run():
	for key in ["sword_A","sword_C"]:
		var scene:=Visual.weapon_model(key,3)
		assert(scene.has_meta("grip_source"),"Imported sword fixture required")
		var part:=scene.get_child(0) as MeshInstance3D
		var bounds:=part.mesh.get_aabb()
		var grip:Vector3=scene.get_meta("grip_source")
		assert(is_equal_approx((grip.y-bounds.position.y)/bounds.size.y,0.83))
		assert((part.transform*grip).length()<0.0001,"Handle origin")
		var tip:=Vector3(grip.x,bounds.position.y,grip.z)
		var pommel:=Vector3(grip.x,bounds.end.y,grip.z)
		assert((part.transform*tip).y>0.80,"Blade points forward along grip axis")
		assert((part.transform*pommel).y< -0.15,"Pommel behind the grip")
		print("SWORD_GRIP_OK ",key," tip ",part.transform*tip," pommel ",part.transform*pommel)
		scene.free()
	quit()
