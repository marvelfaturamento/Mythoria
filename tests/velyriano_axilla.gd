extends SceneTree
const Corrective=preload("res://scripts/characters/axilla_corrective.gd")
func _initialize()->void: call_deferred("run")
func run()->void:
	var doc:=GLTFDocument.new()
	var state:=GLTFState.new()
	assert(doc.append_from_file("res://assets/characters/velyriano/velyriano_F_rigged.glb",state)==OK)
	var scene:=doc.generate_scene(state)
	root.add_child(scene)
	var rig:=scene.find_children("*","Skeleton3D",true,false)[0] as Skeleton3D
	var actor:=rig.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
	var mod:=Corrective.new()
	assert(mod.install(rig,actor))
	rig.add_child(mod)
	rig.reset_bone_poses()
	rig.force_update_all_bone_transforms()
	mod.update_shapes(rig)
	var left:=actor.find_blend_shape_by_name(&"Axila_E")
	var right:=actor.find_blend_shape_by_name(&"Axila_D")
	assert(left>=0 and right>=0)
	assert(is_zero_approx(actor.get_blend_shape_value(left)))
	assert(is_zero_approx(actor.get_blend_shape_value(right)))
	for side in ["Left","Right"]:
		var b:=rig.find_bone(side+"UpperArm")
		var s:=1.0 if side=="Left" else -1.0
		var rest:=rig.get_bone_rest(b).basis.get_rotation_quaternion()
		var frame:=rig.get_bone_global_rest(b).basis.get_rotation_quaternion()
		rig.set_bone_pose_rotation(b,(rest*frame.inverse()*Quaternion(Vector3.BACK,deg_to_rad(80.0*s))*frame).normalized())
		rig.force_update_all_bone_transforms()
		mod.update_shapes(rig)
		var active_shape:=left if s>0 else right
		var other:=right if s>0 else left
		assert(actor.get_blend_shape_value(active_shape)>0.95)
		assert(is_zero_approx(actor.get_blend_shape_value(other)))
		print("AXILLA ",side," weight ",actor.get_blend_shape_value(active_shape))
		rig.reset_bone_poses()
		rig.force_update_all_bone_transforms()
		mod.update_shapes(rig)
	var mesh:=actor.mesh as ArrayMesh
	var changed:=0
	for i in mesh.get_surface_count():
		var base:PackedVector3Array=mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
		var shapes:=mesh.surface_get_blend_shape_arrays(i)
		assert(shapes.size()==2)
		for shape in shapes:
			var positions:PackedVector3Array=shape[Mesh.ARRAY_VERTEX]
			assert(positions.size()==base.size())
			for k in base.size():
				var d:=positions[k]-base[k] if mesh.blend_shape_mode==Mesh.BLEND_SHAPE_MODE_NORMALIZED else positions[k]
				assert(d.is_finite() and d.length()<0.085)
				if d.length()>0.0001:
					assert(base[k].y>1.28 and base[k].y<1.515 and absf(base[k].x)>0.08)
					changed+=1
	assert(changed>1000 and changed<7000)
	print("AXILLA LOCAL CORRECTIVE OK: ",changed," changed vertices")
	scene.free()
	quit()
