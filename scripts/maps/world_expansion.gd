extends RefCounted
## Continuous eastward expansion of Forest-Godot4. Generated in memory; never
## overwrites the downloaded terrain region or its saved resources.
const NewWorld = preload("res://scripts/maps/new_world.gd")
const Assets = preload("res://scripts/maps/expansion_assets.gd")
const Collision = preload("res://scripts/world_collision.gd")
const Roads = preload("res://scripts/maps/region_roads.gd")
const Masonry = preload("res://scripts/maps/city/masonry.gd")
const StoneCity = preload("res://scripts/maps/city/stone_city.gd")
const Coast = preload("res://scripts/maps/coast/coast_shape.gd")
const CITY_A := Vector2(365,184)
const CITY_B := Vector2(670,144)
const CROSSING := Vector2(255,184)
const HIGHWAY = [Vector2(255,184),Vector2(285,184),Vector2(325,184),CITY_A,Vector2(405,184),Vector2(440,170),Vector2(480,147),Vector2(520,132),Vector2(558,132),Vector2(602,144),CITY_B,Vector2(720,144)]
var parent: Node3D
var forest
var data: Object
var highway: PackedVector2Array
var approach: PackedVector2Array
var centers: Array[Vector2] = [CITY_A,CITY_B]
var towns: Array[Node3D] = []
var bridge_route: PackedVector2Array
var residents: Array[Node3D] = []
var imported_worlds: Array[Node3D] = []

func setup(game: Node3D, map) -> bool:
	parent=game
	forest=map
	data=forest.terrain.get("data")
	if not data or int(forest.terrain.get("region_size"))!=256: return false
	if data.get_region_locations()!=[Vector2i(0,0)]: return false
	var edge:=PackedFloat32Array()
	for z in range(256): edge.append(forest.height(255,z))
	for region_x in [1,2,3]:
		var region: Object=data.add_region_blank(Vector2i(region_x,0),false)
		if not region: return false
		var image:=Image.create(256,256,false,Image.FORMAT_RF)
		var control:=PackedByteArray()
		control.resize(256*256*4)
		for z in range(256):
			for x in range(256):
				var wx: float=region_x*256+x
				var wz: float=z
				var h:=_height(wx,wz)
				if region_x==1: h=lerpf(edge[z],h,smoothstep(0.0,36.0,x))
				image.set_pixel(x,z,Color(h,0,0,1))
		# Sample the plugin's own control encoding instead of assuming bit layout.
		var sample:=Vector3(region_x*256+1,0,1)
		data.set_control_base_id(sample,1)
		data.set_control_overlay_id(sample,1)
		var grass:int=data.get_control(sample)
		data.set_control_base_id(sample,0)
		data.set_control_overlay_id(sample,0)
		var rock:int=data.get_control(sample)
		data.set_control_base_id(sample,2)
		data.set_control_overlay_id(sample,2)
		var sand:int=data.get_control(sample)
		for z in range(256):
			for x in range(256):
				var h:=image.get_pixel(x,z).r
				var slope:=maxf(absf(h-image.get_pixel(mini(x+1,255),z).r),absf(h-image.get_pixel(x,mini(z+1,255)).r))
				var kind:=(0 if slope>0.55 else 1) if region_x<3 else Coast.ground(768.0+x,z,h,slope)
				control.encode_u32((z*256+x)*4,[rock,grass,sand][kind])
		region.set_height_map(image)
		region.set_control_map(Image.create_from_data(256,256,false,Image.FORMAT_RF,control))
	data.update_maps()
	forest.max_x=Coast.LIMIT
	highway=PackedVector2Array(HIGHWAY)
	var start:=Vector2(game.spawn_point.x,game.spawn_point.z)
	# The original river splits the map. The stock bridge links both banks.
	var before:=_find_approach(start,Vector2(121,110))
	var after:=_find_approach(Vector2(134,137),CROSSING)
	bridge_route=PackedVector2Array([Vector2(121,110),Vector2(127,122),Vector2(134,137)])
	approach=before.duplicate()
	approach.append_array(bridge_route)
	approach.append_array(after)
	# Paint directly onto the terrain, not a suspended beige overlay.
	_paint_route(highway,3.0)
	if before.size()>1: _paint_route(before,2.3)
	if after.size()>1: _paint_route(after,2.3)
	for center in centers:
		_paint_route(PackedVector2Array([center+Vector2(0,-25),center+Vector2(0,25)]),2.6)
		_paint_plaza(center)
	data.update_maps()
	# Extra path on the original edge is optional when steep/water blocks a route.
	# All generated roads after the crossing are graded and contiguous.
	_town(CITY_A,"Vila de Cedro",false)
	_town(CITY_B,"Fortaleza de Ferro",true)
	_imported_locations()
	_scenery()
	_spawn_encounters()
	_sign(Vector2(270,178),"Vila de Cedro  →")
	_sign(Vector2(361,158),"Cidade de Pedra  ↑")
	_sign(Vector2(425,175),"Passo das Montanhas  →")
	_paint_route(PackedVector2Array(Coast.ROAD),3.0)
	_sign(Vector2(598,139),"Fortaleza de Ferro  →")
	_sign(Vector2(716,149),"Porto de Veyra  →")
	if before.size()>1: _sign(before[mini(3,before.size()-1)]+Vector2(2,2),"Estrada do Leste  →")
	_sign(Vector2(136,139),"Vila de Cedro  →")
	print("MYTHORIA_WORLD: 4 connected regions; approach samples=",approach.size()," legs=",before.size(),"/",after.size())
	return true

