extends "res://scripts/characters/npc_model.gd"
## Corpo dos chefes: pecas esculpidas uma a uma, presas em juntas proprias.
## Responde aos mesmos pedidos de NPCVisual (setup, play_clip, animation_player).
## As juntas do lado esquerdo sao medidas no modelo; o direito e espelhado, a nao
## ser que exista uma peca propria (por exemplo o sino do Guardiao).
const DIR:="res://assets/bosses/"
const PARENT:={"torso":"pelve","cabeca":"torso","braco":"torso","antebraco":"braco","mao":"antebraco","coxa":"pelve","canela":"coxa","pe":"canela"}
const PAIRED:=["braco","antebraco","mao","coxa","canela","pe"]
## peso: 1 comum, 2 colossal (passos lentos); mao_e/mao_d: pecas de cada mao
const KITS:={
	"guardiao":{"peso":1.5,"mao_e":"garra","mao_d":"martelo"},
	"tharok":{"peso":2.0,"mao_e":"mao","mao_d":"mao","folhas":{
		"torso":[[0.21,1.87,-0.32,0.13],[-0.20,1.96,-0.35,0.15],[0.38,1.63,-0.22,0.10],[-0.41,1.66,-0.24,0.11],[0.0,1.95,-0.36,0.10],[0.16,1.72,-0.14,0.08],[-0.17,1.78,-0.16,0.08],[0.32,1.52,0.06,0.06]],
		"cabeca":[[0.345,2.06,0.10,0.06],[-0.345,2.06,0.10,0.06],[0.48,1.95,0.145,0.06],[-0.48,1.95,0.145,0.06],[0.215,1.98,0.215,0.05],[-0.215,1.98,0.215,0.05],[0.46,2.06,0.035,0.05],[-0.46,2.06,0.035,0.05]],
		"braco":[[0.52,1.67,-0.06,0.10],[0.62,1.59,0.06,0.08],[0.42,1.67,0.07,0.07],[0.68,1.79,-0.17,0.06],[0.84,1.66,-0.05,0.06]],
		"pelve":[[0.20,0.89,0.17,0.06],[-0.19,0.89,0.18,0.06],[0.26,0.89,-0.06,0.06],[-0.26,0.89,-0.05,0.06]]}},
	"kaelvar":{"peso":1.0,"mao_e":"mao","mao_d":"mao_espada","capa":true}
}
var kit:=""
var rest:={}
var pivots:={}
var built:={}

static func exists(id:String)->bool:return KITS.has(id) and FileAccess.file_exists(DIR+id+"/juntas.json")

func setup(id:String)->bool:
	if not exists(id):return false
	kit=id;source_path=DIR+id
	var spots:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(DIR+id+"/juntas.json"))
	model=Node3D.new();model.name="Corpo";add_child(model)
	for joint in ["pelve","torso","cabeca"]:_joint(joint,joint,spots[joint],1.0)
	for joint in PAIRED:
		for side in [["_e",1.0],["_d",-1.0]]:_joint(joint+side[0],joint,spots[joint],side[1])
	animation_player=AnimationPlayer.new();animation_player.name="NPCAnimations";model.add_child(animation_player);animation_player.root_node=NodePath("..")
	library=AnimationLibrary.new();animation_player.add_animation_library(&"corvino",library);_dress()
	return play_clip("Idle",0.0)

func _joint(key:String,joint:String,at:Array,side:float)->void:
	var p:=Vector3(at[0]*side,at[1],at[2]);rest[key]=p
	var up:String=PARENT.get(joint,"");if up in PAIRED:up+=key.right(2)
	var node:=Node3D.new();node.name=key
	if up=="":model.add_child(node);node.position=p
	else:pivots[up].add_child(node);node.position=p-rest[up]
	pivots[key]=node
	var piece:=joint
	if joint=="mao":piece=KITS[kit]["mao"+key.right(2)]
	var own:=piece if piece==joint or FileAccess.file_exists(DIR+kit+"/"+piece+".glb.import") or ResourceLoader.exists(DIR+kit+"/"+piece+".glb") else joint
	var scene:=load(DIR+kit+"/"+own+".glb") as PackedScene if ResourceLoader.exists(DIR+kit+"/"+own+".glb") else null
	if not scene:return
	var shape:=scene.instantiate() as Node3D;node.add_child(shape)
	# As pecas foram esculpidas no lugar: volta a origem para dentro da junta.
	shape.position=Vector3(0,0,0)-p
	if side<0.0:
		for part in shape.find_children("*","MeshInstance3D",true,false):part.mesh=mirrored(part.mesh)
	var tufts:Array=KITS[kit].get("folhas",{}).get(joint,[])
	if not tufts.is_empty():node.add_child(_leaves(tufts,side,p))

