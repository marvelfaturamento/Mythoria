extends RefCounted
## Original shaped fittings; dimensions are measured in the hero's bind pose.
const Shared=preload("res://scripts/characters/shared_animations.gd")
const Materials=preload("res://scripts/characters/armor_materials.gd")
const SkinWear=preload("res://scripts/characters/skin_wear.gd")
const Stuffin=preload("res://scripts/characters/stuffin3d_armor.gd")
const Anchors=preload("res://scripts/characters/armor_anchors.gd")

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
			if row.size()>4:p+=Vector3(row[4].x,0,row[4].y)
			v.append(inv*(frame*p))
			n.append((inv.basis.inverse().transposed()*frame.basis*Vector3(cos(a),0.2,sin(a))).normalized())
			var pigment:Color=row[3]
			if bind_name.ends_with("LowerLeg") and r>5 and r<17:
				var line:=absf(float(i-10))/5.0+absf(float(r-11))/6.0
				if line<1.2:pigment=pigment.darkened(0.42)
				if absf(line-1.0)<0.12 or line<0.36:pigment=rows[1][3]
			c.append(pigment)
			var secondary:=-1
			var mix:=0.0
			if row.size()>6:
				secondary=Stuffin.stable_bind(rig,actor.skin,str(row[5]))
				mix=clampf(float(row[6]),0.0,1.0) if secondary>=0 else 0.0
			j.append_array(PackedInt32Array([bind,maxi(secondary,0),0,0]))
			w.append_array(PackedFloat32Array([1.0-mix,mix,0,0]))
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
	if race=="elfa_noturna" and style=="Placas":
		dark=Color("202a38");main=Color("52657a");trim=Color("c6a477") if int(item.get("rarity",1))>=2 else Color("88949e")
	var mesh:=ArrayMesh.new()
	var closed:=false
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
			if race=="elfa_noturna":
				var anchor:Dictionary=Anchors.limbs(rig,slot,forward,h,"").get(side+"UpperArm",{})
				if not anchor.is_empty():
					center=anchor.frame*anchor.bounds.get_center()
					rx=anchor.bounds.size.x*0.48;rz=anchor.bounds.size.z*0.48;top=anchor.bounds.size.y*0.58
			# Rounded layered outer shoulder, above the deltoid. The
			# pronounced rim is a raised edge, not part of the torso.
			var rows:Array=[[top,rx*0.16,rz*0.16,trim],[top*0.86,rx*0.49,rz*0.50,main],[top*0.55,rx*0.81,rz*0.83,main],[top*0.30,rx*0.91,rz*0.93,dark],[top*0.19,rx*1.11,rz*1.06,trim],[top*0.10,rx*1.13,rz*1.08,trim],[-top*0.02,rx*0.87,rz*0.86,dark],[-top*0.15,rx*0.91,rz*0.90,main],[-top*0.23,rx*1.02,rz*0.98,trim],[-top*0.29,rx*1.02,rz*0.98,trim],[-top*0.35,rx*0.78,rz*0.78,dark],[-top*0.45,rx*0.85,rz*0.84,main],[-top*0.52,rx*0.89,rz*0.87,trim],[-top*0.56,rx*0.71,rz*0.71,dark]]
			if race=="elfa_noturna":
				rows.push_front([top*1.004,0.0001,0.0001,main])
			var b:String=Anchors.shoulder_bone(rig,side)
			rings(mesh,actor,rig,d,b,Transform3D(Basis.IDENTITY,center),rows,style,false,true)
			if style=="Placas" and int(item.get("rarity",1))>=2:
				var spike_frame:=Transform3D(Basis(Quaternion(Vector3.UP,(Vector3.UP+outward*0.62).normalized())),center+outward*rx*0.52+Vector3.UP*top*0.56)
				var spike:=h*0.045
				rings(mesh,actor,rig,d,b,spike_frame,[[spike,0.001,0.001,trim],[spike*0.63,spike*0.16,spike*0.18,main],[0,spike*0.40,spike*0.40,dark],[-spike*0.08,spike*0.46,spike*0.46,trim]],style,false,true)
				if int(item.get("rarity",1))>=3:
					# Original stylized guardian mask sculpt: raised brow,
					# inset eyes and muzzle rather than a painted emblem.
					var face:=center+forward*rz*0.88+Vector3.UP*top*0.21
					var face_frame:=Transform3D(Basis(Quaternion(Vector3.UP,forward)),face)
					var scale:=h*0.032
					rings(mesh,actor,rig,d,b,face_frame,[[scale*0.62,scale*0.29,scale*0.43,trim],[scale*0.39,scale*0.79,scale*0.55,main],[scale*0.18,scale*0.93,scale*0.52,dark],[-scale*0.02,scale*0.67,scale*0.49,main],[-scale*0.30,scale*0.39,scale*0.31,trim]],style,false,true)
					for eye in [-1.0,1.0]:
						var eye_frame:=face_frame.translated_local(Vector3(eye*scale*0.39,0.015*scale,scale*0.25))
						rings(mesh,actor,rig,d,b,eye_frame,[[scale*0.12,0.001,0.001,Color("171d28")],[0,scale*0.18,scale*0.13,Color("10131b")],[-scale*0.10,0.001,0.001,Color("171d28")]],style)

	elif slot in ["Botas","Luvas","Munhequeiras"]:
		for side in ["Left","Right"]:
			var legs:=slot=="Botas"
			var start:=at(rig,side+("Foot" if legs else "Hand"),hips)
			var end:=at(rig,side+("LowerLeg" if legs else "LowerArm"),start+Vector3.UP*h*0.18)
			var axis:=end-start;var length:=axis.length()
			if length<h*0.025:continue
			var up:=axis.normalized()
			var z:=(forward-up*up.dot(forward)).normalized()
			if z.length_squared()<0.01:z=Vector3.BACK
			var x:=up.cross(z).normalized()
			var frame:=Transform3D(Basis(x,up,x.cross(up).normalized()),start)
			var bind_name:String=side+("LowerLeg" if legs else "LowerArm")
			var lo:=0.02 if legs else -0.14
			var hi:=0.82 if legs else (0.57 if slot=="Luvas" else 0.91)
			if slot=="Munhequeiras":lo=0.57
			# Every ring is fitted locally, never to the widest point of
			# the whole calf. Tapered ankle and wrist follow the skin.
			var rows:Array=[]
			var row_count:=21 if legs else 13
			for k in row_count:
				var t:=lerpf(hi,lo,float(k)/(row_count-1))
				var center:=Vector2.ZERO
				var bounds:=Rect2();var found:=false
				for surface in data:
					for i in surface.vertices.size():
						if surface.names[i] not in [bind_name,side+("Foot" if legs else "Hand")]:continue
						var p:Vector3=frame.affine_inverse()*(surface.to_rig*surface.vertices[i])
						if absf(p.y-length*t)>length*0.105:continue
						var q:=Vector2(p.x,p.z)
						bounds=bounds.expand(q) if found else Rect2(q,Vector2.ZERO);found=true
				var rx:=h*0.014;var rz:=h*0.014
				if found:
					center=bounds.get_center();rx=maxf(rx,bounds.size.x*0.5);rz=maxf(rz,bounds.size.y*0.5)
				var clear:=h*(0.006 if legs else 0.0045)
				if slot=="Luvas" and k>=row_count-3:
					clear*=0.40
				var lip:=h*(0.004 if k in [0,1] else (0.001 if k>=row_count-2 else 0.0015))
				var tint:=trim if k in [0,1,row_count-2] else main.lerp(dark,0.20)
				if legs:
					if k in [2,4,15,18]:tint=dark
					if k in [3,16]:tint=trim
					
				if k==0:rows.append([t*length,rx*0.60,rz*0.60,dark,center])
				if slot in ["Luvas","Munhequeiras"]:
					tint=SkinWear.glove_color(item,style) if k not in [0,1,row_count-2] else SkinWear.glove_color(item,style).lightened(0.09)
				var row:Array=[t*length,rx+clear+lip,rz+clear+lip,tint,center]
				if slot=="Luvas" and k>=row_count-3:
					row.append_array([side+"Hand",0.25+0.30*float(k-(row_count-3))])
				rows.append(row)
				if k==row_count-1:
					var inner:Array=[t*length,rx*0.40,rz*0.40,tint,center]
					if slot=="Luvas":inner.append_array([side+"Hand",0.85])
					rows.append(inner)
			rings(mesh,actor,rig,d,bind_name,frame,rows,style)
	elif slot=="Cinto":
		var center:=hips+Vector3.UP*h*(0.075 if race=="elfa_noturna" else 0.015)
		var depth:=0.0
		for surface in data:
			for i in surface.vertices.size():
				if surface.names[i] not in ["Hips","Spine","Chest"] or surface.protected[i]:continue
				var p:Vector3=surface.to_rig*surface.vertices[i]-center
				if absf(p.y)<h*0.018 and absf(p.x)<h*0.025:depth=maxf(depth,p.dot(forward))
		var buckle:=center+forward*(depth+h*0.007)
		var frame:=Transform3D(Basis(Quaternion(Vector3.UP,forward)),buckle)
		rings(mesh,actor,rig,d,"Hips",frame,[[h*0.009,0.0,0.0,trim],[h*0.007,h*0.006,h*0.009,main],[h*0.004,h*0.010,h*0.011,dark],[h*0.006,h*0.016,h*0.014,trim],[h*0.004,h*0.022,h*0.017,trim],[-h*0.008,h*0.021,h*0.015,dark]],style,false,true)
	elif slot=="Capacete":
		# Large curved horns require their own model-specific crown. Keep
		# the item stats, but do not force a generic helmet over the horns.
		if race=="velyriano":return null
		var head:=at(rig,"Head",hips+Vector3.UP*h*0.35)
		closed=str(item.get("helmet_mode","closed" if race=="kitsune" and style=="Placas" else "open"))=="closed"
		if closed:
			# Compact replacement helmet. Head and ears are masked while
			# this is equipped; the open hat continues to show the face.
			var min_y:=head.y-h*0.045
			var max_y:=head.y+h*0.12
			var center:=Vector3(head.x,(min_y+max_y)*0.5,head.z)+forward*h*0.01
			var rx:=h*0.079;var rz:=h*0.087
			var top:=h*0.112
			var face_frame:=Transform3D(Basis.IDENTITY,center)
			var rows:Array=[[top,0.001,0.001,trim],[top*0.86,rx*0.53,rz*0.5,main],[top*0.53,rx*0.88,rz*0.85,main],[top*0.27,rx,rz,trim],[top*0.13,rx*0.95,rz*0.99,dark],[top*0.015,rx*0.95,rz*0.99,Color("111822")],[-top*0.08,rx*0.98,rz,trim],[-top*0.38,rx*0.89,rz*0.95,main],[-top*0.68,rx*0.67,rz*0.74,main],[-top*0.82,rx*0.59,rz*0.62,dark]]
			rings(mesh,actor,rig,d,"Head",face_frame,rows,style,false,true)
		else:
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
	if slot in ["Luvas","Munhequeiras"]:
		for i in mesh.get_surface_count():mesh.surface_set_material(i,SkinWear.material("Luvas",item,style,h))
	node.set_meta("anatomical_fitting",slot)
	if slot=="Capacete":
		node.set_meta("horn_clearance",true)
		node.set_meta("closed_helm",closed)
	return node

