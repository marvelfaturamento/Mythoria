extends RefCounted
## A continuous pair-of-pants mesh with its own straight waist and crotch.
## The original fused underwear/body is hidden only where this garment exists.
const S=preload("res://scripts/characters/stuffin3d_armor.gd")
const Wear=preload("res://scripts/characters/skin_wear.gd")
const C:=48
const PROFILE:=[
	[0.105,0.178,0.048,-0.077,0.055],[0.17,0.174,0.042,-0.074,0.019],
	[0.25,0.166,0.046,-0.083,0.004],[0.33,0.159,0.055,-0.099,0.008],
	[0.45,0.148,0.074,-0.130,0.021],[0.54,0.14,0.066,-0.118,0.031],
	[0.62,0.116,0.065,-0.090,0.053],[0.72,0.107,0.077,-0.083,0.078],
	[0.82,0.111,0.093,-0.106,0.094],[0.87,0.112,0.104,-0.111,0.102]]
static func sample(y:float)->Array:
	var i:=0
	while i<PROFILE.size()-2 and y>float(PROFILE[i+1][0]):i+=1
	var a:Array=PROFILE[i];var b:Array=PROFILE[i+1]
	var t:=clampf(inverse_lerp(a[0],b[0],y),0,1)
	return [lerpf(a[1],b[1],t),lerpf(a[2],b[2],t),lerpf(a[3],b[3],t),lerpf(a[4],b[4],t)]

static func vertex(st:SurfaceTool,inv:Transform3D,p:Vector3,ids:Array,weights:Array,col:Color,uv:Vector2)->void:
	st.set_bones(PackedInt32Array(ids));st.set_weights(PackedFloat32Array(weights));st.set_color(col);st.set_uv(uv);st.add_vertex(inv*p)

static func quad(st:SurfaceTool,a:int,b:int,c:int,d:int,side:float)->void:
	for i in ([a,b,c,b,d,c] if side>0 else [a,c,b,b,c,d]):st.add_index(i)

static func make(rig:Skeleton3D,actor:MeshInstance3D,holder:Node3D,data:Array,item:Dictionary,style:String,boots:bool)->MeshInstance3D:
	if data.is_empty():return null
	var h:float=data[0].height
	var scale:=h/1.716336
	var inv:Transform3D=data[0].to_rig.affine_inverse()
	var hip:=S.stable_bind(rig,actor.skin,"Hips")
	if hip<0:return null
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cursor:=0
	var dark:=Color("202a38") if style=="Placas" or style=="Malha" else Color("382b2d")
	var blue:=Color("45566b") if style=="Placas" or style=="Malha" else Color("6a4c40")
	var gold:=Color("c6a477") if int(item.get("rarity",1))>=2 else Color("78818b")
	var bottom:=0.337 if boots else 0.105
	var rows:=29
	for side_name in ["Left","Right"]:
		var side:=1.0 if side_name=="Left" else -1.0
		var thigh:=S.stable_bind(rig,actor.skin,side_name+"UpperLeg")
		var knee:=S.stable_bind(rig,actor.skin,side_name+"LowerLeg")
		if mini(thigh,knee)<0:return null
		var first:=cursor
		for row in rows:
			var t:=float(row)/(rows-1)
			var y:=lerpf(bottom,0.87,t)
			var shape:=sample(y)
			for j in C:
				var a:=-PI/2+TAU*float(j)/C
				var n:=Vector2(cos(a),sin(a))
				var front:=maxf(0.0,n.y)
				# Tapered thigh armor stripe, raised out of the fabric.
				var panel:=smoothstep(0.57,0.70,y)*(1.0-smoothstep(0.81,0.87,y))*smoothstep(0.30,0.60,front)
				var border:=absf(absf(n.x)-0.60)
				var seam:=(1.0-smoothstep(0.009,0.025,border))*smoothstep(0.58,0.63,y)*(1.0-smoothstep(0.82,0.87,y))*smoothstep(0.15,0.4,front)
				var x:float=shape[0]+shape[1]*n.x
				var z:float=(shape[2]+shape[3])*0.5+(shape[3]-shape[2])*0.5*n.y+0.006*n.y*panel
				var c:=dark.lerp(blue,panel*0.80+front*0.10).lerp(gold,seam)
				var leg_mix:=smoothstep(0.48,0.62,y)
				var pelvis_mix:=smoothstep(0.82,0.91,y)
				vertex(st,inv,Vector3(side*x,y,z)*scale,[knee,thigh,hip,0],[(1.0-leg_mix)*(1.0-pelvis_mix),leg_mix*(1.0-pelvis_mix),pelvis_mix,0.0],c,Vector2(float(j)/C,t))
				cursor+=1
		# A genuine joined crotch: two half-rings meeting along their inner
		# seam, rather than two overlapping leg cylinders and a floating belt.
		var join:=cursor
		for j in C:
			var a:=-PI/2+TAU*float(j)/C
			var x:=maxf(0.0,cos(a))*0.208
			var y:=0.928-0.046*maxf(0.0,-cos(a))
			var z:=-0.015+0.115*sin(a)
			vertex(st,inv,Vector3(side*x,y,z)*scale,[hip,thigh,0,0],[1.0,0.0,0.0,0.0],dark,Vector2(float(j)/C,0.8));cursor+=1
		for row in rows:
			for j in C:
				var a:=first+row*C+j;var b:=first+row*C+(j+1)%C
				quad(st,a,b,a+C,b+C,side)
		var previous:=join
		var half:=24+1
		var pelvis_rows:=[[0.958,0.202,-0.136,0.094],[0.988,0.198,-0.144,0.091],[1.025,0.185,-0.142,0.091],[1.054,0.166,-0.127,0.087],[1.073,0.159,-0.117,0.087],[1.079,0.159,-0.117,0.087],[1.086,0.156,-0.114,0.086],[1.101,0.149,-0.108,0.089],[1.107,0.147,-0.106,0.087]]
		for row in pelvis_rows.size():
			var p:Array=pelvis_rows[row];var start:=cursor
			for j in half:
				var a:=-PI/2+TAU*float(j)/C
				var x:float=p[1]*cos(a);var z:float=(p[2]+p[3])*0.5+(p[3]-p[2])*0.5*sin(a)
				var color:=gold if row in [5,8] else (blue.darkened(0.28) if row>=4 else dark)
				vertex(st,inv,Vector3(side*x,p[0],z)*scale,[hip,0,0,0],[1,0,0,0],color,Vector2(float(j)/C,0.81+float(row)*0.02));cursor+=1
			for j in half-1:quad(st,previous+j,previous+j+1,start+j,start+j+1,side)
			previous=start
	st.generate_normals()
	var mat:=Wear.material("Calças",item,style,h);mat.cull_mode=BaseMaterial3D.CULL_DISABLED;mat.transparency=BaseMaterial3D.TRANSPARENCY_DISABLED
	mat.roughness=0.8;mat.metallic=0.16;mat.normal_enabled=false
	st.set_material(mat)
	var node:=MeshInstance3D.new();node.name="Elf_JoinedTrousers";node.mesh=st.commit();node.skin=actor.skin;holder.add_child(node);node.skeleton=node.get_path_to(rig);node.custom_aabb=actor.custom_aabb
	node.set_meta("elf_replacement_pants",true);node.set_meta("waist_y",1.107*scale);node.set_meta("bottom_y",bottom*scale)
	return node
