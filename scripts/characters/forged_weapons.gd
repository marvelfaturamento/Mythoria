extends RefCounted
## Original, proportioned medieval-fantasy equipment; dimensions in normalized units.
const Materials=preload("res://scripts/characters/armor_materials.gd")

static func part(root:Node3D,mesh:Mesh,mat:Material,pos:Vector3=Vector3.ZERO,rotation:Vector3=Vector3.ZERO)->MeshInstance3D:
	var n:=MeshInstance3D.new()
	n.mesh=mesh
	n.material_override=mat
	n.position=pos
	n.rotation=rotation
	root.add_child(n)
	return n

static func tube(root:Node3D,a:Vector3,b:Vector3,radius:float,mat:Material,top:float=-1.0)->MeshInstance3D:
	var delta:=b-a
	var mesh:=CylinderMesh.new()
	mesh.radial_segments=16
	mesh.rings=1
	mesh.height=delta.length()
	mesh.bottom_radius=radius
	mesh.top_radius=radius if top<0 else top
	var n:=part(root,mesh,mat,(a+b)*0.5)
	n.basis=Basis(Quaternion(Vector3.UP,delta.normalized()))
	return n

static func ball(root:Node3D,position:Vector3,radius:float,mat:Material,scale:Vector3=Vector3.ONE)->MeshInstance3D:
	var mesh:=SphereMesh.new()
	mesh.radius=radius
	mesh.height=radius*2
	mesh.radial_segments=20
	mesh.rings=10
	var n:=part(root,mesh,mat,position)
	n.scale=scale
	return n

static func tri(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3)->void:
	st.add_vertex(a);st.add_vertex(b);st.add_vertex(c)

static func blade(root:Node3D,steel:Material,length:float,width:float)->void:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var rows:Array=[]
	for row in [[0.12,width],[0.17,width*0.93],[length*0.83,width*0.70],[length,0.001]]:
		var y:float=row[0];var w:float=row[1]
		rows.append([Vector3(-w,y,0),Vector3(0,y,w*0.29),Vector3(w,y,0),Vector3(0,y,-w*0.29)])
	for row in rows.size()-1:
		for j in 4:
			var k:=(j+1)%4
			tri(st,rows[row][j],rows[row+1][j],rows[row][k])
			tri(st,rows[row][k],rows[row+1][j],rows[row+1][k])
	tri(st,rows[0][0],rows[0][1],rows[0][2]);tri(st,rows[0][0],rows[0][2],rows[0][3])
	st.generate_normals()
	part(root,st.commit(),steel)

static func plate(root:Node3D,poly:PackedVector2Array,depth:float,center_z:float,mat:Material,bevel:float=0.08)->void:
	var center:=Vector2.ZERO
	for p in poly:center+=p
	center/=float(poly.size())
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for i in poly.size():
		var j:=(i+1)%poly.size()
		var p:=poly[i];var q:=poly[j]
		var pi:=p.lerp(center,bevel);var qi:=q.lerp(center,bevel)
		var a:=Vector3(p.x,p.y,center_z)
		var b:=Vector3(q.x,q.y,center_z)
		var c:=Vector3(pi.x,pi.y,center_z+depth)
		var d:=Vector3(qi.x,qi.y,center_z+depth)
		var e:=Vector3(pi.x,pi.y,center_z-depth)
		var f:=Vector3(qi.x,qi.y,center_z-depth)
		tri(st,a,c,b);tri(st,b,c,d);tri(st,c,Vector3(center.x,center.y,center_z+depth),d)
		tri(st,a,b,e);tri(st,b,f,e);tri(st,e,f,Vector3(center.x,center.y,center_z-depth))
	st.generate_normals()
	part(root,st.commit(),mat)

