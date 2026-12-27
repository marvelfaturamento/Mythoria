extends RefCounted
## Original shaped fittings; dimensions are measured in the hero's bind pose.
const Shared=preload("res://scripts/characters/shared_animations.gd")
const Materials=preload("res://scripts/characters/armor_materials.gd")
const Stuffin=preload("res://scripts/characters/stuffin3d_armor.gd")

static func at(rig:Skeleton3D,name:String,fallback:Vector3)->Vector3:
	var b:=Shared.target_bone(rig,name)
	return rig.get_bone_global_rest(b).origin if b>=0 else fallback

static func finish(style:String)->StandardMaterial3D:
	var kind:="steel" if style=="Placas" else ("mail" if style=="Malha" else ("leather" if style=="Couro" else "cloth"))
	var mat:=Materials.finish(kind,Color.WHITE,7.0,true)
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.metallic=minf(mat.metallic,0.48)
	mat.roughness=maxf(mat.roughness,0.56)
	mat.normal_scale=0.15
	return mat

static func rings(mesh:ArrayMesh,actor:MeshInstance3D,rig:Skeleton3D,d:Dictionary,bind_name:String,frame:Transform3D,rows:Array,style:String,open_sides:bool=false,angular:bool=false)->void:
	var bind:=Stuffin.stable_bind(rig,actor.skin,bind_name)
	if bind<0:return
	var inv:Transform3D=d.to_rig.affine_inverse()
	var v:=PackedVector3Array();var n:=PackedVector3Array();var c:=PackedColorArray();var j:=PackedInt32Array();var w:=PackedFloat32Array();var inds:=PackedInt32Array()
	var cols:=40
	for r in rows.size():
		var row:Array=rows[r]
		for i in cols:
			var a:=TAU*float(i)/cols
			var facet:=1.0+0.10*cos(a*4.0) if angular else 1.0
			var raised:=0.0
			if angular:raised=float(row[1])*0.15*cos(a*4.0)*sin(PI*float(r)/maxf(1.0,rows.size()-1))
			var p:=Vector3(cos(a)*float(row[1])*facet,float(row[0])+raised,sin(a)*float(row[2])*facet)
			v.append(inv*(frame*p))
			n.append((inv.basis.inverse().transposed()*frame.basis*Vector3(cos(a),0.2,sin(a))).normalized())
			c.append(row[3]);j.append_array(PackedInt32Array([bind,0,0,0]));w.append_array(PackedFloat32Array([1,0,0,0]))
	for r in rows.size()-1:
		for i in cols:
			var k:=(i+1)%cols
			# Ear slots in the bottom edge of the crown; the head and
			# eyes remain visible. Front and rear still have a rim.
			if open_sides and r>=rows.size()-3 and (i<4 or i>35 or (i>16 and i<24)):continue
			var a:=r*cols+i;var b:=r*cols+k;var cc:=(r+1)*cols+i;var dd:=(r+1)*cols+k
			inds.append_array(PackedInt32Array([a,cc,b,b,cc,dd]))
	# Recompute smooth normals including the bevels.
	var sum:=PackedVector3Array();sum.resize(v.size())
	for i in range(0,inds.size(),3):
		var a:=inds[i];var b:=inds[i+1];var cc:=inds[i+2]
		var normal:Vector3=(v[cc]-v[a]).cross(v[b]-v[a])
		if normal.dot(n[a]+n[b]+n[cc])<0:normal=-normal
		sum[a]+=normal;sum[b]+=normal;sum[cc]+=normal
	for i in v.size():
		if sum[i].length_squared()>0.000000001:n[i]=sum[i].normalized()
	var arrays:=[];arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=v;arrays[Mesh.ARRAY_NORMAL]=n;arrays[Mesh.ARRAY_COLOR]=c;arrays[Mesh.ARRAY_BONES]=j;arrays[Mesh.ARRAY_WEIGHTS]=w;arrays[Mesh.ARRAY_INDEX]=inds
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	mesh.surface_set_material(mesh.get_surface_count()-1,finish(style))

