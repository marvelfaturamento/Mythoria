extends RefCounted
## Garments cut directly from the character topology. Edges are clipped
## between vertices rather than snapped to nearby triangles.
const Catalog=preload("res://scripts/characters/item_catalog.gd")
static func distance(d:Dictionary,v:int,section:String,long_sleeve:bool,boots:bool)->float:
	var scale:float=d.height/1.716336
	var p:Vector3=(d.to_rig*d.vertices[v])/scale
	if section=="pants":
		if d.names[v].trim_prefix("Left").trim_prefix("Right") in ["Hand","LowerArm","UpperArm","Shoulder"]:return -0.02*scale
		return minf(minf(p.y-(0.28 if boots else 0.105),1.119-p.y),0.244-absf(p.x))*scale
	# A round high neckline and sleeves are one connected garment. Keep
	# actual braid/back hair separate from the fabric.
	if d.hair[v] and ((d.names[v]=="Head" and absf(p.x)<0.09 and p.y>1.43) or (p.x< -0.105 and p.z>0.027) or (p.y>1.408 and p.z< -0.075 and absf(p.x)<0.105)):return -0.015*scale
	var side:="Left" if p.x>=0 else "Right"
	var shoulder:Vector3=d.limits[side+"UpperArm"]/scale
	var elbow:Vector3=d.limits[side+"LowerArm"]/scale
	var wrist:Vector3=d.limits[side+"Hand"]/scale
	var arm_axis:Vector3=(elbow-shoulder).normalized()
	var wrist_axis:Vector3=(wrist-elbow).normalized()
	var sleeve_edge:float=(shoulder.lerp(elbow,0.43)-p).dot(arm_axis)
	if long_sleeve:sleeve_edge=(wrist-p).dot(wrist_axis)+0.008
	var sleeve:=maxf(0.157-absf(p.x),sleeve_edge)
	var hem:=maxf(p.y-1.091,absf(p.x)-0.187)
	var collar_top:=1.49+0.046*smoothstep(0.070,0.145,absf(p.x))
	# Keep the rear neckline at a level height instead of an angular dip.
	if p.z< -0.055 and absf(p.x)<0.105:collar_top=1.476
	return minf(minf(collar_top-p.y,hem),sleeve)*scale

static func distances(d:Dictionary,section:String,long_sleeve:bool,boots:bool)->PackedFloat32Array:
	var a:=PackedFloat32Array();a.resize(d.vertices.size())
	for i in a.size():a[i]=distance(d,i,section,long_sleeve,boots)
	if section=="torso":
		# Extend the hair exclusion to adjacent vertices of the braid.
		# Dark strands can be missed by the original color classifier.
		var scale:float=d.height/1.716336
		var hair:=PackedByteArray();hair.resize(a.size())
		for i in hair.size():
			var p:Vector3=d.to_rig*d.vertices[i]/scale
			if d.hair[i] and ((p.x< -0.095 and p.z>0.022) or (p.y>1.408 and p.z< -0.075 and absf(p.x)<0.105) or (p.y>1.43 and absf(p.x)<0.085 and d.names[i]=="Head")):hair[i]=1
		for iteration in 1:
			var expanded:=hair.duplicate()
			for k in range(0,d.indices.size()-2,3):
				var x:int=d.indices[k];var y:int=d.indices[k+1];var z:int=d.indices[k+2]
				if hair[x] or hair[y] or hair[z]:
					expanded[x]=1;expanded[y]=1;expanded[z]=1
			hair=expanded
		for i in hair.size():
			if hair[i]:
				var p:Vector3=d.to_rig*d.vertices[i]/scale
				if (p.x< -0.075 and p.z>0.012) or (p.y>1.40 and p.z< -0.06 and absf(p.x)<0.105) or (p.y>1.465 and absf(p.x)<0.085):
					a[i]=minf(a[i],-0.012*scale)
	return a