static func create(key:String,rarity:int)->Node3D:
	var root:=Node3D.new()
	var steel:=Materials.finish("steel",Color("666d70"),5.0)
	var dark:=Materials.finish("steel",Color("33383b"),5.0)
	var brass:=Materials.finish("steel",Color("98805b") if rarity>=3 else Color("555653"),5.0)
	var leather:=Materials.finish("leather",Color("3c2921"),7.0)
	var wood:=Materials.finish("wood",Color("604432"),4.0)
	# Mesh-generated normals may vary at hard edges; the shell is double sided.
	for mat in [steel,dark,brass]:mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	if key.begins_with("sword") or key.begins_with("dagger"):
		var short:=key.begins_with("dagger")
		tube(root,Vector3(0,-0.14,0),Vector3(0,0.12,0),0.026,leather)
		for i in 5:
			var y:=-0.11+i*0.045
			tube(root,Vector3(0,y,0),Vector3(0,y+0.01,0),0.029,dark)
		ball(root,Vector3(0,-0.15,0),0.041,brass,Vector3(1,0.62,1))
		tube(root,Vector3(-0.16,0.12,0),Vector3(0.16,0.12,0),0.023,brass)
		ball(root,Vector3(-0.16,0.12,0),0.029,brass)
		ball(root,Vector3(0.16,0.12,0),0.029,brass)
		blade(root,steel,0.59 if short else 1.0,0.056 if short else 0.071)
	elif key.begins_with("hammer"):
		tube(root,Vector3(0,-0.18,0),Vector3(0,0.70,0),0.026,wood)
		tube(root,Vector3(0,-0.17,0),Vector3(0,0.16,0),0.030,leather)
		for i in 7:
			var y:=-0.15+i*0.045
			tube(root,Vector3(0,y,0),Vector3(0,y+0.009,0),0.031,brass if i in [0,6] else dark)
		ball(root,Vector3(0,-0.19,0),0.038,brass,Vector3(1,0.65,1))
		tube(root,Vector3(-0.16,0.70,0),Vector3(0.16,0.70,0),0.085,dark)
		tube(root,Vector3(0,0.58,0),Vector3(0,0.79,0),0.054,steel,0.043)
		for i in [-1.0,1.0]:
			tube(root,Vector3(i*0.14,0.70,0),Vector3(i*0.20,0.70,0),0.093,steel,0.072)
			tube(root,Vector3(i*0.115,0.70,0),Vector3(i*0.135,0.70,0),0.094,brass)
			ball(root,Vector3(i*0.202,0.70,0),0.043,brass,Vector3(0.25,1,1))
	elif key.begins_with("axe"):
		tube(root,Vector3(0,-0.17,0),Vector3(0,0.9,0),0.034,wood,0.025)
		tube(root,Vector3(0,-0.15,0),Vector3(0,0.15,0),0.04,leather)
		plate(root,PackedVector2Array([Vector2(-0.07,0.83),Vector2(0.16,0.87),Vector2(0.30,0.97),Vector2(0.36,0.88),Vector2(0.36,0.69),Vector2(0.30,0.56),Vector2(0.16,0.68),Vector2(-0.07,0.73)]),0.037,0,steel,0.15)
	elif key.begins_with("shield"):
		var tower:=key=="shield_tower"
		var bastion:=key=="shield_bastion"
		var outline:=PackedVector2Array([Vector2(-0.35,0.43),Vector2(0,0.48),Vector2(0.35,0.43),Vector2(0.36,-0.25),Vector2(0.23,-0.43),Vector2(0,-0.48),Vector2(-0.23,-0.43),Vector2(-0.36,-0.25)])
		if not tower and not bastion:outline=PackedVector2Array([Vector2(-0.31,0.43),Vector2(0,0.48),Vector2(0.31,0.43),Vector2(0.30,0.02),Vector2(0.20,-0.24),Vector2(0,-0.48),Vector2(-0.20,-0.24),Vector2(-0.30,0.02)])
		var curve:=0.26 if tower else (0.19 if bastion else 0.06)
		var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var coat:=Materials.finish("steel",Color.WHITE,5.0,true)
		coat.cull_mode=BaseMaterial3D.CULL_DISABLED
		var rows=[0.015,0.30,0.61,0.83,0.87,0.94,1.0,1.0,0.89,0.015]
		for r in rows.size():
			for e in outline.size():
				for k in 5:
					var unit:=outline[e].lerp(outline[(e+1)%outline.size()],float(k)/5.0)
					var p:=unit*float(rows[r])
					var z:=0.08-curve*pow(absf(p.x)/0.36,2.0)
					var thickness:=0.016 if r<6 else (-0.025 if r>=7 else 0.0)
					var color:=Color("8f754f") if r in [4,5,6] else (Color("333b49") if r<4 else Color("413229"))
					if r in [1,2] and absf(p.x)<0.035:color=Color("8e9ca5")
					st.set_color(color);st.add_vertex(Vector3(p.x,p.y,z+thickness))
		var cols:=outline.size()*5
		for r in rows.size()-1:
			for i in cols:
				var a:=r*cols+i;var b:=r*cols+(i+1)%cols
				for j in [a,b,a+cols,b,b+cols,a+cols]:st.add_index(j)
		st.generate_normals();part(root,st.commit(),coat)
		for i in outline.size():
			var p:=outline[i]*0.92
			ball(root,Vector3(p.x,p.y,0.10-curve*pow(absf(p.x)/0.36,2.0)),0.019,brass,Vector3(1,1,0.65))
		ball(root,Vector3(0,0.045,0.12),0.108,steel,Vector3(0.75,0.75,0.42))
		for y in [-0.10,0.11]:
			tube(root,Vector3(-0.12,y,-0.04),Vector3(0.12,y,-0.04),0.022,leather)
		root.set_meta("shield_curvature",curve)
	elif key.begins_with("bow"):
		var points:=[Vector3(0,-0.68,-0.10),Vector3(0,-0.48,0.06),Vector3(0,-0.23,0.15),Vector3(0,0,0.18),Vector3(0,0.23,0.15),Vector3(0,0.48,0.06),Vector3(0,0.68,-0.10)]
		for i in points.size()-1:tube(root,points[i],points[i+1],0.025 if i in [0,5] else 0.032,wood)
		tube(root,points[0],points[-1],0.005,leather)
		tube(root,Vector3(0,-0.10,0.18),Vector3(0,0.10,0.18),0.039,leather)
	else:
		var wand:=key.begins_with("wand")
		var bottom:=-0.16 if wand else -0.50
		var top:=0.52 if wand else 0.67
		tube(root,Vector3(0,bottom,0),Vector3(0,top,0),0.026 if wand else 0.034,wood,0.020 if wand else 0.029)
		for y in [0.12,top-0.06]:tube(root,Vector3(0,y,0),Vector3(0,y+0.035,0),0.039,brass)
		var gem:=StandardMaterial3D.new()
		gem.albedo_color=Color("5b818b")
		gem.roughness=0.25;gem.metallic=0.25
		ball(root,Vector3(0,top+0.055,0),0.055,gem,Vector3(0.85,1.4,0.85))
		for x in [-0.065,0.065]:
			tube(root,Vector3(0,top-0.03,0),Vector3(x,top+0.1,0),0.015,brass,0.008)
	return root
