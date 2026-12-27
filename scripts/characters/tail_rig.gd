extends SkeletonModifier3D
## Retain the original tail geometry and fur. If it was bound to the pelvis,
## introduce a dedicated chain of six bones and smoothly transfer its weights.
const Shared=preload("res://scripts/characters/shared_animations.gd")
const SEGMENTS:=6
var tail_bones:Array[int]=[]
var clock:=0.0
var last_world:=Vector3.ZERO
var ready_motion:=false
var sway:=0.0
var sway_velocity:=0.0

static func point(rig:Skeleton3D,name:String,fallback:Vector3)->Vector3:
	var i:=Shared.target_bone(rig,name)
	return rig.get_bone_global_rest(i).origin if i>=0 else fallback

static func install(rig:Skeleton3D,actor:MeshInstance3D)->Node:
	if not rig or not actor or not actor.skin or not actor.mesh is ArrayMesh:return null
	var existing:=rig.get_node_or_null("TailMotion")
	if existing:return existing
	var modifier:=new()
	modifier.name="TailMotion"
	for b in rig.get_bone_count():
		var name:=str(rig.get_bone_name(b)).to_lower()
		if "tail" in name or "cauda" in name:modifier.tail_bones.append(b)
	if modifier.tail_bones.is_empty():modifier.tail_bones=bind_original(rig,actor)
	if modifier.tail_bones.is_empty():
		modifier.free();return null
	rig.add_child(modifier)
	return modifier

