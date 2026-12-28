extends RefCounted
## Original closed sabatons, sculpted from the elf's measured foot & shin.
## All visible layers belong to one replacement mesh, not imported overlays.
const S=preload("res://scripts/characters/stuffin3d_armor.gd")
const Shared=preload("res://scripts/characters/shared_animations.gd")
const Wear=preload("res://scripts/characters/skin_wear.gd")
const C:=48
# height, center lateral offset from ankle, width radius, rear, front,
# finish index. In the measured 1.716 m rest coordinate frame.
const ROWS:=[
	[-0.005,0.017,0.050,-0.085,0.150,0],[0.004,0.017,0.056,-0.094,0.159,0],
	[0.016,0.017,0.057,-0.095,0.160,1],[0.022,0.017,0.056,-0.094,0.159,2],
	[0.032,0.017,0.056,-0.092,0.157,1],[0.044,0.016,0.054,-0.091,0.151,1],
	[0.052,0.012,0.052,-0.092,0.129,2],[0.062,0.009,0.050,-0.094,0.112,1],
	[0.073,0.005,0.048,-0.094,0.090,1],[0.080,0.002,0.047,-0.093,0.080,2],
	[0.089,0.0,0.046,-0.091,0.064,1],[0.105,0.0,0.045,-0.087,0.049,1],
	[0.122,0.0,0.041,-0.078,0.038,0],[0.135,-0.002,0.043,-0.078,0.032,2],
	[0.147,-0.003,0.040,-0.075,0.025,1],[0.173,-0.004,0.040,-0.076,0.019,1],
	[0.205,-0.007,0.041,-0.078,0.014,1],[0.239,-0.009,0.044,-0.084,0.012,1],
	[0.272,-0.012,0.049,-0.091,0.011,1],[0.304,-0.015,0.053,-0.098,0.014,1],
	[0.324,-0.017,0.056,-0.103,0.019,2],[0.331,-0.017,0.058,-0.106,0.023,1],
	[0.347,-0.018,0.058,-0.106,0.024,1],[0.353,-0.018,0.056,-0.103,0.021,2],
	[0.358,-0.018,0.054,-0.101,0.019,0]]
static func make(rig:Skeleton3D,actor:MeshInstance3D,holder:Node3D,data:Array,item:Dictionary,style:String)->MeshInstance3D:
	if data.is_empty():return null
	var h:float=data[0].height;var scale:=h/1.716336
	var inv:Transform3D=data[0].to_rig.affine_inverse()
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cursor:=0
	var dark:=Color("202a38");var metal:=Color("52657a");var edge:=Color("c6a477") if int(item.get("rarity",1))>=2 else Color("88949e")
	if style=="Couro" or style=="Tecido":dark=Color("392b2c");metal=Color("70534b");edge=Color("ad8966")
	for side_name in ["Left","Right"]:
		var sign_side:=1.0 if side_name=="Left" else -1.0
		var ankle:=rig.get_bone_global_rest(Shared.target_bone(rig,side_name+"Foot")).origin
		var foot:=S.stable_bind(rig,actor.skin,side_name+"Foot")
		var calf:=S.stable_bind(rig,actor.skin,side_name+"LowerLeg")
		var toes:=S.stable_bind(rig,actor.skin,side_name+"Toes")
		if mini(foot,mini(calf,toes))<0:return null
		var first:=cursor
		for row in ROWS.size():
			var p:Array=ROWS[row]
			var y:float=p[0]
			var center_x:=ankle.x+sign_side*float(p[1])*scale
			var zmid:float=(p[3]+p[4])*0.5
			for j in C:
				var a:=TAU*float(j)/C;var nx:=cos(a);var nz:=sin(a)
				var front:=maxf(0.0,nz)
				# A ridged, tapered shin plate, with a raised perimeter and
				# inset blue-black enamel. The geometry is integral to the boot.
				var shin:=smoothstep(0.14,0.18,y)*(1.0-smoothstep(0.30,0.33,y))
				var ridge:=pow(front,5.0)*shin
				var trimline:=1.0-smoothstep(0.025,0.105,absf(absf(nx)-(0.36+0.23*sin(clampf((y-0.14)/0.19,0,1)*PI))))
				trimline*=shin*smoothstep(0.0,0.45,front)
				var x:=center_x+float(p[2])*scale*signf(nx)*pow(absf(nx),0.83)
				var z:float=(zmid+(p[4]-p[3])*0.5*signf(nz)*pow(absf(nz),0.83)+0.008*ridge+0.0025*trimline)*scale
				var col:=dark if p[5]==0 else (edge if p[5]==2 else metal.lerp(dark,0.60*(1.0-front)))
				if p[5]==1:col=col.lerp(edge,trimline*0.85)
				var leg:=smoothstep(0.105,0.162,y)
				var toe_mix:=(1.0-leg)*smoothstep(0.050,0.126,z/scale)
				st.set_bones(PackedInt32Array([foot,calf,toes,0]));st.set_weights(PackedFloat32Array([1-leg-toe_mix,leg,toe_mix,0]))
				st.set_uv(Vector2(float(j)/C,float(row)/(ROWS.size()-1)));st.set_color(col);st.add_vertex(inv*Vector3(x,y*scale,z));cursor+=1
		for row in ROWS.size()-1:
			for j in C:
				var a:=first+row*C+j;var b:=first+row*C+(j+1)%C
				for k in [a,b,a+C,b,b+C,a+C]:st.add_index(k)
		for j in range(1,C-1):
			for k in [first,first+j+1,first+j]:st.add_index(k)
	st.generate_normals()
	var mat:=Wear.material("Botas",item,style,h);mat.transparency=BaseMaterial3D.TRANSPARENCY_DISABLED;mat.cull_mode=BaseMaterial3D.CULL_DISABLED;mat.metallic=0.52 if style=="Placas" else 0.07;mat.roughness=0.57;mat.normal_enabled=false
	st.set_material(mat)
	var node:=MeshInstance3D.new();node.name="Elf_CompleteSabatons";node.mesh=st.commit();node.skin=actor.skin
	holder.add_child(node);node.skeleton=node.get_path_to(rig);node.custom_aabb=actor.custom_aabb
	node.set_meta("elf_closed_boots",true);node.set_meta("elf_replacement_boots",true);node.set_meta("top_y",0.358*scale)
	return node