## Espelha a malha de verdade (pontos, luz e faces), em vez de usar escala
## negativa, que inverte o relevo da textura.
static var twins:={}
static func mirrored(mesh:Mesh)->ArrayMesh:
	if twins.has(mesh):return twins[mesh]
	var out:=ArrayMesh.new()
	for s in mesh.get_surface_count():
		var a:=mesh.surface_get_arrays(s);var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var n:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
		for i in v.size():v[i].x=-v[i].x;n[i].x=-n[i].x
		a[Mesh.ARRAY_VERTEX]=v;a[Mesh.ARRAY_NORMAL]=n
		if a[Mesh.ARRAY_TANGENT]!=null:
			var t:PackedFloat32Array=a[Mesh.ARRAY_TANGENT]
			for i in range(0,t.size(),4):t[i]=-t[i];t[i+3]=-t[i+3]
			a[Mesh.ARRAY_TANGENT]=t
		var index:PackedInt32Array=a[Mesh.ARRAY_INDEX]
		for i in range(0,index.size(),3):var keep:=index[i+1];index[i+1]=index[i+2];index[i+2]=keep
		a[Mesh.ARRAY_INDEX]=index;out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a);out.surface_set_material(s,mesh.surface_get_material(s))
	twins[mesh]=out;return out

func _leaves(tufts:Array,side:float,origin:Vector3)->MultiMeshInstance3D:
	var card:=ArrayMesh.new();var a:=[];a.resize(Mesh.ARRAY_MAX);a[Mesh.ARRAY_VERTEX]=PackedVector3Array([Vector3(-0.5,0,0),Vector3(0.5,0,0),Vector3(-0.5,0.5,0),Vector3(0.5,0.5,0),Vector3(-0.5,1,0),Vector3(0.5,1,0)]);a[Mesh.ARRAY_NORMAL]=PackedVector3Array([Vector3.BACK,Vector3.BACK,Vector3.BACK,Vector3.BACK,Vector3.BACK,Vector3.BACK]);a[Mesh.ARRAY_TEX_UV]=PackedVector2Array([Vector2(0,0),Vector2(1,0),Vector2(0,0.5),Vector2(1,0.5),Vector2(0,1),Vector2(1,1)]);a[Mesh.ARRAY_INDEX]=PackedInt32Array([0,2,1,1,2,3,2,4,3,3,4,5]);card.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	var rng:=RandomNumberGenerator.new();rng.seed=7;var many:=MultiMesh.new();many.transform_format=MultiMesh.TRANSFORM_3D;many.mesh=card;var per:=34;many.instance_count=tufts.size()*per;var n:=0
	for t in tufts:
		for i in per:
			var d:=Vector3(rng.randfn(),absf(rng.randfn())*0.8+0.05,rng.randfn()).normalized();var at:=Vector3(t[0]*side,t[1],t[2])-origin+d*float(t[3])*rng.randf_range(0.1,0.75);var up:=(d+Vector3(0,rng.randf_range(-0.5,0.25),0)).normalized();var right:=up.cross(Vector3(rng.randfn(),rng.randfn(),rng.randfn())).normalized();var size:=float(t[3])*rng.randf_range(0.45,0.75)
			many.set_instance_transform(n,Transform3D(Basis(right*size*0.55,up*size,right.cross(up)*size*0.55),at));n+=1
	var node:=MultiMeshInstance3D.new();node.name="Folhas";node.multimesh=many;var m:=ShaderMaterial.new();m.shader=preload("res://scripts/bosses/boss_leaves.gdshader");node.material_override=m;return node