func _height(x:float,z:float)->float:
	var p:=Vector2(x,z)
	var base:=19.0+2.0*sin(x*0.028)+1.5*cos(z*0.047)+0.9*sin(x*0.07+z*0.04)
	var range_weight:=exp(-pow((x-505.0)/83.0,2.0))
	var peaks:=range_weight*(42.0*exp(-pow((z-48.0)/38.0,2.0))+47.0*exp(-pow((z-224.0)/40.0,2.0)))
	var ridges:=range_weight*4.7*(sin(x*0.12+sin(z*0.09))+1.0)*smoothstep(15.0,45.0,absf(z-138.0))
	var h:=base+peaks+ridges
	for c in centers:
		h=lerpf(h,20.0 if c==CITY_A else 22.0,1.0-smoothstep(33.0,49.0,p.distance_to(c)))
	for c in [NewWorld.CITY,NewWorld.SANCTUARY]:
		h=lerpf(h,22.0,1.0-smoothstep(25.0,40.0,p.distance_to(c)))
	# Plato da cidade de pedra, ao norte da Vila de Cedro.
	h=lerpf(h,StoneCity.LEVEL-0.05,1.0-smoothstep(56.0,74.0,p.distance_to(StoneCity.CENTER)))
	# Flatten the valley floor of the mountain road without flattening peaks.
	var d:=_distance_to_route(p,PackedVector2Array(HIGHWAY))
	var road_h:=20.0+2.0*smoothstep(400.0,620.0,x)
	h=lerpf(h,road_h,1.0-smoothstep(4.0,17.0,d))
	if x<740.0: return h
	# Litoral: a estrada desce em rampa suave ate o cais.
	h=lerpf(h,road_h,(1.0-smoothstep(4.0,17.0,_distance_to_route(p,PackedVector2Array(Coast.ROAD))))*smoothstep(738.0,756.0,x)*(1.0-smoothstep(752.0,772.0,x)))
	return Coast.height(x,z,h) if x>=764.0 else h

func _distance_to_route(p:Vector2, route:PackedVector2Array)->float:
	var d:=INF
	for i in range(route.size()-1):
		d=minf(d,p.distance_to(Geometry2D.get_closest_point_to_segment(p,route[i],route[i+1])))
	return d