static func make(rig:Skeleton3D,actor:MeshInstance3D,holder:Node3D,data:Array,slot:String,item:Dictionary,style:String,race:String)->MeshInstance3D:
	if data.is_empty():return null
	var d:Dictionary=data[0]
	var h:float=d.height
	var hips:=at(rig,"Hips",Vector3.ZERO)
	var forward:=Vector3.BACK if at(rig,"LeftToes",Vector3.BACK).z>=at(rig,"LeftFoot",Vector3.ZERO).z else Vector3.FORWARD
	var dark:=Color("424a59") if style=="Placas" else Color("4c3930")
	var main:=Color("8290a0") if style=="Placas" else Color("77604d")
	var trim:=Color("d1ac74") if int(item.get("rarity",1))>=2 else Color("8d8576")
	var mesh:=ArrayMesh.new()
	if slot=="Ombreiras":
		for side in ["Left","Right"]:
			var shoulder:=at(rig,side+"UpperArm",hips)
			var elbow:=at(rig,side+"LowerArm",shoulder+Vector3.DOWN*h*0.16)
			if shoulder==hips:continue
			var outward:=Vector3(signf(shoulder.x-hips.x),0,0)
			if outward==Vector3.ZERO:outward=Vector3.RIGHT if side=="Left" else Vector3.LEFT
			var center:=shoulder+outward*h*0.026+Vector3.UP*h*0.018
			var rx:=h*0.072;var rz:=h*0.060;var top:=h*0.076
			for surface in data:
				for i in surface.vertices.size():
					if surface.names[i] not in [side+"Shoulder",side+"UpperArm"]:continue
					var p:Vector3=surface.to_rig*surface.vertices[i]
					if p.distance_to(shoulder)>shoulder.distance_to(elbow)*0.60:continue
					if (p-shoulder).dot(outward)<-h*0.02:continue
					rx=maxf(rx,absf(p.x-center.x)+h*0.010)
					rz=maxf(rz,absf(p.z-center.z)+h*0.010)
					top=maxf(top,p.y-center.y+h*0.017)
			rx=minf(rx,h*0.125);rz=minf(rz,h*0.107);top=minf(top,h*0.11)
			# Rounded layered outer shoulder, above the deltoid. The
			# pronounced rim is a raised edge, not part of the torso.
			var rows:Array=[[top,rx*0.16,rz*0.16,trim],[top*0.86,rx*0.49,rz*0.50,main],[top*0.55,rx*0.81,rz*0.83,main],[top*0.30,rx*0.91,rz*0.93,dark],[top*0.19,rx*1.11,rz*1.06,trim],[top*0.10,rx*1.13,rz*1.08,trim],[-top*0.02,rx*0.87,rz*0.86,dark],[-top*0.15,rx*0.91,rz*0.90,main],[-top*0.23,rx*1.02,rz*0.98,trim],[-top*0.29,rx*1.02,rz*0.98,trim],[-top*0.35,rx*0.78,rz*0.78,dark],[-top*0.45,rx*0.85,rz*0.84,main],[-top*0.52,rx*0.89,rz*0.87,trim],[-top*0.56,rx*0.71,rz*0.71,dark]]
			var b:String=side+"Shoulder" if Shared.target_bone(rig,side+"Shoulder")>=0 else side+"UpperArm"
			rings(mesh,actor,rig,d,b,Transform3D(Basis.IDENTITY,center),rows,style,false,true)
	elif slot=="Botas":
		for side in ["Left","Right"]:
			var knee:=at(rig,side+"LowerLeg",hips)
			var foot:=at(rig,side+"Foot",knee+Vector3.DOWN*h*0.19)
			var axis:=knee-foot;var length:=axis.length()
			if length<h*0.025:continue
			var up:=axis.normalized()
			var z:=(forward-up*up.dot(forward)).normalized()
			if z.length_squared()<0.01:z=Vector3.BACK
			var x:=up.cross(z).normalized()
			var frame:=Transform3D(Basis(x,up,x.cross(up).normalized()),foot)
			var rx:=h*0.030;var rz:=h*0.032
			for surface in data:
				for i in surface.vertices.size():
					if surface.names[i]!=side+"LowerLeg":continue
					var p:Vector3=frame.affine_inverse()*(surface.to_rig*surface.vertices[i])
					if p.y<length*0.12 or p.y>length*0.77:continue
					rx=maxf(rx,absf(p.x)+h*0.006);rz=maxf(rz,absf(p.z)+h*0.006)
			rx=minf(rx,h*0.075);rz=minf(rz,h*0.085)
			var lo:=length*0.08;var hi:=length*0.75
			var rows:Array=[[hi,rx*0.96,rz*0.98,trim],[hi-length*0.035,rx*1.06,rz*1.06,trim],[hi-length*0.085,rx*1.04,rz*1.05,main],[hi-length*0.14,rx*0.91,rz*0.93,dark],[length*0.47,rx*0.93,rz*1.02,main],[length*0.30,rx*0.87,rz*0.94,main],[length*0.23,rx*0.83,rz*0.87,dark],[lo+length*0.05,rx*0.92,rz*0.92,trim],[lo,rx*0.83,rz*0.83,dark]]
			rings(mesh,actor,rig,d,side+"LowerLeg",frame,rows,style)
	elif slot=="Capacete":
		var head:=at(rig,"Head",hips+Vector3.UP*h*0.35)
		var rx:=h*0.065;var rz:=h*0.071
		# Fit a compact central crown between ears/horns; never use full
		# ear span or muzzle length as a helmet bounding box.
		var center:=head+Vector3.UP*h*0.074-forward*h*0.012
		for surface in data:
			for i in surface.vertices.size():
				if surface.names[i]!="Head":continue
				var p:Vector3=surface.to_rig*surface.vertices[i]-head
				if p.y<h*0.025 or p.y>h*0.115 or absf(p.x)>h*0.10:continue
				rx=maxf(rx,absf(p.x)+h*0.005)
				rz=maxf(rz,absf(p.z)+h*0.006)
		rx=minf(rx,h*0.09);rz=minf(rz,h*0.10)
		var top:=h*0.058
		var rows:Array=[[top,rx*0.08,rz*0.08,trim],[top*0.85,rx*0.45,rz*0.48,main],[top*0.53,rx*0.80,rz*0.81,main],[top*0.18,rx,rz,dark],[0,rx*1.03,rz*1.04,trim],[-h*0.004,rx,rz,trim]]
		rings(mesh,actor,rig,d,"Head",Transform3D(Basis.IDENTITY,center),rows,style,true)
	if mesh.get_surface_count()==0:return null
	var node:=MeshInstance3D.new();node.name="Fitted_"+slot
	node.mesh=mesh;node.skin=actor.skin;holder.add_child(node);node.skeleton=node.get_path_to(rig)
	node.custom_aabb=actor.custom_aabb
	node.set_meta("anatomical_fitting",slot)
	if slot=="Capacete":node.set_meta("horn_clearance",true)
	return node
