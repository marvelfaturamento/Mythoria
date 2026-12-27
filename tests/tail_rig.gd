extends SceneTree
const Tail=preload("res://scripts/characters/tail_rig.gd")
func _initialize():call_deferred("run")
func run():
	var rig:=Skeleton3D.new();root.add_child(rig)
	for n in ["Hips","Head","LeftFoot","LeftToes"]:rig.add_bone(n)
	for i in 4:rig.set_bone_rest(i,Transform3D(Basis.IDENTITY,[Vector3(0,0.9,0),Vector3(0,1.55,0),Vector3(0,0.06,0),Vector3(0,0.02,0.1)][i]))
	var actor:=MeshInstance3D.new();rig.add_child(actor)
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in 14:
		for i in 12:
			var depth:=lerpf(-0.20,-0.52,float(row)/7.0) if row<=7 else lerpf(-0.52,-0.16,float(row-7)/6.0)
			var center:=Vector3(0,0.88-row*0.036,depth)
			var angle:=TAU*i/12.0
			var p:=center+Vector3(cos(angle)*0.045,sin(angle)*0.035,0)
			for offset in [Vector3.ZERO,Vector3(0.002,0.003,0),Vector3(0,0.001,0.004)]:
				st.set_bones(PackedInt32Array([0,0,0,0]));st.set_weights(PackedFloat32Array([1,0,0,0]))
				st.set_normal(Vector3.BACK);st.add_vertex(p+offset)
	actor.mesh=st.commit();actor.skin=rig.create_skin_from_rest_transforms();actor.skeleton=actor.get_path_to(rig)
	var orig:=actor.mesh
	var modifier:=Tail.install(rig,actor)
	assert(modifier!=null and modifier.tail_bones.size()==6)
	assert(actor.mesh!=orig and int(actor.get_meta("tail_rig_vertices",0))>100)
	var arr:=actor.mesh.surface_get_arrays(0);var joints:PackedInt32Array=arr[Mesh.ARRAY_BONES];var weights:PackedFloat32Array=arr[Mesh.ARRAY_WEIGHTS]
	assert(Array(joints).max()>=4)
	assert(actor.get_meta("tail_distal_vertices",0)>0)
	assert(actor.get_meta("tail_distal_legacy_weights",-1)==0)
	# Distal vertices must be fully influenced by the tail chain.
	var distal:=0
	for i in arr[Mesh.ARRAY_VERTEX].size():
		if arr[Mesh.ARRAY_VERTEX][i].y<0.46 and arr[Mesh.ARRAY_VERTEX][i].z> -0.27:
			var total:=0.0
			for k in 4:
				if joints[i*4+k]>=4:total+=weights[i*4+k]
			assert(absf(total-1.0)<0.002)
			distal+=1
	assert(distal>0)
	for i in range(0,weights.size(),4):assert(absf(weights[i]+weights[i+1]+weights[i+2]+weights[i+3]-1.0)<0.002)
	modifier.clock=7.8
	modifier._process_modification()
	assert(rig.get_bone_count()==10)
	print("TAIL_CHAIN_OK ",actor.get_meta("tail_rig_vertices"))
	quit()