## Capa de pano em cima das pecas rigidas.
func _dress()->void:
	if not KITS[kit].get("capa",false):return
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);var cols:=18;var rows:=22;var top:Vector3=rest.torso
	for j in rows+1:
		for i in cols+1:
			var u:=float(i)/cols;var v:=float(j)/rows;var x:=u*2.0-1.0;var wide:=lerpf(0.215,0.40,pow(v,0.7));var fold:=0.018*cos(x*19.0)*smoothstep(0.0,0.3,v)
			st.set_uv(Vector2(u,v));st.set_normal(Vector3(x*0.5,0.1,-1.0).normalized());st.add_vertex(Vector3(x*wide,lerpf(1.575-0.02*x*x,0.06,v),-0.155-0.13*smoothstep(0.0,0.9,v)+0.085*x*x*(1.0-0.5*v)+fold)-top)
	for j in rows:
		for i in cols:
			var a:=j*(cols+1)+i
			for k in [a,a+1,a+cols+1,a+1,a+cols+2,a+cols+1]:st.add_index(k)
	var cape:=MeshInstance3D.new();cape.name="Capa";cape.mesh=st.commit();var m:=ShaderMaterial.new();m.shader=preload("res://scripts/bosses/boss_cape.gdshader");cape.material_override=m;cape.custom_aabb=AABB(Vector3(-1,-2,-1),Vector3(2,3,2));pivots.torso.add_child(cape)

# ------------------------------------------------------------- animacao
## Poses em graus por junta: [x, y, z]. "pelve_y" desce ou sobe o corpo.
static func _mix(a:Dictionary,b:Dictionary)->Dictionary:
	var out:=a.duplicate();out.merge(b,true);return out
const STAND:={"pelve":[0,0,0],"torso":[2,0,0],"cabeca":[0,0,0],"braco_e":[6,0,7],"braco_d":[6,0,-7],"antebraco_e":[-22,0,0],"antebraco_d":[-22,0,0],"mao_e":[0,0,0],"mao_d":[0,0,0],"coxa_e":[-7,0,3],"coxa_d":[-7,0,-3],"canela_e":[13,0,0],"canela_d":[13,0,0],"pe_e":[-6,0,-3],"pe_d":[-6,0,3]}

