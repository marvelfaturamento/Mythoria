extends RefCounted
## Aparencia escolhida pelo jogador: olhos, cabelo, barba, pele, pintura e corpo.
## Nada aqui altera os modelos: tudo e feito numa copia da malha e da textura.
## Roda depois de CharacterModel.setup() e antes de vestir o equipamento, para
## armaduras, mantos e capas medirem o corpo ja com a nova forma.
const Shared:=preload("res://scripts/characters/shared_animations.gd")
const Hair:=preload("res://scripts/characters/hair_styles.gd")
const DIR:="res://assets/characters/aparencia/"
const SKIN:=preload("res://scripts/characters/appearance_skin.gdshader")
const RELIEF:=preload("res://scripts/characters/appearance_relief.gdshader")
const EYE:=preload("res://scripts/characters/appearance_eye.gdshader")
const LOCK:=preload("res://scripts/characters/appearance_hair.gdshader")
const SHAPES:=[&"Musculos",&"Porte"]
const KEYS:=["cabelo","cor_cabelo","barba","olhos","pele","marca","cor_marca","musculos","porte"]
const HAIR_COLORS:=[["Original",""],["Preto","17130f"],["Castanho","4a2a17"],["Ruivo","8e3413"],["Loiro","c69a55"],["Platinado","d9d3c6"],["Prata","8f99a6"],["Vinho","5b1322"],["Azul","244f8f"],["Violeta","57348c"],["Verde","2f5f3a"]]
const EYES:=[["Original",""],["Azul","3f8fe0"],["Verde","49a85a"],["Âmbar","e0902c"],["Castanho","7a4a25"],["Cinza","93a3b0"],["Violeta","9b55e6"],["Vermelho","d8322a"],["Gelo brilhante","7fd8ff"],["Fogo brilhante","ff7a22"],["Abismo brilhante","b04dff"],["Ouro brilhante","ffd24a"]]
const MARKS:=["Sem marca","Faixa de guerra","Garras","Runas"]
const MARK_COLORS:=[["Vermelho","8d1a14"],["Branco","ddd6c6"],["Preto","15120f"],["Azul","1f5fae"],["Ouro","d9a63a"],["Verde","3fae5a"],["Violeta","8b45d6"]]
const SKINS:={"humano":["e3b99c","d9a27c","b9794f","8a5433","5d3722"],"orc":["6f8a3a","4f7040","8a8f5a","7a6a50","9a4a36","57606a"],"velyriano":["8f9fd6","6f7fd0","a58fd0","7fb6c9","c48f9f","5a6488"],
	"elfa_noturna":["b583c4","8f86d0","6f9bc0","c99ab0","7f6aa6","d3c2cf"],"corvo":["2a2c36","5a5f68","3b2f4a","4a3a30","a9a8a4","243a55"],"minotauro":["8a5634","5b3a26","3a2c26","b58a5f","8f8a84","b9ac98"],"kitsune":["d9772e","b6462c","c9bba8","7d7f8a","2f2b33","5f86b8"],
	"anao":["e0b090","c98a66","a8704c","7d4e33","59382a","c9a79a"],"vampiro":["d8cfd0","c4b6bf","b9c0c9","a79a9c","8d7f8e","cdb8a6"],"atlante":["3f9c93","3a7fa8","5fae7a","6f8fc4","8a79b8","2f5f6e"],"elfo_claro":["ecc7a8","d9a27c","b9794f","8a5433","c9b2a0","a9866a"],
	"golem":["8d8f92","6b5e52","9a7a5a","4a4f58","7a8a78","b9a98c"],"driade":["9a7a4c","6f5a3a","7a8a4a","b59a6a","5a4a42","8a6a5a"],"lupareo":["6f6a66","3a383a","9a8f82","7a5a40","c9c4bc","5a6474"],"felino":["c98f4a","8a5a30","d8c6a0","3a342f","b9a48a","8f8f96"],"dragonide":["b5562a","8a2a22","3a6a4a","3f5f8f","4a4450","c9a04a"]}
const FUR:=["corvo","minotauro","kitsune","lupareo","felino","dragonide"]
## Quanto cada parte engrossa: [musculos, porte] em volta do proprio osso.
const GROWTH:={"UpperArm":[0.38,0.16],"LowerArm":[0.28,0.10],"Shoulder":[0.16,0.06],"Neck":[0.18,0.07],"UpperLeg":[0.22,0.19],"LowerLeg":[0.17,0.08]}
const TRUNK:={"UpperChest":[0.13,0.20,0.09,0.12],"Chest":[0.09,0.14,0.13,0.18],"Spine":[-0.02,0.01,0.21,0.26],"Hips":[0.01,0.02,0.14,0.14]}
static var database:Dictionary={}
static var cuts:Dictionary={}

static func key_of(race:String,sex:String)->String:return race+"_"+sex