func _find_approach(start:Vector2,finish:Vector2)->PackedVector2Array:
	# Graph on the original terrain; avoid water and excessive grades.
	var graph:=AStar2D.new()
	var heights:={}
	var step:=3
	var space:=parent.get_world_3d().direct_space_state if is_instance_valid(parent) else null
	for z in range(4,253,step):
		for x in range(4,254,step):
			var h:float=forest.height(x,z)
			if not is_finite(h) or h<8.7: continue
			var id:=z*256+x
			heights[id]=h
			graph.add_point(id,Vector2(x,z))
	for id in heights:
		var p:=graph.get_point_position(id)
		for delta in [Vector2(step,0),Vector2(0,step),Vector2(step,step),Vector2(step,-step)]:
			var q:Vector2=p+delta
			var other:=int(q.y)*256+int(q.x)
			if not heights.has(other): continue
			if absf(heights[id]-heights[other])/delta.length()>0.57: continue
			var mid:float=forest.height((p.x+q.x)*0.5,(p.y+q.y)*0.5)
			if not is_finite(mid) or mid<8.7: continue
			if space:
				var v:=Vector3(p.x,heights[id]+0.65,p.y)
				var end:=Vector3(q.x,heights[other]+0.65,q.y)
				var dir:Vector3=(end-v).normalized()
				var hit:Dictionary=space.intersect_ray(PhysicsRayQueryParameters3D.create(v-dir*0.3,end+dir*0.3,2))
				if not hit.is_empty() and absf(hit.normal.y)<0.6: continue
			graph.connect_points(id,other)
	if graph.get_point_count()==0: return PackedVector2Array()
	var result:=graph.get_point_path(graph.get_closest_point(start),graph.get_closest_point(finish))
	if result.size()>0: result.append(finish)
	return result

func _paint_route(route:PackedVector2Array,radius:float):
	var visited:={}
	for i in range(route.size()-1):
		var a:=route[i]
		var b:=route[i+1]
		var steps:=maxi(1,ceili(a.distance_to(b)))
		for s in range(steps+1):
			var p:=a.lerp(b,float(s)/steps)
			for x in range(floori(p.x-radius),ceili(p.x+radius)+1):
				for z in range(floori(p.y-radius),ceili(p.y+radius)+1):
					var pos:=Vector2i(x,z)
					if visited.has(pos) or Vector2(pos).distance_to(p)>radius: continue
					if x<0 or x>1023 or z<0 or z>255: continue
					visited[pos]=true
					_paint(pos,2,1,0.0 if Vector2(pos).distance_to(p)<radius-0.7 else 0.4)

func _paint(pos:Vector2i,base:int,overlay:int,blend:float):
	var p:=Vector3(pos.x,0,pos.y)
	if not is_finite(forest.height(p.x,p.z)): return
	data.set_control_auto(p,false)
	data.set_control_base_id(p,base)
	data.set_control_overlay_id(p,overlay)
	data.set_control_blend(p,blend)

func _paint_plaza(center:Vector2):
	for x in range(int(center.x)-9,int(center.x)+10):
		for z in range(int(center.y)-9,int(center.y)+10):
			_paint(Vector2i(x,z),2,1,0.0)

func _ground(p:Vector2)->Vector3:
	return Vector3(p.x,forest.height(p.x,p.y),p.y)

