extends RefCounted
## Transfer skin deformation from the actual character rather than assigning
## whole sections of a garment to one bone.
var cell_size:=0.045
var cells:Dictionary={}
var points:=PackedVector3Array()
var refs:Array=[]
var seen:Dictionary={}
var surface_data:Array=[]
func _init(data:Array,section:String):
	surface_data=data
	cell_size=float(data[0].height)*0.026
	var scale:float=data[0].height/1.716336
	for si in data.size():
		var d:Dictionary=data[si]
		for i in d.vertices.size():
			if d.hair[i] or d.protected[i]:continue
			var p:Vector3=d.to_rig*d.vertices[i]
			var name:String=d.names[i].trim_prefix("Left").trim_prefix("Right")
			if section=="torso":
				if p.y<1.025*scale or p.y>1.49*scale or absf(p.x)>0.205*scale or name not in ["Hips","Spine","Chest","UpperChest","Neck","Shoulder","UpperArm"]:continue
			else:
				if p.y>1.13*scale or p.y<0.065*scale or name not in ["Hips","Spine","UpperLeg","LowerLeg","Foot","Toes"]:continue
			var key:=Vector3i((p/(cell_size*0.065)).round())
			if seen.has(key):continue
			seen[key]=true
			var cell:=bucket(p)
			if not cells.has(cell):cells[cell]=[]
			cells[cell].append(points.size())
			points.append(p);refs.append(Vector2i(si,i))
func bucket(p:Vector3)->Vector3i:
	return Vector3i((p/cell_size).floor())
func apply(st:SurfaceTool,p:Vector3)->void:
	var c:=bucket(p)
	var near:Array[int]=[]
	var distances:Array[float]=[]
	for x in range(-1,2):
		for y in range(-1,2):
			for z in range(-1,2):
				for index in cells.get(c+Vector3i(x,y,z),[]):
					var dist:=p.distance_squared_to(points[index])
					if near.size()>=8 and dist>=distances[-1]:continue
					var at:=distances.bsearch(dist)
					distances.insert(at,dist);near.insert(at,index)
					if near.size()>8:distances.pop_back();near.pop_back()
	if near.is_empty():
		var best:=INF;var pick:=0
		for i in points.size():
			var dist:=p.distance_squared_to(points[i])
			if dist<best:best=dist;pick=i
		near.append(pick);distances.append(best)
	var totals:Dictionary={}
	for j in near.size():
		var ref:Vector2i=refs[near[j]]
		var d:Dictionary=surface_data[ref.x]
		var factor:=1.0/maxf(distances[j],0.000015)
		for k in d.stride:
			var at:int=ref.y*d.stride+k
			var bone:int=d.joints[at]
			totals[bone]=float(totals.get(bone,0.0))+factor*float(d.weights[at])
	var keys:=totals.keys()
	keys.sort_custom(func(a,b):return totals[a]>totals[b])
	var ids:=PackedInt32Array([0,0,0,0]);var ws:=PackedFloat32Array([0,0,0,0])
	var total:=0.0
	for k in mini(4,keys.size()):
		ids[k]=keys[k];ws[k]=totals[keys[k]];total+=ws[k]
	if total>0:
		for k in 4:ws[k]/=total
	else:ws[0]=1.0
	st.set_bones(ids);st.set_weights(ws)

## Cubic interpolation with continuous slopes across measured cross-sections.
static func profile(rows:Array,x:float)->Array:
	var i:=0
	while i<rows.size()-2 and x>float(rows[i+1][0]):i+=1
	var lo:Array=rows[i];var hi:Array=rows[i+1]
	var pre:Array=rows[maxi(0,i-1)];var post:Array=rows[mini(rows.size()-1,i+2)]
	var dt:float=hi[0]-lo[0]
	var t:=clampf((x-float(lo[0]))/dt,0.0,1.0)
	var t2:=t*t;var t3:=t2*t
	var values:Array=[]
	for k in range(1,lo.size()):
		var a:float=lo[k];var b:float=hi[k]
		var slope_a:float=(hi[k]-pre[k])/maxf(hi[0]-pre[0],0.0001)
		var slope_b:float=(post[k]-lo[k])/maxf(post[0]-lo[0],0.0001)
		values.append((2*t3-3*t2+1)*a+(t3-2*t2+t)*slope_a*dt+(-2*t3+3*t2)*b+(t3-t2)*slope_b*dt)
	return values