static func info(key:String)->Dictionary:
	if database.is_empty():
		var file:=FileAccess.open(DIR+"aparencia.json",FileAccess.READ)
		if file:database=JSON.parse_string(file.get_as_text())
	return database.get(key,{})

static func ready_for(model:Node3D)->bool:
	return model.model_mesh!=null and (model.uses_custom_art or model.uses_marrow or model.uses_fox) and not info(key_of(model.race_key,model.sex_key)).is_empty()

static func hair_options(key:String)->Array:
	if info(key).get("arte",false):return ["Original"] # cabelo esculpido junto com o corpo: muda so de cor
	var race:=key.get_slice("_",0)
	if race=="corvo":return ["Original","Moicano"]
	if race=="kitsune":return ["Original","Moicano","Rabo alto"]
	return Hair.STYLES
static func can_dye(key:String)->bool:return hair_options(key).size()>1 or not info(key).get("hair",[]).is_empty()
static func beard_options(key:String)->Array:return Hair.BEARDS if info(key).has("jaw") else []
static func has_beard(key:String)->bool:return not beard_options(key).is_empty()
static func skins(race:String)->Array:return SKINS.get(race,[])

static func blank()->Dictionary:return {"cabelo":"Original","cor_cabelo":0,"barba":"Sem barba","olhos":0,"pele":0,"marca":0,"cor_marca":0,"musculos":0.0,"porte":0.0}

static func read(file:ConfigFile,key:String)->Dictionary:
	var out:=blank()
	for k in KEYS:
		var v:Variant=file.get_value("aparencia",key+"_"+k,out[k])
		if typeof(v)==typeof(out[k]) or (v is int and out[k] is float):out[k]=v
	return out
static func write(file:ConfigFile,key:String,look:Dictionary)->void:
	for k in KEYS:file.set_value("aparencia",key+"_"+k,look[k])

static func apply(model:Node3D,look:Dictionary)->void:
	if not ready_for(model):return
	var full:=blank();full.merge(look,true);model.look=full
	shape(model);hair(model);eyes(model);body(model);tint(model)

# ---------------------------------------------------------------- corpo
static func _joints(model:Node3D)->Dictionary:
	var out:={};var skin:Skin=model.model_mesh.skin;var rig:Skeleton3D=model.skeleton
	for i in skin.get_bind_count():
		var b:=skin.get_bind_bone(i);if b<0:b=rig.find_bone(String(skin.get_bind_name(i)))
		if b>=0:out[i]=[Shared.source_bone(rig.get_bone_name(b),rig),skin.get_bind_pose(i).affine_inverse().origin]
	return out

static func body(model:Node3D,force:=false)->void:
	var actor:MeshInstance3D=model.model_mesh;var look:Dictionary=model.look
	var wanted:=force or absf(look.musculos)>0.001 or absf(look.porte)>0.001
	if actor.find_blend_shape_by_name(SHAPES[0])<0:
		if not wanted:return
		_grow(model)
	for i in 2:
		var at:=actor.find_blend_shape_by_name(SHAPES[i])
		if at>=0:actor.set_blend_shape_value(at,clampf(float(look[["musculos","porte"][i]]),-0.6,1.0))