func _table(name:String)->Dictionary:
	var w:float=KITS[kit].peso;var blade:bool=KITS[kit].mao_d=="mao_espada";var guard:={"torso":[9,-10,0],"cabeca":[-6,10,0],"braco_e":[-24,0,16],"braco_d":[-18,0,-16],"antebraco_e":[-62,0,0],"antebraco_d":[-58,0,0],"coxa_e":[-22,0,7],"coxa_d":[4,0,-7],"canela_e":[28,0,0],"canela_d":[22,0,0],"pe_e":[-6,0,-7],"pe_d":[-26,0,7]}
	var tip:=func(pose:Dictionary,angle:float)->Dictionary:return _mix(pose,{"mao_d":[angle,0,0]}) if blade else pose
	guard=tip.call(guard,18.0)
	match name:
		"Idle":return {"len":3.4*sqrt(w),"loop":true,"keys":[[0.0,{}],[0.5,{"torso":[4,0,0],"cabeca":[3,7,0],"braco_e":[4,0,9],"braco_d":[4,0,-9],"antebraco_e":[-26,0,0],"antebraco_d":[-26,0,0]}],[1.0,{}]]}
		"CombatIdle":return {"len":1.5*sqrt(w),"loop":true,"keys":[[0.0,guard],[0.5,_mix(guard,{"torso":[13,-8,0],"braco_e":[-20,0,19],"braco_d":[-14,0,-19]})],[1.0,guard]]}
		"Walk","Run","Backpedal":
			var run:=name=="Run";var big:=1.35 if run else 1.0;var keys:Array=[]
			for i in 9:
				var t:=i/8.0;var a:=TAU*t;var s:=sin(a);var c:=cos(a);var lean:=(12.0 if run else 4.0)
				# Perna que avanca dobra o joelho; a que apoia fica firme.
				keys.append([t,{"pelve":[0,5*s*big,2.5*c],"torso":[lean,-9*s*big,-2.5*c],"cabeca":[-lean*0.6,5*s,0],"coxa_e":[-4-25*s*big,0,2],"coxa_d":[-4+25*s*big,0,-2],"canela_e":[10+38*big*maxf(0.0,c),0,0],"canela_d":[10+38*big*maxf(0.0,-c),0,0],"pe_e":[-4+10*s-10*maxf(0.0,c),0,-2],"pe_d":[-4-10*s-10*maxf(0.0,-c),0,2],"braco_e":[24*s*big,0,9],"braco_d":[-24*s*big,0,-9],"antebraco_e":[-28-10*s,0,0],"antebraco_d":[-28+10*s,0,0]}])
			if name=="Backpedal":keys.reverse();for i in keys.size():keys[i][0]=i/8.0
			return {"len":(0.92 if run else 1.35)*pow(w,0.7),"loop":true,"keys":keys}
		"Attack_Punch":
			var up:={"torso":[-8,-34,0],"cabeca":[2,24,0],"braco_d":[-150,0,-24],"antebraco_d":[-58,0,0],"braco_e":[-30,0,24],"antebraco_e":[-50,0,0],"coxa_e":[-20,0,5],"coxa_d":[8,0,-5],"canela_e":[24,0,0],"canela_d":[18,0,0],"pe_e":[-4,0,-5],"pe_d":[-26,0,5]}
			var hit:={"torso":[34,24,0],"cabeca":[-14,-12,0],"braco_d":[-52,0,-4],"antebraco_d":[-12,0,0],"braco_e":[26,0,24],"antebraco_e":[-34,0,0],"coxa_e":[-46,0,6],"coxa_d":[18,0,-6],"canela_e":[52,0,0],"canela_d":[26,0,0],"pe_e":[-6,0,-6],"pe_d":[-44,0,6]}
			return {"len":1.05*sqrt(w),"keys":[[0.0,guard],[0.24,tip.call(up,96.0)],[0.40,tip.call(hit,52.0)],[0.56,tip.call(hit,52.0)],[1.0,guard]],"strike":0.40}
		"Slam","Cast_Spell":
			var lift:={"torso":[-16,0,0],"cabeca":[-10,0,0],"braco_e":[-158,0,18],"braco_d":[-158,0,-18],"antebraco_e":[-34,0,0],"antebraco_d":[-34,0,0],"coxa_e":[-4,0,6],"coxa_d":[-4,0,-6],"canela_e":[6,0,0],"canela_d":[6,0,0],"pe_e":[-2,0,-6],"pe_d":[-2,0,6]}
			var down:={"torso":[44,0,0],"cabeca":[-18,0,0],"braco_e":[-58,0,8],"braco_d":[-58,0,-8],"antebraco_e":[-8,0,0],"antebraco_d":[-8,0,0],"coxa_e":[-64,0,12],"coxa_d":[-64,0,-12],"canela_e":[92,0,0],"canela_d":[92,0,0],"pe_e":[-28,0,-12],"pe_d":[-28,0,12]}
			return {"len":2.5,"keys":[[0.0,guard],[0.22,tip.call(lift,112.0)],[0.56,tip.call(_mix(lift,{"torso":[-20,0,0]}),112.0)],[0.64,tip.call(down,78.0)],[0.80,tip.call(down,78.0)],[1.0,guard]],"strike":0.64}
		"Hit_React":return {"len":0.5,"keys":[[0.0,guard],[0.25,_mix(guard,{"torso":[-7,12,3],"cabeca":[-12,-8,4]})],[1.0,guard]]}
		"Death":
			var knees:={"torso":[26,8,0],"cabeca":[30,0,0],"braco_e":[10,0,14],"braco_d":[10,0,-14],"antebraco_e":[-14,0,0],"antebraco_d":[-14,0,0],"coxa_e":[-38,0,8],"coxa_d":[-20,0,-8],"canela_e":[118,0,0],"canela_d":[108,0,0],"pe_e":[-30,0,0],"pe_d":[-30,0,0]}
			var fall:=_mix(knees,{"torso":[52,10,6],"cabeca":[34,0,12],"braco_e":[-40,0,26],"braco_d":[-36,0,-22],"antebraco_e":[-20,0,0],"antebraco_d":[-12,0,0],"coxa_e":[-58,0,12],"canela_e":[132,0,0],"coxa_d":[-50,0,-12],"canela_d":[128,0,0]})
			return {"len":2.6*sqrt(w),"keys":[[0.0,guard],[0.14,_mix(guard,{"torso":[-14,16,4],"cabeca":[-20,0,8]})],[0.45,knees],[0.58,_mix(knees,{"torso":[20,6,0]})],[0.86,fall],[1.0,fall]]}
	return {}

