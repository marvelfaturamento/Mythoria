extends RefCounted
## Closed, individually fitted boots. No body painted as footwear.
const Shared=preload("res://scripts/characters/shared_animations.gd")
const Stuffin=preload("res://scripts/characters/stuffin3d_armor.gd")
const SkinWear=preload("res://scripts/characters/skin_wear.gd")
const C:=32
static func make(rig:Skeleton3D,actor:MeshInstance3D,holder:Node3D,data:Array,item:Dictionary,style:String)->MeshInstance3D:
	if data.is_empty():return null
	var h:float=data[0].height
	var inv:Transform3D=data[0].to_rig.affine_inverse()
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cursor:=0
	for side in ["Left","Right"]:
		var ankle:=rig.get_bone_global_rest(Shared.target_bone(rig,side+"Foot")).origin
		var knee:=rig.get_bone_global_rest(Shared.target_bone(rig,side+"LowerLeg")).origin
		var toe:=rig.get_bone_global_rest(Shared.target_bone(rig,side+"Toes")).origin
		var foot:=Stuffin.stable_bind(rig,actor.skin,side+"Foot")
		var calf:=Stuffin.stable_bind(rig,actor.skin,side+"LowerLeg")
		var toes:=Stuffin.stable_bind(rig,actor.skin,side+"Toes")
		if mini(foot,mini(calf,toes))<0:return null
		var points:=PackedVector3Array()
		for d in data:
			for i in d.vertices.size():
				if d.names[i] not in [side+"LowerLeg",side+"Foot",side+"Toes"]:continue
				var p:Vector3=d.to_rig*d.vertices[i]
				if p.y<lerpf(ankle.y,knee.y,0.68):points.append(p)
		if points.size()<10:return null
		var bottom:=0.0
		for p in points:bottom=minf(bottom,p.y)
		var top:=lerpf(ankle.y,knee.y,0.54)
		var ys:=[bottom-h*0.006,bottom+h*0.007,bottom+h*0.021,ankle.y-h*0.009,ankle.y+h*0.018,ankle.y+h*0.039,lerpf(ankle.y,top,0.56),top-h*0.018,top-h*0.010,top]
		var first:=cursor
		for row in ys.size():
			var y:float=ys[row]
			var min_x:=INF;var max_x:=-INF;var min_z:=INF;var max_z:=-INF
			for p in points:
				if absf(p.y-y)>h*(0.034 if row<5 else 0.046):continue
				min_x=minf(min_x,p.x);max_x=maxf(max_x,p.x);min_z=minf(min_z,p.z);max_z=maxf(max_z,p.z)
			if min_x==INF:
				var center:=ankle.lerp(knee,clampf((y-ankle.y)/(knee.y-ankle.y),0,1))
				min_x=center.x-h*0.036;max_x=center.x+h*0.036;min_z=center.z-h*0.044;max_z=center.z+h*0.044
			var mid:=Vector3((min_x+max_x)*0.5,y,(min_z+max_z)*0.5)
			var pad:=h*(0.005 if row in [0,1,7,8,9] else 0.003)
			var rx:float=(max_x-min_x)*0.5+pad
			var rz:float=(max_z-min_z)*0.5+pad
			# The imported plates are the outside; fitted liner stays inside.
			if style=="Placas":
				rx*=0.88 if row<5 else 0.94
				rz*=0.88 if row<5 else 0.94
			for j in C:
				var a:=TAU*float(j)/C
				var p:=mid+Vector3(signf(cos(a))*pow(absf(cos(a)),0.72)*rx,0,signf(sin(a))*pow(absf(sin(a)),0.72)*rz)
				var leg_weight:=smoothstep(ankle.y-h*0.019,ankle.y+h*0.065,y)
				var toe_weight:=(1.0-leg_weight)*smoothstep(toe.z-h*0.045,toe.z+h*0.024,p.z)
				st.set_bones(PackedInt32Array([foot,calf,toes,0]))
				st.set_weights(PackedFloat32Array([1.0-leg_weight-toe_weight,leg_weight,toe_weight,0]))
				var base:=Color("474c55") if style=="Placas" else Color("4f4034")
				st.set_color(Color("24272c") if row<2 else (Color("9d8d68") if row in [7,9] else base.lightened(0.13 if row==8 else 0.0)))
				st.set_uv(Vector2(float(j)/C,float(row)/(ys.size()-1)))
				st.add_vertex(inv*p);cursor+=1
		for row in ys.size()-1:
			for j in C:
				var a:=first+row*C+j;var b:=first+row*C+(j+1)%C
				for i in [a,b,a+C,b,b+C,a+C]:st.add_index(i)
		for j in range(1,C-1):
			for i in [first,first+j+1,first+j]:st.add_index(i)
	st.generate_normals()
	st.set_material(SkinWear.material("Botas",item,style,h))
	var node:=MeshInstance3D.new();node.name="Elf_FittedBoots";node.mesh=st.commit();node.skin=actor.skin
	holder.add_child(node);node.skeleton=node.get_path_to(rig);node.custom_aabb=actor.custom_aabb
	node.set_meta("elf_closed_boots",true)
	return node