static func _grow(model:Node3D)->void:
	var actor:MeshInstance3D=model.model_mesh;var source:=actor.mesh as ArrayMesh;var joints:=_joints(model);var at:={}
	for i in joints:at[joints[i][0]]=joints[i][1]
	# Para cada osso: eixo, e quanto cresce ao longo dele.
	var limb:={};var trunk:={}
	for i in joints:
		var name:String=joints[i][0];var part:=name.trim_prefix("Left").trim_prefix("Right");var side:=name.trim_suffix(part)
		if GROWTH.has(part):
			var next:String=side+{"UpperArm":"LowerArm","LowerArm":"Hand","Shoulder":"UpperArm","UpperLeg":"LowerLeg","LowerLeg":"Foot"}.get(part,"") if part!="Neck" else "Head"
			if at.has(next):limb[i]=[joints[i][1],(at[next]-joints[i][1]),GROWTH[part],part]
		elif TRUNK.has(part):trunk[i]=[TRUNK[part],part]
	var axis_a:Vector3=at.get("Hips",Vector3.UP);var axis_b:Vector3=at.get("Neck",axis_a+Vector3.UP*0.5)
	var out:=ArrayMesh.new();out.blend_shape_mode=source.blend_shape_mode if source.get_blend_shape_count()>0 else Mesh.BLEND_SHAPE_MODE_NORMALIZED
	for i in source.get_blend_shape_count():out.add_blend_shape(source.get_blend_shape_name(i))
	for n in SHAPES:out.add_blend_shape(n)
	var absolute:=out.blend_shape_mode==Mesh.BLEND_SHAPE_MODE_NORMALIZED
	for s in source.get_surface_count():
		var a:=source.surface_get_arrays(s);var shapes:Array=source.surface_get_blend_shape_arrays(s);var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
		var joint:PackedInt32Array=a[Mesh.ARRAY_BONES];var weight:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS];var stride:=joint.size()/v.size()
		var grown:=[v.duplicate(),v.duplicate()]
		if not absolute:grown[0].fill(Vector3.ZERO);grown[1].fill(Vector3.ZERO)
		var one:PackedVector3Array=grown[0];var two:PackedVector3Array=grown[1]
		for i in v.size():
			var p:=v[i];var d0:=Vector3.ZERO;var d1:=Vector3.ZERO
			for k in stride:
				var w:=weight[i*stride+k];if w<0.004:continue
				var b:=joint[i*stride+k]
				if limb.has(b):
					var l:Array=limb[b];var axis:Vector3=l[1];var t:=clampf((p-l[0]).dot(axis)/axis.length_squared(),0.0,1.0);var r:Vector3=p-l[0]-axis*t;var g:Array=l[2];var bell:=1.0
					match l[3]:
						"UpperArm":bell=0.45+0.75*sin(PI*clampf(t*0.92+0.10,0.0,1.0))
						"LowerArm":bell=1.15*(1.0-smoothstep(0.35,1.0,t))+0.10
						"UpperLeg":bell=0.35+0.75*sin(PI*clampf(t*0.9+0.12,0.0,1.0))
						"LowerLeg":bell=1.1*sin(PI*clampf(pow(t,0.65),0.0,1.0))+0.05
					d0+=r*(g[0]*bell*w);d1+=r*(g[1]*lerpf(1.0,bell,0.5)*w)
				elif trunk.has(b):
					var axis:=axis_b-axis_a;var t:=clampf((p-axis_a).dot(axis)/axis.length_squared(),-0.2,1.0);var r:=p-axis_a-axis*t;r.y=0.0;var g:Array=trunk[b][0]
					d0+=Vector3(r.x*g[0],0,r.z*g[1])*w;d1+=Vector3(r.x*g[2],0,r.z*g[3])*w
			one[i]+=d0;two[i]+=d1
		for made in [one,two]:
			var shape:=[];shape.resize(Mesh.ARRAY_MAX);shape[Mesh.ARRAY_VERTEX]=made
			for kind in [Mesh.ARRAY_NORMAL,Mesh.ARRAY_TANGENT]:
				if a[kind]==null:continue
				shape[kind]=a[kind].duplicate()
				if not absolute:shape[kind].fill(Vector3.ZERO if kind==Mesh.ARRAY_NORMAL else 0.0)
			shapes.append(shape)
		out.add_surface_from_arrays(source.surface_get_primitive_type(s),a,shapes,{},source.surface_get_format(s)&Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
		out.surface_set_material(s,source.surface_get_material(s));out.surface_set_name(s,source.surface_get_name(s))
	_swap(actor,out)

static func _swap(actor:MeshInstance3D,mesh:ArrayMesh)->void:
	var values:={}
	for i in actor.get_blend_shape_count():values[actor.mesh.get_blend_shape_name(i)]=actor.get_blend_shape_value(i)
	actor.mesh=mesh
	for n in values:
		var i:=actor.find_blend_shape_by_name(n);if i>=0:actor.set_blend_shape_value(i,values[n])
	dress(actor)

# --------------------------------------------------------- corte do cabelo
## <modelo>_careca.bin: pontos do cabelo original a remover e a pele nova
## (cranio, testa, nuca e ombros) reconstruida por tools/characters/bald.py.
static func _cut_data(key:String)->Dictionary:
	if cuts.has(key):return cuts[key]
	var out:={};var file:=FileAccess.open(DIR+key+"_careca.bin",FileAccess.READ)
	if file:
		var head:Dictionary=JSON.parse_string(file.get_buffer(file.get_32()).get_string_from_utf8());var cells:={};var n:=int(head.verts);var floor_y:=INF
		var cut:=file.get_buffer(int(head.cut)*12).to_float32_array()
		for i in range(0,cut.size(),3):cells[_cell(Vector3(cut[i],cut[i+1],cut[i+2]))]=true;floor_y=minf(floor_y,cut[i+1])
		var edge:=_vectors(file.get_buffer(int(head.rim)*12));var turned:=_vectors(file.get_buffer(int(head.rim)*12));var rim:={}
		for i in edge.size():rim[_cell(edge[i])]=turned[i];floor_y=minf(floor_y,edge[i].y)
		out={"rim":rim,"cells":cells,"floor":floor_y,"bones":head.bones,"v":_vectors(file.get_buffer(n*12)),"n":_vectors(file.get_buffer(n*12))}
		var flat:=file.get_buffer(n*8).to_float32_array();var uv:=PackedVector2Array();uv.resize(n)
		for i in n:uv[i]=Vector2(flat[i*2],flat[i*2+1])
		out["uv"]=uv;out["w"]=file.get_buffer(n*16).to_float32_array();out["j"]=file.get_buffer(n*16).to_int32_array();var tri:=file.get_buffer(int(head.index)*4).to_int32_array()
		for i in range(0,tri.size(),3):var keep:=tri[i+1];tri[i+1]=tri[i+2];tri[i+2]=keep # o Godot usa o sentido horario
		out["i"]=tri
	cuts[key]=out;return out
static func _vectors(bytes:PackedByteArray)->PackedVector3Array:
	var f:=bytes.to_float32_array();var out:=PackedVector3Array();out.resize(f.size()/3)
	for i in out.size():out[i]=Vector3(f[i*3],f[i*3+1],f[i*3+2])
	return out
static func _cell(p:Vector3)->Vector3i:return Vector3i((p*4000.0).round())
## Valor guardado para este ponto (ou null).
static func _at(cells:Dictionary,p:Vector3)->Variant:
	var c:=_cell(p);var hit:Variant=cells.get(c)
	if hit!=null:return hit
	# A importacao arredonda as posicoes: confere as celulas vizinhas.
	for x in [-1,0,1]:
		for y in [-1,0,1]:
			for z in [-1,0,1]:
				hit=cells.get(c+Vector3i(x,y,z));if hit!=null:return hit
	return null

## Troca o cabelo original pela cabeca careca (ou devolve a malha original).
static func shape(model:Node3D)->void:
	var actor:MeshInstance3D=model.model_mesh;var key:=key_of(model.race_key,model.sex_key)
	var bald:bool=model.look.cabelo!="Original" and not info(key).scalp.is_empty() and not _cut_data(key).is_empty()
	if bald==bool(actor.get_meta("cabelo_cortado",false)):return
	actor.set_meta("cabelo_cortado",bald)
	if not actor.has_meta("malha_original"):actor.set_meta("malha_original",actor.mesh)
	var source:=actor.get_meta("malha_original") as ArrayMesh
	if not bald:_swap(actor,source);return
	if actor.has_meta("malha_cortada"):_swap(actor,actor.get_meta("malha_cortada"));return
	var data:=_cut_data(key);var cells:Dictionary=data.cells;var out:=ArrayMesh.new();out.blend_shape_mode=source.blend_shape_mode
	for i in source.get_blend_shape_count():out.add_blend_shape(source.get_blend_shape_name(i))
	for s in source.get_surface_count():
		var a:=source.surface_get_arrays(s);var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var gone:=PackedByteArray();gone.resize(v.size())
		var n:PackedVector3Array=a[Mesh.ARRAY_NORMAL];var shapes:Array=source.surface_get_blend_shape_arrays(s);var lit:Array=[]
		if out.blend_shape_mode==Mesh.BLEND_SHAPE_MODE_NORMALIZED:for shape_arrays in shapes:lit.append(shape_arrays[Mesh.ARRAY_NORMAL])
		for i in v.size():
			if v[i].y<data.floor-0.001:continue
			if _at(cells,v[i])!=null:gone[i]=1;continue
			var light:Variant=_at(data.rim,v[i]);if light==null:continue
			n[i]=light
			for k in lit.size():if lit[k]!=null:lit[k][i]=light
		a[Mesh.ARRAY_NORMAL]=n
		for k in lit.size():shapes[k][Mesh.ARRAY_NORMAL]=lit[k]
		var index:PackedInt32Array=a[Mesh.ARRAY_INDEX];var keep:=PackedInt32Array()
		for i in range(0,index.size()-2,3):
			if gone[index[i]] or gone[index[i+1]] or gone[index[i+2]]:continue
			keep.append(index[i]);keep.append(index[i+1]);keep.append(index[i+2])
		a[Mesh.ARRAY_INDEX]=keep
		out.add_surface_from_arrays(source.surface_get_primitive_type(s),a,shapes,{},source.surface_get_format(s)&Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
		out.surface_set_material(s,source.surface_get_material(s));out.surface_set_name(s,source.surface_get_name(s))
	_add_skin(model,out,source,data,key)
	actor.set_meta("malha_cortada",out);_swap(actor,out)

static func _add_skin(model:Node3D,out:ArrayMesh,source:ArrayMesh,data:Dictionary,key:String)->void:
	var skin:Skin=model.model_mesh.skin;var rig:Skeleton3D=model.skeleton;var binds:={}
	for i in skin.get_bind_count():
		var b:=skin.get_bind_bone(i);binds[String(skin.get_bind_name(i)) if b<0 else rig.get_bone_name(b)]=i
	var map:=PackedInt32Array()
	for name in data.bones:map.append(binds.get(name,binds.get(String(name).replace(":","_"),binds.get(String(name).replace(".","_"),-1))))
	var first:=source.surface_get_arrays(0);var wide:=8 if source.surface_get_format(0)&Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS else 4;var n:int=data.v.size();var bones:=PackedInt32Array();var weights:=PackedFloat32Array();bones.resize(n*wide);weights.resize(n*wide)
	for i in n:
		var sum:=0.0
		for k in 4:
			var b:=map[data.j[i*4+k]];if b<0:continue
			bones[i*wide+k]=b;weights[i*wide+k]=data.w[i*4+k];sum+=data.w[i*4+k]
		for k in 4:weights[i*wide+k]/=maxf(sum,0.0001)
	var a:=[];a.resize(Mesh.ARRAY_MAX);a[Mesh.ARRAY_VERTEX]=data.v;a[Mesh.ARRAY_NORMAL]=data.n;a[Mesh.ARRAY_TEX_UV]=data.uv;a[Mesh.ARRAY_BONES]=bones;a[Mesh.ARRAY_WEIGHTS]=weights;a[Mesh.ARRAY_INDEX]=data.i
	# As formas do corpo precisam do mesmo formato em todas as superficies.
	var tangents:=PackedFloat32Array();tangents.resize(n*4)
	for i in n:
		var t:Vector3=data.n[i].cross(Vector3.UP if absf(data.n[i].y)<0.9 else Vector3.RIGHT).normalized();tangents[i*4]=t.x;tangents[i*4+1]=t.y;tangents[i*4+2]=t.z;tangents[i*4+3]=1.0
	a[Mesh.ARRAY_TANGENT]=tangents
	var absolute:=out.blend_shape_mode==Mesh.BLEND_SHAPE_MODE_NORMALIZED;var shapes:Array=[]
	for i in out.get_blend_shape_count():
		var zero_v:=PackedVector3Array();zero_v.resize(n);var zero_t:=PackedFloat32Array();zero_t.resize(n*4);var made:=[];made.resize(Mesh.ARRAY_MAX)
		made[Mesh.ARRAY_VERTEX]=data.v.duplicate() if absolute else zero_v;made[Mesh.ARRAY_NORMAL]=data.n.duplicate() if absolute else zero_v;made[Mesh.ARRAY_TANGENT]=tangents.duplicate() if absolute else zero_t;shapes.append(made)
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,shapes,{},Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if wide==8 else 0)
	var base:=source.surface_get_material(0) as StandardMaterial3D;var m:=StandardMaterial3D.new();m.albedo_texture=load(DIR+key+"_careca_cor.png");m.roughness=0.62;m.metallic_specular=0.4
	if base:m.albedo_color=base.albedo_color;m.cull_mode=base.cull_mode
	out.surface_set_material(out.get_surface_count()-1,m);out.surface_set_name(out.get_surface_count()-1,"Careca")

# ------------------------------------------------ penteado, barba e olhos
static func _bind(model:Node3D,names:Array)->int:
	var joints:=_joints(model)
	for n in names:
		for i in joints:if joints[i][0]==n:return i
	return -1

static func _node(model:Node3D,name:String)->MeshInstance3D:
	var old:Node=model.skeleton.get_node_or_null(name)
	if old:model.skeleton.remove_child(old);old.queue_free()
	var node:=MeshInstance3D.new();node.name=name;return node

static func _attach(model:Node3D,node:MeshInstance3D,mesh:Mesh)->void:
	node.mesh=mesh;node.skin=model.model_mesh.skin;node.custom_aabb=model.model_mesh.custom_aabb;model.skeleton.add_child(node);node.skeleton=NodePath("..");node.set_meta("aparencia",true)

static func hair_color(model:Node3D)->Color:
	var pick:=clampi(int(model.look.cor_cabelo),0,HAIR_COLORS.size()-1)
	if pick>0:return Color(HAIR_COLORS[pick][1])
	var own:Array=info(key_of(model.race_key,model.sex_key)).get("hair",[])
	if own.is_empty():
		own=info(key_of(model.race_key,model.sex_key)).skin
		if int(model.look.pele)>0:return Color(SKINS[model.race_key][int(model.look.pele)-1])
	return Color(own[0],own[1],own[2])

static func _materials(model:Node3D)->Array:
	var m:=ShaderMaterial.new();m.shader=LOCK;var c:=hair_color(model);m.set_shader_parameter("tint",c);m.set_shader_parameter("feather",1.0 if model.race_key=="corvo" else 0.0)
	var gold:=ShaderMaterial.new();gold.shader=LOCK;gold.set_shader_parameter("tint",Color("c99a45"));gold.set_shader_parameter("metal",1.0);return [m,gold]

static func hair(model:Node3D)->void:
	for name in ["Penteado","Barba"]:_node(model,name).free()
	var key:=key_of(model.race_key,model.sex_key);var data:=info(key);var head:=_bind(model,["Head"]);if head<0:return
	var chest:=_bind(model,["UpperChest","Chest","Spine"]);var materials:=_materials(model)
	var scalp:Array=data.scalp
	if scalp.is_empty():scalp={"corvo":[[0,1.712,-0.012],[0.075,0.086,0.108]],"kitsune":[[-0.0315,1.572,0.160],[0.070,0.086,0.090]]}.get(model.race_key,[])
	if scalp.is_empty():return
	var style:=Hair.new();style.center=Vector3(scalp[0][0],scalp[0][1],scalp[0][2]);style.radii=Vector3(scalp[1][0],scalp[1][1],scalp[1][2])+Vector3.ONE*0.0035;var unit:=(style.radii.x+style.radii.z)*0.5
	style.front={"velyriano":35.0,"orc":30.0}.get(model.race_key,21.0)
	if style.build(model.look.cabelo,model.race_key=="corvo"):
		if model.look.cabelo=="Tranças":_shoulder_braids(model,style,unit)
		if model.look.cabelo in ["Longo","Rabo alto"]:_drape(model,style,unit)
		_finish(model,"Penteado",style,materials,head,chest,style.center.y-unit*0.95,unit*1.1)
	if data.has("jaw"):
		var beard:=Hair.new();var size:=style.radii.x;var top:float={"orc":1.852,"minotauro":1.535}.get(model.race_key,0.0)
		if beard.beard(model.look.barba,data.jaw,size*(0.8 if model.race_key=="minotauro" else 1.0),top,48.0 if model.race_key=="minotauro" else 82.0):_finish(model,"Barba",beard,materials,head,chest,-10.0,1.0)

static func _finish(model:Node3D,name:String,style:RefCounted,materials:Array,head:int,chest:int,turn:float,span:float)->void:
	var bones:=PackedInt32Array();var weights:=PackedFloat32Array()
	for v in style.verts:
		var w:=smoothstep(0.0,span,turn-v.y)*0.85 if chest>=0 else 0.0
		bones.append_array([head,maxi(chest,0),0,0]);weights.append_array([1.0-w,w,0.0,0.0])
	var node:=_node(model,name);_attach(model,node,style.mesh(materials[0],materials[1],bones,weights))

## Duas trancas que caem por cima dos ombros, encostadas no corpo medido.
static func _shoulder_braids(model:Node3D,style:RefCounted,unit:float)->void:
	var near:=PackedVector3Array();var c:Vector3=style.center
	var v:PackedVector3Array=_points(model)
	for i in range(0,v.size(),3):
		if v[i].y<c.y-unit*0.6 and v[i].y>c.y-unit*4.2 and absf(v[i].x-c.x)<unit*2.6:near.append(v[i])
	var ties:Array=[]
	for s in [-1.0,1.0]:
		var path:=Hair.curve([Vector3(0.84*s,-0.10,-0.50),Vector3(0.92*s,-0.72,-0.22),Vector3(0.98*s,-1.35,0.25),Vector3(0.95*s,-2.0,0.65),Vector3(0.88*s,-2.9,0.80)],12)
		for i in path.size():
			var p:Vector3=style.place(path[i]);var t:=float(i)/(path.size()-1)
			if t>0.3:
				# Frente do corpo nesta altura e largura: a tranca passa por fora.
				var front:=-INF
				for q in near:
					if absf(q.y-p.y)<unit*0.22 and absf(q.x-p.x)<unit*0.22:front=maxf(front,q.z)
				if front>-INF:p.z=lerpf(p.z,front+unit*0.17,smoothstep(0.30,0.55,t))
			path[i]=p
		for pass_index in 3:
			for i in range(1,path.size()-1):path[i]=path[i]*0.5+(path[i-1]+path[i+1])*0.25
		style.braid(path,Vector3(s,0,0.6).normalized(),unit*0.20,4.2);ties.append([path[0],path[1]-path[0]]);ties.append([path[path.size()-1],path[path.size()-1]-path[path.size()-2]])
	style.gold_from=style.index.size()
	for t in ties:
		for k in 2:style.ring(t[0]+t[1].normalized()*unit*0.07*k,t[1],unit*0.135,unit*0.040)

static func _points(model:Node3D)->PackedVector3Array:
	var out:=PackedVector3Array();var mesh:=model.model_mesh.mesh as ArrayMesh
	for s in mesh.get_surface_count():
		var a:=mesh.surface_get_arrays(s);var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var used:=PackedByteArray();used.resize(v.size())
		for i in a[Mesh.ARRAY_INDEX]:used[i]=1
		for i in v.size():if used[i]:out.append(v[i])
	return out

## Encosta nas costas as mechas que cairiam para dentro do corpo.
static func _drape(model:Node3D,style:RefCounted,unit:float)->void:
	var v:PackedVector3Array=_points(model);var back:={};var size:=unit*0.28;var top:float=style.center.y-unit*0.75
	for p in v:
		if p.y>top or p.y<top-unit*3.0 or p.z>style.center.z:continue
		var c:=Vector2i((Vector2(p.x,p.y)/size).round());back[c]=minf(back.get(c,INF),p.z)
	for i in style.verts.size():
		var p:Vector3=style.verts[i];if p.y>top or p.z>style.center.z:continue
		var f:=Vector2(p.x,p.y)/size+Vector2(0,0.7);var c:=Vector2i(f.floor());var sum:=0.0;var total:=0.0
		for x in 2:
			for y in 2:
				var q:=c+Vector2i(x,y)
				if back.has(q):var w:=(1.0-absf(f.x-q.x))*(1.0-absf(f.y-q.y));sum+=back[q]*w;total+=w
		if total<0.05:continue
		var limit:=sum/total-unit*0.03;var deep:=p.z-limit
		if deep>-unit*0.16:p.z=limit-unit*0.16*exp(-maxf(0.0,deep+unit*0.16)/(unit*0.5));style.verts[i]=p

static func eyes(model:Node3D)->void:
	var old:=_node(model,"Olhos");var pick:=clampi(int(model.look.olhos),0,EYES.size()-1);var head:=_bind(model,["Head"])
	if pick==0 or head<0:old.free();return
	var data:=info(key_of(model.race_key,model.sex_key));var st:=[];st.resize(Mesh.ARRAY_MAX)
	var v:=PackedVector3Array();var n:=PackedVector3Array();var lid:=PackedVector2Array();var iris:=PackedVector2Array();var bones:=PackedInt32Array();var weights:=PackedFloat32Array();var index:=PackedInt32Array();var cols:int=data.cols;var rows:int=data.rows
	for e in data.eyes:
		var first:=v.size()
		for i in e.v.size():
			v.append(Vector3(e.v[i][0],e.v[i][1],e.v[i][2]));n.append(Vector3(e.n[i][0],e.n[i][1],e.n[i][2]));lid.append(Vector2(e.lid[i][0],e.lid[i][1]));iris.append(Vector2(e.iris[i][0],e.iris[i][1]));bones.append_array([head,0,0,0]);weights.append_array([1.0,0.0,0.0,0.0])
		for j in rows-1:
			for i in cols-1:
				var a:=first+j*cols+i;index.append_array([a,a+cols,a+1,a+1,a+cols,a+cols+1])
	st[Mesh.ARRAY_VERTEX]=v;st[Mesh.ARRAY_NORMAL]=n;st[Mesh.ARRAY_TEX_UV]=lid;st[Mesh.ARRAY_TEX_UV2]=iris;st[Mesh.ARRAY_BONES]=bones;st[Mesh.ARRAY_WEIGHTS]=weights;st[Mesh.ARRAY_INDEX]=index
	var mesh:=ArrayMesh.new();mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,st);var m:=ShaderMaterial.new();m.shader=EYE
	m.set_shader_parameter("iris",Color(EYES[pick][1]));m.set_shader_parameter("glow",1.0 if EYES[pick][0].ends_with("brilhante") else 0.0);m.set_shader_parameter("slit",1.0 if model.race_key=="kitsune" else 0.0)
	if model.race_key=="corvo":m.set_shader_parameter("white",Color("1a1512"))
	mesh.surface_set_material(0,m);_attach(model,old,mesh);old.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# ------------------------------------------------------------------ cores
