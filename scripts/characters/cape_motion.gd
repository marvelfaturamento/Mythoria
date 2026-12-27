extends MeshInstance3D
## A small, independent cloth grid. Shoulder anchors follow the chest while
## the hem follows the pelvis and trails behind acceleration. No rigid
## sheet or physics bodies are added to the player.
var rig:Skeleton3D
var chest:=-1
var hips:=-1
var left_knee:=-1
var right_knee:=-1
var width:=0.24
var height:=1.8
var back:=Vector3.FORWARD
var rest_center:=Vector3.ZERO
var mat:Material
var col:=Color("36424e")
var last_world:=Vector3.ZERO
var initialized:=false
var flow:=0.0
var sway:=0.0
var phase:=0.0
var elapsed:=0.0
const ROWS:=14
const COLS:=11

func setup(skeleton_ref:Skeleton3D,chest_bone:int,hip_bone:int,knee_l:int,knee_r:int,body_height:float,cape_width:float,back_dir:Vector3,material_ref:Material,color:Color)->void:
	rig=skeleton_ref;chest=chest_bone;hips=hip_bone;left_knee=knee_l;right_knee=knee_r
	height=body_height;width=cape_width;back=back_dir;mat=material_ref;col=color
	rest_center=rig.get_bone_global_rest(chest).origin
	# Initial mesh is ready for the equipment mini-preview.
	_rebuild(0.0)

func _process(dt:float)->void:
	if not is_instance_valid(rig) or not is_visible_in_tree():return
	elapsed+=dt
	if elapsed<1.0/30.0:return
	var step:=minf(elapsed,0.1);elapsed=0.0
	_rebuild(step)

func _point(bone:int,fallback:Vector3)->Vector3:
	return rig.get_bone_global_pose(bone).origin if bone>=0 else fallback

func _rebuild(dt:float)->void:
	if not is_instance_valid(rig):return
	var upper:=_point(chest,rest_center)
	var pelvis:=_point(hips,upper-Vector3.UP*height*0.27)
	var knees:=(_point(left_knee,pelvis-Vector3.UP*height*0.22)+_point(right_knee,pelvis-Vector3.UP*height*0.22))*0.5
	var world:=rig.global_position
	var velocity:=Vector3.ZERO
	if initialized and dt>0.0:velocity=(world-last_world)/dt
	last_world=world;initialized=true
	var local_v:=rig.global_basis.inverse()*velocity
	var speed:=Vector2(local_v.x,local_v.z).length()
	flow=lerpf(flow,clampf(speed*0.035,0.0,0.23),minf(dt*7.0,1.0))
	sway=lerpf(sway,clampf(-local_v.x*0.025,-0.10,0.10),minf(dt*5.0,1.0))
	phase+=dt*(2.4+speed*1.4)
	var right:=Vector3.RIGHT
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var to_local:=global_transform.affine_inverse()*rig.global_transform
	for row in ROWS:
		var t:=float(row)/(ROWS-1)
		var center:Vector3
		# Follow the spine/hips instead of intersecting the back when it bends.
		if t<0.45:center=upper.lerp(pelvis,t/0.45)
		else:center=pelvis.lerp(knees,(t-0.45)/0.55)
		center.y=minf(center.y,upper.y-height*0.50*t)
		# Clearance is measured from the posed spine, not from a fixed sheet.
		# At the hem, keep clear of the rear-most knee and swing backward.
		var clearance:=height*(0.145+0.06*t+flow*t*t)
		var anchor_projection:=maxf(upper.dot(back),pelvis.dot(back))
		if t>0.45:anchor_projection=maxf(anchor_projection,knees.dot(back))
		var min_back:=anchor_projection+height*(0.135+0.045*t)
		center+=back*maxf(clearance,min_back-center.dot(back))
		for column in COLS:
			var u:=float(column)/(COLS-1)*2.0-1.0
			var fold:=cos(u*PI*3.0+t*2.6)*height*0.012
			var flutter:=sin(phase-t*4.0+u*2.2)*height*(0.008+flow*0.09)*t*t
			var p:=center+right*(u*width*(0.84+t*0.31)+sway*t*t)+back*(fold+flutter)
			p.y+=height*0.016*t*u*u
			st.set_uv(Vector2((u+1.0)*0.5,t))
			st.set_color(col.darkened(0.18) if column in [0,COLS-1] or row==ROWS-1 else col)
			st.add_vertex(to_local*p)
	for row in ROWS-1:
		for column in COLS-1:
			var i:=row*COLS+column
			for index in [i,i+COLS,i+1,i+1,i+COLS,i+COLS+1]:st.add_index(index)
	st.generate_normals();st.generate_tangents();st.set_material(mat)
	mesh=st.commit()