func _town(center:Vector2,label:String,fort:bool):
	var town:=Node3D.new()
	town.name="FortalezaDeFerro" if fort else "VilaDeCedro"
	parent.add_child(town)
	towns.append(town)
	# Buildings occupy dedicated blocks, away from the cross-shaped main roads.
	var layout=[Vector2(-15.5,-15),Vector2(15.5,-15),Vector2(-15.5,15),Vector2(15.5,15),Vector2(-27.2,-18),Vector2(27.2,-18),Vector2(-27.2,18),Vector2(27.2,18)]
	for i in range(layout.size()):
		var p:Vector2=center+layout[i]
		parent.build_home(p,PI if layout[i].y>0 else 0.0,i+(3 if fort else 0),town)
	# Gate towers with open passage (main east-west route).
	for sign_x in [-1,1]:
		for sign_z in [-1,1]:
			var p:=center+Vector2(sign_x*34,sign_z*7)
			var m:=Masonry.new()
			m.tower(Vector3(0,-0.6,0),2.4,10.5,4.6 if sign_z>0 else 0.0)
			var tower:=m.finish(town,"TorreDoPortao")
			tower.global_position=_ground(p)
	if fort:
		# Perimeter walls with open gates in the middle of each side.
		for side in [-1,1]:
			for z in [-19.0,19.0]:
				_wall(town,center+Vector2(side*34,z),Vector3(1.5,4.0,16.0))
			for x in [-19.0,19.0]:
				_wall(town,center+Vector2(x,side*29),Vector3(25.0,4.0,1.5))
	for spec in [["Stall_Empty.gltf",Vector2(-7,-7),2.5],["Stall_Cart_Empty.gltf",Vector2(7,7),2.0],["Barrel.gltf",Vector2(-7,7),0.85],["Crate_Wooden.gltf",Vector2(7,-7),0.85],["Bench.gltf",Vector2(5,9),0.85],["Banner_1.gltf",Vector2(-5,-9),2.6]]:
		Assets.spawn(town,"props",spec[0],_ground(center+spec[1]),spec[2])
	for spec in [["villager",Vector2(-5,-7),"Morador"],["farmer",Vector2(6,7),"Agricultor"],["elf-ranger",Vector2(-31,4),"Guarda"],["scout",Vector2(31,-4),"Patrulheiro"],["miller",Vector2(11,-5),"Artesão"]]:
		var npc:=Node3D.new()
		town.add_child(npc)
		npc.position=_ground(center+spec[1])
		var visual=parent._new_npc(npc,spec[0])
		if visual:
			residents.append(npc)
			parent.register_resident(npc,visual,spec[0],4.0)
			_label(npc,spec[2],2.5,35)
		else: npc.queue_free()
	parent.build_merchant(center+Vector2(-5,10))
	parent.build_forge(center+Vector2(5,-10))
	var anchor:=Node3D.new()
	town.add_child(anchor)
	anchor.position=_ground(center)
	_label(anchor,label,4.7,72)

func _imported_locations():
	var city:=NewWorld.build(parent,"CidadeDasMuralhas","cidade.glb",NewWorld.CITY,62.0,2.7,PI)
	var sanctuary:=NewWorld.build(parent,"SantuarioDosPortais","santuario.glb",NewWorld.SANCTUARY,45.0,1.3,PI)
	if city:
		imported_worlds.append(city)
		_paint_route(PackedVector2Array([CITY_B+Vector2(0,30),Vector2(670,184),Vector2(670,187)]),3.0)
		_sign(Vector2(670,181),"Cidade das Muralhas  ↑")
		# A road-side group and traders stay outside the monolithic city mesh.
		for spec in [["villager",Vector2(-11,-24),"Morador"],["farmer",Vector2(-7,-24),"Coletor"],["elf-ranger",Vector2(8,-25),"Guarda"],["scout",Vector2(12,-25),"Patrulheiro"]]:
			var npc:=Node3D.new()
			parent.add_child(npc)
			npc.global_position=_ground(NewWorld.CITY+spec[1])
			var visual=parent._new_npc(npc,spec[0])
			if visual:
				residents.append(npc)
				parent.register_resident(npc,visual,spec[0],2.5)
				_label(npc,spec[2],2.5,35)
			else: npc.queue_free()
	if sanctuary:
		imported_worlds.append(sanctuary)
		_paint_route(PackedVector2Array([Vector2(720,144),Vector2(730,164),Vector2(730,185)]),2.5)
		_sign(Vector2(730,181),"Santuário dos Portais  ↑")
	data.update_maps()