static func tint(model:Node3D)->void:
	var actor:MeshInstance3D=model.model_mesh;var look:Dictionary=model.look;var data:=info(key_of(model.race_key,model.sex_key))
	model.look_turn+=1;var turn:int=model.look_turn
	var cut:bool=actor.get_meta("cabelo_cortado",false);var dyed:bool=int(look.cor_cabelo)>0 and not data.hair.is_empty()
	if not cut and not dyed and int(look.pele)==0 and int(look.marca)==0:
		if actor.has_meta("pele_pronta"):actor.remove_meta("pele_pronta")
		dress(actor);return
	if DisplayServer.get_name()=="headless" or not model.is_inside_tree():return
	var key:=key_of(model.race_key,model.sex_key);var mesh:=actor.get_meta("malha_cortada" if cut else "malha_original",actor.mesh) as Mesh;var jobs:Array=[[mesh.surface_get_material(0),key]]
	for i in mesh.get_surface_count(): # a cauda e uma superficie a parte e acompanha a cor da pelagem
		var coat:=mesh.surface_get_material(i);if coat and coat.resource_name=="Cauda":jobs.append([coat,"cauda"])
	if cut:jobs.append([mesh.surface_get_material(mesh.get_surface_count()-1),key+"_careca"])
	var tones:=skins(model.race_key);var pick:=clampi(int(look.pele),0,tones.size());var paint:=clampi(int(look.marca),0,3);var ready:Array=[]
	for job in jobs:
		var source:=job[0] as StandardMaterial3D;if not source or not source.albedo_texture:continue
		var mask:=load(DIR+job[1]+"_mascara.png") as Texture2D;var marks:=load(DIR+job[1]+"_marcas.png") as Texture2D
		if not mask or not marks:continue
		var m:=ShaderMaterial.new();m.shader=SKIN;m.set_shader_parameter("art",source.albedo_texture);m.set_shader_parameter("mask",mask);m.set_shader_parameter("marks",marks);m.set_shader_parameter("skin_from",_vec(data.skin))
		if pick>0:m.set_shader_parameter("skin_to",_rgb(Color(tones[pick-1])));m.set_shader_parameter("skin_on",1.0)
		if not data.hair.is_empty():m.set_shader_parameter("hair_from",_vec(data.hair));m.set_shader_parameter("hair_to",_rgb(hair_color(model)));m.set_shader_parameter("hair_on",1.0 if dyed else 0.0)
		m.set_shader_parameter("scalp",0.0 if not cut else (1.0 if look.cabelo=="Careca" else (2.0 if look.cabelo in Hair.SHAVED else 3.0)));m.set_shader_parameter("new_skin",job[1]!=key)
		# Sem o cabelo original, o que a mascara ainda acusa no rosto delas e pele.
		if cut and job[1]==key and model.race_key in ["humano","elfa_noturna"]:m.set_shader_parameter("old_hair",0.0)
		var ink:=Color(MARK_COLORS[clampi(int(look.cor_marca),0,MARK_COLORS.size()-1)][1]);m.set_shader_parameter("mark_color",_rgb(ink));m.set_shader_parameter("mark_channel",Vector3(float(paint==1),float(paint==2),float(paint==3)))
		var painted:=await _render(model,m,source.albedo_texture.get_size());if not is_instance_valid(model) or model.look_turn!=turn or not painted:return
		var made:=source.duplicate() as StandardMaterial3D;made.albedo_texture=painted
		if cut and job[1]==key:
			var rim:=load(DIR+key+"_careca_borda.png") as Texture2D
			if rim and source.normal_texture:
				var flat:=await _relief(model,source.normal_texture,rim,Vector3(0.5,0.5,1.0));if not is_instance_valid(model) or model.look_turn!=turn:return
				if flat:made.normal_texture=flat
			if rim and source.roughness_texture:
				var dull:=await _relief(model,source.roughness_texture,rim,Vector3(1.0,0.62,0.0));if not is_instance_valid(model) or model.look_turn!=turn:return
				if dull:
					made.roughness_texture=dull
					if source.metallic_texture==source.roughness_texture:made.metallic_texture=dull
		if paint==3 and not source.emission_enabled:
			var light:=m.duplicate() as ShaderMaterial;light.set_shader_parameter("only_marks",true);var glow:=await _render(model,light,Vector2(1024,1024))
			if not is_instance_valid(model) or model.look_turn!=turn:return
			if glow:made.emission_enabled=true;made.emission=Color.BLACK;made.emission_operator=BaseMaterial3D.EMISSION_OP_ADD;made.emission_texture=glow;made.emission_energy_multiplier=1.1
		ready.append([source,made])
	actor.set_meta("pele_pronta",ready);dress(actor)

