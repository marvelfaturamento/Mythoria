extends SkeletonModifier3D
## Pose-space corrective for the Velyriana's welded axilla. Does not
## change shoulder positions, the animation, or the neutral body.
var actor: MeshInstance3D
var chest := -1
var chest_rest := Basis.IDENTITY
var arms: Array[Dictionary] = []

func install(rig: Skeleton3D, mesh: MeshInstance3D) -> bool:
	actor = mesh
	chest = rig.find_bone("UpperChest")
	if chest < 0: chest = rig.find_bone("Chest")
	if chest < 0 or not actor.mesh is ArrayMesh: return false
	chest_rest = rig.get_bone_global_rest(chest).basis
	for side in ["Left", "Right"]:
		var upper := rig.find_bone(side+"UpperArm")
		var lower := rig.find_bone(side+"LowerArm")
		var shape := &"Axila_E" if side == "Left" else &"Axila_D"
		if mini(upper,lower)<0 or actor.find_blend_shape_by_name(shape)<0: return false
		var direction := (rig.get_bone_global_rest(lower).origin-rig.get_bone_global_rest(upper).origin).normalized()
		var sign_side := 1.0 if side == "Left" else -1.0
		arms.append({"upper":upper,"lower":lower,"shape":shape,"sign":sign_side,
			"rest_angle":atan2(direction.x*sign_side,-direction.y)})
	return true

func _process_modification() -> void:
	var rig := get_skeleton()
	if rig: update_shapes(rig)

func update_shapes(rig: Skeleton3D) -> void:
	if not is_instance_valid(actor) or not actor.mesh: return
	# Measure elevation in the animated chest frame, independent of
	# character rotation and torso lean. Each side has its own target.
	var chest_to_rest := chest_rest * rig.get_bone_global_pose(chest).basis.inverse()
	for arm in arms:
		var current := (rig.get_bone_global_pose(arm.lower).origin-rig.get_bone_global_pose(arm.upper).origin).normalized()
		var local := (chest_to_rest*current).normalized()
		var lateral := local.x*float(arm.sign)
		var elevation := atan2(lateral,-local.y)-float(arm.rest_angle)
		var plane := Vector2(lateral,local.y).length()
		var weight := smoothstep(deg_to_rad(17.0),deg_to_rad(76.0),elevation)
		weight *= 1.0-smoothstep(deg_to_rad(115.0),deg_to_rad(158.0),elevation)
		weight *= smoothstep(0.30,0.78,plane)
		# Armor occlusion may replace the mesh but preserves target names.
		var idx := actor.find_blend_shape_by_name(arm.shape)
		if idx >= 0: actor.set_blend_shape_value(idx,clampf(weight,0.0,1.0))