func _wall(town:Node3D,p:Vector2,size:Vector3):
	var m:=MeshInstance3D.new()
	var box:=BoxMesh.new()
	box.size=size
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color("66675f")
	mat.roughness=0.95
	var tex=load("res://terrain mat/ground text/rock-packed_albedo_height.png")
	if tex: mat.albedo_texture=tex;mat.uv1_scale=Vector3(4,4,4);mat.uv1_triplanar=true
	box.material=mat
	m.mesh=box
	town.add_child(m)
	m.position=_ground(p)+Vector3.UP*size.y*0.5
	Collision.box(m,size,Vector3.ZERO,2)
	# Low battlements on the top, same textured stone.
	var length:=maxf(size.x,size.z)
	for i in range(floori(length/3.0)):
		var cap:=MeshInstance3D.new()
		var c:=BoxMesh.new()
		c.size=Vector3(1.4,0.7,1.4);c.material=mat;cap.mesh=c
		m.add_child(cap)
		var t:float=-length*0.5+1.5+3.0*i
		cap.position=Vector3(t if size.x>size.z else 0,size.y/2+0.35,t if size.z>size.x else 0)

func _scenery():
	var rng:=RandomNumberGenerator.new()
	rng.seed=602
	for i in range(180):
		var p:=Vector2(rng.randf_range(285,748),rng.randf_range(10,245))
		if _distance_to_route(p,highway)<10.0: continue
		if p.distance_to(CITY_A)<50 or p.distance_to(StoneCity.CENTER)<62 or p.distance_to(CITY_B)<50 or p.distance_to(NewWorld.CITY)<43 or p.distance_to(NewWorld.SANCTUARY)<34: continue
		var id:="Pine_%d.gltf"%rng.randi_range(1,5) if p.x>435 and p.x<565 else "CommonTree_%d.gltf"%rng.randi_range(1,5)
		Assets.spawn(parent,"nature",id,_ground(p),rng.randf_range(4.0,8.5),rng.randf_range(0,TAU))
	for i in range(55):
		var p:=Vector2(rng.randf_range(435,570),rng.randf_range(12,245))
		if _distance_to_route(p,highway)<9.0: continue
		Assets.spawn(parent,"nature","Rock_Medium_%d.gltf"%rng.randi_range(1,3),_ground(p),rng.randf_range(0.8,2.5),rng.randf_range(0,TAU))

func _sign(p:Vector2,text:String):
	var sign_node:=Node3D.new()
	parent.add_child(sign_node)
	sign_node.position=_ground(p)
	_label(sign_node,text,2.6,60)

func _label(node:Node3D,text:String,h:float,font:int):
	var l:=Label3D.new()
	l.text=text
	l.position.y=h
	l.font_size=font
	l.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	l.modulate=Color("f2dcb0")
	node.add_child(l)

func _spawn_encounters():
	var rng:=RandomNumberGenerator.new()
	rng.seed=222
	var kinds:=["orc","orc-female","imp","puglin","skeleton-warrior"]
	var count:=0
	for i in range(90):
		if count>=12: break
		var p:=Vector2(rng.randf_range(448,580),rng.randf_range(75,205))
		if _distance_to_route(p,highway)<14 or _distance_to_route(p,highway)>40: continue
		var h:float=forest.height(p.x,p.y)
		if absf(h-forest.height(p.x+2,p.y))>0.7 or absf(h-forest.height(p.x,p.y+2))>0.7: continue
		var a:=Node3D.new()
		parent.add_child(a)
		a.position=_ground(p)
		var kind:String=kinds[count%kinds.size()]
		var visual=parent._new_npc(a,kind)
		if not visual:
			parent.build_sentinel(a)
		_label(a,"Salteador da montanha",2.5,40)
		var l:Label3D=a.get_child(a.get_child_count()-1)
		parent.mobs.append({"node":a,"hp":108,"big":false,"wait":0.6,"label":l,"home":a.position,"stun":0.0,"region":"mountain_pass","kind":kind,"display_name":"Salteador da montanha","level":5,"visual":visual,"action_wait":0.0})
		count+=1