## A roupa reorganiza as superficies do corpo: so as de pele recebem a pintura.
static func dress(actor:MeshInstance3D)->void:
	var pairs:Array=actor.get_meta("pele_pronta",[]);if not actor.mesh:return
	for i in actor.mesh.get_surface_count():
		var fresh:Material=null
		for pair in pairs:if actor.mesh.surface_get_material(i)==pair[0]:fresh=pair[1]
		actor.set_surface_override_material(i,fresh)

static func _vec(a:Array)->Vector3:return Vector3(a[0],a[1],a[2])
static func _rgb(c:Color)->Vector3:return Vector3(c.r,c.g,c.b)

static func _relief(model:Node3D,art:Texture2D,rim:Texture2D,plain:Vector3)->Texture2D:
	var m:=ShaderMaterial.new();m.shader=RELIEF;m.set_shader_parameter("art",art);m.set_shader_parameter("rim",rim);m.set_shader_parameter("plain",plain)
	return await _render(model,m,art.get_size())

static func _render(model:Node3D,material:ShaderMaterial,size:Vector2)->Texture2D:
	var view:=SubViewport.new();view.size=Vector2i(size);view.disable_3d=true;view.transparent_bg=false;view.render_target_update_mode=SubViewport.UPDATE_ONCE
	var rect:=ColorRect.new();rect.size=size;rect.material=material;view.add_child(rect);model.add_child(view)
	await RenderingServer.frame_post_draw
	if not is_instance_valid(model):return null
	var image:=view.get_texture().get_image();view.queue_free()
	if not image or image.is_empty():return null
	image.convert(Image.FORMAT_RGB8);image.generate_mipmaps();image.compress(Image.COMPRESS_S3TC)
	return ImageTexture.create_from_image(image)

## Com elmo, o penteado e recolhido; a barba continua aparecendo.
static func helmet(model:Node3D,worn:bool)->void:
	var rig:Skeleton3D=model.skeleton if "skeleton" in model else null
	var node:=rig.get_node_or_null("Penteado") if rig else null
	if node:node.visible=not worn