## Instante do golpe em segundos, para o dano sair junto com o movimento.
func strike_time(name:String)->float:
	var t:=_table(name);return float(t.get("strike",0.4))*float(t.get("len",1.0))

func play_clip(name:String,blend:=0.15,restart:=false)->bool:
	if not is_instance_valid(animation_player):return false
	if current==name and animation_player.is_playing() and not restart:return true
	if not library.has_animation(name):
		var key:=source_path+"|"+name;var clip:Animation=clip_cache.get(key)
		if not clip:
			var t:=_table(name);if t.is_empty():return false
			clip=_author(t);clip_cache[key]=clip
		library.add_animation(name,clip)
	if restart:animation_player.stop()
	animation_player.play("corvino/"+name,blend);current=name;return true

static func _turn(v:Array)->Quaternion:return Quaternion.from_euler(Vector3(deg_to_rad(v[0]),deg_to_rad(v[1]),deg_to_rad(v[2])))

func _author(t:Dictionary)->Animation:
	var out:=Animation.new();out.length=t.len;out.loop_mode=Animation.LOOP_LINEAR if t.get("loop",false) else Animation.LOOP_NONE;out.step=1.0/30.0
	var tracks:={}
	for joint in STAND:
		var i:=out.add_track(Animation.TYPE_ROTATION_3D);out.track_set_path(i,NodePath(String(model.get_path_to(pivots[joint]))));tracks[joint]=i
	var drop:=out.add_track(Animation.TYPE_POSITION_3D);out.track_set_path(drop,NodePath("pelve"));var n:=maxi(2,ceili(t.len*30.0))
	for f in n+1:
		var at:=float(f)/n;var pose:={}
		for joint in STAND:pose[joint]=_sample(t.keys,joint,at);out.rotation_track_insert_key(tracks[joint],at*t.len,pose[joint])
		# O pe mais baixo fica sempre no chao: a pelve acompanha.
		out.position_track_insert_key(drop,at*t.len,rest.pelve-Vector3.UP*_lowest(pose))
	return out

func _sample(keys:Array,joint:String,at:float)->Quaternion:
	for i in keys.size()-1:
		if at<=keys[i+1][0] or i==keys.size()-2:
			var span:float=keys[i+1][0]-keys[i][0];var u:=clampf((at-keys[i][0])/maxf(span,0.0001),0.0,1.0);u=u*u*(3.0-2.0*u)
			return _turn(keys[i][1].get(joint,STAND[joint])).slerp(_turn(keys[i+1][1].get(joint,STAND[joint])),u)
	return _turn(STAND[joint])

func _lowest(pose:Dictionary)->float:
	var low:=INF
	for side in ["_e","_d"]:
		var at:=Transform3D(Basis(pose.pelve),rest.pelve)
		var hip:=at*Transform3D(Basis(pose["coxa"+side]),rest["coxa"+side]-rest.pelve);var knee:=hip*Transform3D(Basis(pose["canela"+side]),rest["canela"+side]-rest["coxa"+side]);var foot:=knee*Transform3D(Basis(pose["pe"+side]),rest["pe"+side]-rest["canela"+side])
		var sole:float=rest["pe"+side].y
		for z in [-0.14,0.0,0.24]:low=minf(low,(foot*Vector3(0,-sole,z)).y)
		low=minf(low,knee.origin.y-0.09)
	return low

## Ponto do chao debaixo do pe que acabou de pisar.
func foot_position(half:int)->Vector3:
	var side:="_e" if half==0 else "_d";return (pivots["pe"+side] as Node3D).global_position if pivots.has("pe"+side) else global_position
