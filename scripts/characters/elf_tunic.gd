extends RefCounted
## Continuous opaque tunic shell, formed from the real elf torso envelope.
const Shared=preload("res://scripts/characters/shared_animations.gd")
const Stuffin=preload("res://scripts/characters/stuffin3d_armor.gd")
const Wear=preload("res://scripts/characters/skin_wear.gd")
const R:=18
const C:=40
static func make(rig:Skeleton3D,actor:MeshInstance3D,holder:Node3D,data:Array,item:Dictionary,slot:String,style:String)->MeshInstance3D:
	if data.is_empty():return null
	var h:float=data[0].height
	var inv:Transform3D=data[0].to_rig.affine_inverse()
	var hips:=rig.get_bone_global_rest(Shared.target_bone(rig,"Hips")).origin
	var neck:=rig.get_bone_global_rest(Shared.target_bone(rig,"Neck")).origin
	var chest:=rig.get_bone_global_rest(Shared.target_bone(rig,"UpperChest")).origin
	var spine_bind:=Stuffin.stable_bind(rig,actor.skin,"Spine")
	var chest_bind:=Stuffin.stable_bind(rig,actor.skin,"Chest")
	var upper_bind:=Stuffin.stable_bind(rig,actor.skin,"UpperChest")
	if mini(spine_bind,mini(chest_bind,upper_bind))<0:return null
	var bottom:=hips.y+h*0.052
	var top:=neck.y-h*0.021
	var samples:=PackedVector3Array()
	for d in data:
		for i in d.vertices.size():
			var p:Vector3=d.to_rig*d.vertices[i]
			if p.y<bottom-h*0.025 or p.y>top+h*0.045 or d.hair[i]:continue
			if absf(p.x-hips.x)>h*0.103:continue
			if d.names[i].ends_with("LowerArm") or d.names[i].ends_with("Hand"):continue
			samples.append(p)
	if samples.size()<30:return null
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var forward:=1.0 if rig.get_bone_global_rest(Shared.target_bone(rig,"LeftToes")).origin.z>=rig.get_bone_global_rest(Shared.target_bone(rig,"LeftFoot")).origin.z else -1.0
	# Smooth cross sections measured from the mesh. The waist remains
	# narrow, the bust retains volume, and the sleeves are independent.
	var profiles:Array=[]
	var shape:=[
		[0.0,0.149,-0.117,0.083],[0.12,0.141,-0.102,0.080],
		[0.25,0.117,-0.067,0.099],[0.38,0.107,-0.055,0.108],
		[0.50,0.122,-0.077,0.122],[0.64,0.145,-0.106,0.150],
		[0.78,0.149,-0.117,0.146],[0.90,0.149,-0.121,0.115],
		[1.0,0.143,-0.119,0.096]]
	for row in R:
		var t:=float(row)/(R-1)
		var y:=lerpf(bottom,top,t)
		var idx:=0
		while idx<shape.size()-2 and t>float(shape[idx+1][0]):idx+=1
		var a:Array=shape[idx];var b:Array=shape[idx+1]
		var u:=inverse_lerp(float(a[0]),float(b[0]),t)
		var scale:=h/1.716336
		var width:=lerpf(a[1],b[1],u)*scale+h*0.004
		var lo:=lerpf(a[2],b[2],u)*scale-h*0.004
		var hi:=lerpf(a[3],b[3],u)*scale+h*0.004
		var z:=(lo+hi)*0.5
		var rz:=(hi-lo)*0.5
		var radii:=PackedFloat32Array();radii.resize(C)
		for j in C:
			var angle:=TAU*float(j)/C
			var dir:=Vector2(cos(angle),sin(angle))
			radii[j]=1.0/sqrt(pow(dir.x/width,2)+pow(dir.y/rz,2))
		profiles.append({"y":y,"z":z,"r":radii})
	for row in R:
		var profile:Dictionary=profiles[row]
		var y:float=profile.y
		for j in C:
			var a:=TAU*float(j)/C
			var radius:float=profile.r[j]
			# Round the contour without collapsing it beneath the sampled body.
			radius=(radius*2.0+profile.r[(j+C-1)%C]+profile.r[(j+1)%C])*0.25
			var p:=Vector3(hips.x+cos(a)*radius,y,profile.z+sin(a)*radius)
			var low:=smoothstep(bottom,bottom+h*0.105,y)
			var upper:=smoothstep(bottom+h*0.075,bottom+h*0.15,y)
			st.set_bones(PackedInt32Array([spine_bind,chest_bind,upper_bind,0]))
			st.set_weights(PackedFloat32Array([1.0-low,low*(1.0-upper),low*upper,0]))
			st.set_uv(Vector2(float(j)/C,float(row)/(R-1)))
			var n:=Vector3(cos(a),0,sin(a))
			var color:=Wear.design(slot,item,style,p,n,hips+Vector3.UP*h*0.060,h,forward)
			if row in [0,R-1]:color=color.darkened(0.22)
			st.set_color(color)
			st.add_vertex(inv*p)
	for row in R-1:
		for j in C:
			var a:=row*C+j;var b:=row*C+(j+1)%C
			for i in [a,b,a+C,b,b+C,a+C]:st.add_index(i)
	st.generate_normals()
	var mat:=Wear.material(slot,item,style,h)
	mat.transparency=BaseMaterial3D.TRANSPARENCY_DISABLED;mat.cull_mode=BaseMaterial3D.CULL_DISABLED;mat.disable_receive_shadows=true
	st.set_material(mat)
	var node:=MeshInstance3D.new();node.name="Elf_OpaqueTunic";node.mesh=st.commit();node.skin=actor.skin
	holder.add_child(node);node.skeleton=node.get_path_to(rig);node.custom_aabb=actor.custom_aabb
	node.set_meta("opaque_tunic",true)
	return node