static func bind_original(rig:Skeleton3D,actor:MeshInstance3D)->Array[int]:
	var none:Array[int]=[]
	var hips_index:=Shared.target_bone(rig,"Hips")
	if hips_index<0:return none
	var hips:=rig.get_bone_global_rest(hips_index).origin
	var height:=maxf(0.1,point(rig,"Head",hips+Vector3.UP*0.5).y-point(rig,"LeftFoot",Vector3.ZERO).y)*1.16
	var forward:=1.0 if point(rig,"LeftToes",Vector3.BACK).z>=point(rig,"LeftFoot",Vector3.ZERO).z else -1.0
	var back:=Vector3(0,0,-forward)
	var source:=actor.mesh as ArrayMesh
	var skin:=actor.skin.duplicate() as Skin
	var to_rig:=Transform3D.IDENTITY
	var names:Array[String]=[]
	for i in skin.get_bind_count():
		var b:=skin.get_bind_bone(i)
		if b<0:b=rig.find_bone(skin.get_bind_name(i))
		var name:=Shared.source_bone(rig.get_bone_name(b),rig) if b>=0 else ""
		names.append(name)
		if name=="Hips":to_rig=rig.get_bone_global_rest(b)*skin.get_bind_pose(i)
	var hip_bind:=names.find("Hips")
	if hip_bind<0:return none
	var samples:=PackedVector3Array()
	var per_surface:Dictionary={}
	var root_point:=hips+back*height*0.085
	var legs:Array[Vector3]=[]
	for side in ["Left","Right"]:
		for part in ["UpperLeg","LowerLeg","Foot"]:
			legs.append(point(rig,side+part,hips))
	for s in source.get_surface_count():
		var a:=source.surface_get_arrays(s)
		if a[Mesh.ARRAY_VERTEX]==null or a[Mesh.ARRAY_BONES]==null or a[Mesh.ARRAY_WEIGHTS]==null:continue
		var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
		var j:PackedInt32Array=a[Mesh.ARRAY_BONES]
		var w:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS]
		var stride:=int(j.size()/maxi(1,v.size()))
		if stride not in [4,8]:continue
		var selected:=PackedByteArray();selected.resize(v.size())
		for i in v.size():
			var best:=-1;var weight:=0.0
			for k in stride:
				if w[i*stride+k]>weight:
					best=j[i*stride+k];weight=w[i*stride+k]
			if best<0 or best>=names.size():continue
			var name:=names[best]
			if name not in ["Hips","Spine","LeftUpperLeg","RightUpperLeg","LeftLowerLeg","RightLowerLeg"]:continue
			var p:Vector3=to_rig*v[i]
			var rear:float=(p-hips).dot(back)
			# Tail is the connected rear extension, not the buttocks,
			# legs or paws. Threshold intentionally conservative.
			if rear<height*0.085 or p.y>hips.y+height*0.075:continue
			if name.ends_with("Leg") and rear<height*0.16:
				# The actual tail curves forward again at the tip. Use its
				# distance from both leg axes instead of one rear plane.
				if p.y>hips.y-height*0.14 and rear<height*0.105:continue
				var leg_distance:=INF
				for side in 2:
					for segment in 2:
						var a0:=legs[side*3+segment]
						var b0:=legs[side*3+segment+1]
						var nearest:=Geometry3D.get_closest_point_to_segment(p,a0,b0)
						leg_distance=minf(leg_distance,p.distance_to(nearest))
				if leg_distance<height*0.075:continue
			selected[i]=1;samples.append(p)
		per_surface[s]=selected
	if samples.size()<60:return none
	var end:=root_point;var far:=0.0
	var rear_max:=0.0
	for p in samples:
		var distance:=p.distance_to(root_point)
		if distance>far:far=distance;end=p
		rear_max=maxf(rear_max,(p-hips).dot(back))
	if far<height*0.24 or rear_max<height*0.19:return none
	var axis:=(end-root_point).normalized()
	var centers:Array[Vector3]=[]
	for k in SEGMENTS:
		var t:=float(k)/(SEGMENTS-1)
		var sum:=Vector3.ZERO;var count:=0
		for p in samples:
			var along:float=(p-root_point).dot(axis)/far
			if absf(along-t)<0.15:sum+=p;count+=1
		var c:=root_point+axis*far*t
		if count>0 and k>0:c=c.lerp(sum/float(count),0.8)
		centers.append(c)
	var bones:Array[int]=[]
	var bindings:Array[int]=[]
	var parent:=hips_index
	var parent_rest:=rig.get_bone_global_rest(parent)
	for k in SEGMENTS:
		var name:="TailMythoria_%02d"%k
		rig.add_bone(name)
		var b:=rig.get_bone_count()-1
		rig.set_bone_parent(b,parent)
		var pose:=Transform3D(Basis.IDENTITY,centers[k])
		rig.set_bone_rest(b,parent_rest.affine_inverse()*pose)
		rig.reset_bone_pose(b)
		bones.append(b)
		bindings.append(skin.get_bind_count())
		skin.add_bind(b,pose.affine_inverse()*to_rig)
		parent=b;parent_rest=pose
	var out:=ArrayMesh.new()
	for b in source.get_blend_shape_count():out.add_blend_shape(source.get_blend_shape_name(b))
	out.blend_shape_mode=source.blend_shape_mode
	var transferred:=0
	var distal:=0
	var distal_legacy:=0
	for s in source.get_surface_count():
		var a:=source.surface_get_arrays(s)
		if per_surface.has(s):
			var selected:PackedByteArray=per_surface[s]
			var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
			var j:PackedInt32Array=a[Mesh.ARRAY_BONES]
			var w:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS]
			var stride:=int(j.size()/v.size())
			for i in v.size():
				if not selected[i]:continue
				var p:Vector3=to_rig*v[i]
				var k:=0
				var fraction:=0.0
				var closest:=INF
				for seg in SEGMENTS-1:
					var span:=centers[seg+1]-centers[seg]
					var f:=clampf((p-centers[seg]).dot(span)/maxf(span.length_squared(),0.000001),0,1)
					var dist:=p.distance_squared_to(centers[seg]+span*f)
					if dist<closest:
						closest=dist;k=seg;fraction=f
				# Only the pelvis transition retains original weights. The
				# free distal tail is wholly driven by its own chain.
				var along:=clampf((p-root_point).dot(axis)/far,0.0,1.0)
				var rear:float=(p-hips).dot(back)
				var blend:=smoothstep(0.04,0.30,along)
				var pelvis_blend:=smoothstep(height*0.085,height*0.16,rear)
				if along<0.25:blend*=lerpf(pelvis_blend,1.0,smoothstep(0.13,0.25,along))
				if along>0.45:
					distal+=1
					if blend<0.999:distal_legacy+=1
				# Preserve a fraction of the original primary binding
				# at the root so the tail stays attached to the pelvis.
				var original:=j[i*stride];var best:=0.0
				for q in stride:
					if w[i*stride+q]>best:best=w[i*stride+q];original=j[i*stride+q]
				for q in stride:j[i*stride+q]=0;w[i*stride+q]=0
				j[i*stride]=bindings[k];w[i*stride]=(1.0-fraction)*blend
				j[i*stride+1]=bindings[k+1];w[i*stride+1]=fraction*blend
				j[i*stride+2]=hip_bind;w[i*stride+2]=(1.0-blend)*pelvis_blend
				j[i*stride+3]=original;w[i*stride+3]=(1.0-blend)*(1.0-pelvis_blend)
				transferred+=1
			a[Mesh.ARRAY_BONES]=j;a[Mesh.ARRAY_WEIGHTS]=w
		out.add_surface_from_arrays(source.surface_get_primitive_type(s),a,source.surface_get_blend_shape_arrays(s),{},source.surface_get_format(s)&Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
		out.surface_set_material(s,source.surface_get_material(s));out.surface_set_name(s,source.surface_get_name(s))
	actor.skin=skin;actor.mesh=out
	actor.set_meta("tail_region_masks",per_surface)
	actor.set_meta("tail_rig_vertices",transferred)
	actor.set_meta("tail_distal_vertices",distal)
	actor.set_meta("tail_distal_legacy_weights",distal_legacy)
	return bones

func _process_modification()->void:
	var rig:=get_skeleton()
	if not rig or tail_bones.is_empty():return
	var dt:=minf(get_process_delta_time(),0.05)
	if dt<=0:return
	var world:=rig.global_position
	var velocity:=Vector3.ZERO
	if ready_motion:velocity=(world-last_world)/dt
	last_world=world;ready_motion=true
	clock+=dt
	var lateral:=(rig.global_basis.inverse()*velocity).x
	var target:=clampf(-lateral*0.045,-0.25,0.25)
	sway_velocity+=(target-sway)*dt*23.0-sway_velocity*dt*7.5
	sway+=sway_velocity*dt
	var flick:=exp(-pow((fposmod(clock,9.5)-7.8)*3.0,2.0))*sin(clock*13.0)*0.12
	for k in tail_bones.size():
		var b:=tail_bones[k]
		var t:=float(k)/maxf(1.0,tail_bones.size()-1)
		var yaw:=sin(clock*1.7-t*2.3)*(0.026+t*0.031)+sway*(0.35+t*0.65)+flick*t
		var pitch:=sin(clock*1.05-t*2.1)*0.035+minf(velocity.length()*0.005,0.035)
		var roll:=(sin(clock*1.8-t*1.7)*0.036+sway*0.36+flick*t)*minf(1.0,6.0/tail_bones.size())
		var fade:=smoothstep(0.0,0.48,t)
		yaw*=fade;pitch*=fade;roll*=fade
		var rest:=rig.get_bone_rest(b).basis.get_rotation_quaternion()
		var local_basis:=rig.get_bone_global_rest(b).basis.inverse()
		rig.set_bone_pose_rotation(b,(rest*Quaternion((local_basis*Vector3.UP).normalized(),yaw)*Quaternion((local_basis*Vector3.RIGHT).normalized(),pitch)*Quaternion((local_basis*Vector3.BACK).normalized(),roll)).normalized())
