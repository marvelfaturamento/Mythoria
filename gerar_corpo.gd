extends SceneTree

const N=80
const H=126
const D=48
const S=0.014
const O=Vector3(-0.56,-0.07,-0.336)
const L=N*H
var field=PackedFloat32Array()
var ids=PackedInt32Array()
var vert=PackedVector3Array()
var normals=PackedVector3Array()
var weights=PackedFloat32Array()
var bones=PackedInt32Array()
var indices=PackedInt32Array()
var colors=PackedColorArray()

func blob(center:Vector3,r:Vector3,k:float=0.035):
	var low = Vector3i(((center-r-O-Vector3.ONE*0.085)/S).floor().max(Vector3.ZERO))
	var high = Vector3i(((center+r-O+Vector3.ONE*0.085)/S).ceil().min(Vector3(N,H,D)))
	for z in range(low.z,high.z):
		for y in range(low.y,high.y):
			for x in range(low.x,high.x):
				var i=x+N*y+L*z
				var p=(O+Vector3(x,y,z)*S-center)/r
				var b=(p.length()-1.0)*minf(r.x,minf(r.y,r.z))
				var a=field[i]
				var h=maxf(0,k-absf(a-b))
				field[i]=minf(a,b)-h*h/(4*k)

func skin(p:Vector3):
	var a=absf(p.x)
	var y=p.y
	var id=1 if p.x<0 else 6
	var f=0.0
	var g=0.0
	var c=Color("153538")
	if a>0.285 and y>0.645:
		id+=3
		f=1.0-smoothstep(1.025,1.16,y)
		g=smoothstep(1.18,1.43,y)*(1.0-smoothstep(0.241,0.415,a))
		c=Color("33817b").lerp(Color("1a454b"),smoothstep(0.76,1.35,y))
	elif y<0.96:
		f=1.0-smoothstep(0.391,0.565,y)
		g=smoothstep(0.735,0.932,y)*(1.0-smoothstep(0.16,0.268,a)*0.38)
		if y<0.261:
			id+=1
			f=1.0-smoothstep(0.082,0.217,y)
		c=Color("347573").lerp(Color("282236"),smoothstep(0.149,0.401,y))
	else:
		g=1.0
	colors.append(c)
	bones.append_array(PackedInt32Array([id,id+1,0,0]))
	weights.append_array(PackedFloat32Array([(1-f)*(1-g),f*(1-g),g,0]))

func quad(i:int,u:int,v:int,rev:bool):
	var a=ids[i]
	var b=ids[i-u]
	var c=ids[i-u-v]
	var d=ids[i-v]
	if rev: indices.append_array(PackedInt32Array([a,b,c,a,c,d]))
	else: indices.append_array(PackedInt32Array([a,d,c,a,c,b]))

func _initialize():
	field.resize(L*D)
	field.fill(1.0)
	ids.resize(L*D)
	blob(Vector3(0,0.892,0),Vector3(0.207,0.147,0.142))
	blob(Vector3(0,1.098,0),Vector3(0.174,0.244,0.13))
	blob(Vector3(0,1.286,0.007),Vector3(0.274,0.205,0.157))
	blob(Vector3(0,1.44,0.021),Vector3(0.106,0.137,0.105))
	for x in [-1,1]:
		blob(Vector3(x*0.117,1.319,-0.079),Vector3(0.14,0.102,0.092))
		blob(Vector3(x*0.31,1.365,0),Vector3(0.159,0.116,0.122))
		blob(Vector3(x*0.39,1.244,0.013),Vector3(0.095,0.155,0.103))
		blob(Vector3(x*0.39,1.199,-0.045),Vector3(0.081,0.116,0.067))
		blob(Vector3(x*0.39,1.105,0.008),Vector3(0.074,0.109,0.074))
		blob(Vector3(x*0.39,1.01,0),Vector3(0.085,0.132,0.087))
		blob(Vector3(x*0.39,0.899,0),Vector3(0.058,0.118,0.059))
		blob(Vector3(x*0.39,0.794,0),Vector3(0.052,0.075,0.069))
		blob(Vector3(x*0.113,0.846,0.044),Vector3(0.111,0.118,0.115))
		blob(Vector3(x*0.131,0.713,0),Vector3(0.113,0.219,0.126))
		blob(Vector3(x*0.129,0.646,-0.047),Vector3(0.094,0.155,0.074))
		blob(Vector3(x*0.133,0.498,-0.009),Vector3(0.081,0.126,0.086))
		blob(Vector3(x*0.134,0.352,0.021),Vector3(0.086,0.158,0.093))
		blob(Vector3(x*0.133,0.199,0),Vector3(0.061,0.137,0.068))
		blob(Vector3(x*0.133,0.078,-0.046),Vector3(0.095,0.075,0.154))
	var offs=[0,1,N,N+1,L,L+1,L+N,L+N+1]
	var corners=[]
	for j in range(8): corners.append(Vector3(j&1,(j>>1)&1,(j>>2)&1))
	for z in range(1,D-2):
		for y in range(1,H-2):
			for x in range(1,N-2):
				var i=x+y*N+z*L
				var neg=field[i]<0
				var mixed=false
				for offset in offs:
					if (field[i+offset]<0)!=neg:
						mixed=true
						break
				if not mixed: continue
				var p=Vector3.ZERO
				var n=Vector3.ZERO
				var count=0
				for j in range(8):
					var m=i+offs[j]
					n+=Vector3(field[m+1]-field[m-1],field[m+N]-field[m-N],field[m+L]-field[m-L])
					for bit in [1,2,4]:
						if j&bit: continue
						var q=i+offs[j+bit]
						if (field[m]<0)==(field[q]<0): continue
						p+=corners[j].lerp(corners[j+bit],field[m]/(field[m]-field[q]))
						count+=1
				var pos=O+(Vector3(x,y,z)+p/count)*S
				ids[i]=vert.size()
				vert.append(pos)
				normals.append(n.normalized())
				skin(pos)
				if (field[i+1]<0)!=neg: quad(i,N,L,not neg)
				if (field[i+N]<0)!=neg: quad(i,L,1,not neg)
				if (field[i+L]<0)!=neg: quad(i,1,N,not neg)
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vert
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_COLOR]=colors
	arrays[Mesh.ARRAY_INDEX]=indices
	arrays[Mesh.ARRAY_BONES]=bones
	arrays[Mesh.ARRAY_WEIGHTS]=weights
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	print("Mesh ",vert.size()," faces ",indices.size()/3," saved ",ResourceSaver.save(mesh,"res://corpo.res"))
	quit()
