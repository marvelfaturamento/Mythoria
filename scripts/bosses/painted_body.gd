extends RefCounted
## Corpo feito em cima da arte aprovada: malha unica com esqueleto proprio,
## gerada por tools/bosses/pintura/molde.py.
const DIR:="res://assets/bosses/"
const BONES:=["pelve","torso","cabeca","braco_e","braco_d","antebraco_e","antebraco_d","mao_e","mao_d","coxa_e","coxa_d","canela_e","canela_d","pe_e","pe_d"]
static var meshes:={}
static var materials:={}

static func exists(id:String)->bool:return FileAccess.file_exists(DIR+id+"/corpo.bin") and FileAccess.file_exists(DIR+id+"/pintura.json")
static func info(id:String)->Dictionary:return JSON.parse_string(FileAccess.get_file_as_string(DIR+id+"/pintura.json"))

static func mesh(id:String)->ArrayMesh:
	if meshes.has(id):return meshes[id]
	var f:=FileAccess.open(DIR+id+"/corpo.bin",FileAccess.READ)
	if not f or f.get_buffer(4).get_string_from_ascii()!="MYTB":return null
	var n:=f.get_32();var t:=f.get_32();var a:=[];a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=f.get_buffer(n*12).to_vector3_array();a[Mesh.ARRAY_NORMAL]=f.get_buffer(n*12).to_vector3_array();a[Mesh.ARRAY_TEX_UV]=f.get_buffer(n*8).to_vector2_array()
	a[Mesh.ARRAY_CUSTOM0]=f.get_buffer(n*16).to_float32_array();a[Mesh.ARRAY_BONES]=f.get_buffer(n*16).to_int32_array();a[Mesh.ARRAY_WEIGHTS]=f.get_buffer(n*16).to_float32_array();a[Mesh.ARRAY_INDEX]=f.get_buffer(t*12).to_int32_array()
	# Versoes mais leves para quando o chefe esta longe.
	var maker:=ImporterMesh.new();maker.add_surface(Mesh.PRIMITIVE_TRIANGLES,a,[],{},null,"",Mesh.ARRAY_CUSTOM_RGBA_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT);maker.generate_lods(60.0,25.0,[]);var out:=maker.get_mesh();meshes[id]=out;return out

static func material(id:String)->ShaderMaterial:
	if materials.has(id):return materials[id]
	var m:=ShaderMaterial.new();m.shader=preload("res://scripts/bosses/painted_body.gdshader")
	for map in ["frente","costas","mapa","mapa_costas","recorte","baixo"]:
		var path:String=DIR+id+"/"+map+(".png" if map=="recorte" else ".webp")
		if ResourceLoader.exists(path):m.set_shader_parameter(map,load(path))
		elif map=="mapa_costas":m.set_shader_parameter(map,load(DIR+id+"/mapa.webp"))
		elif map=="baixo":m.set_shader_parameter(map,load(DIR+id+"/frente.webp"))
	materials[id]=m;return m

## Monta o esqueleto com as medidas da ficha. parents: junta -> junta de cima.
static func build(id:String,rest:Dictionary,parents:Dictionary)->Skeleton3D:
	var body:=mesh(id)
	if not body:return null
	var rig:=Skeleton3D.new();rig.name="Esqueleto";var skin:=Skin.new()
	for b in BONES:rig.add_bone(b)
	for i in BONES.size():
		var up:String=parents.get(BONES[i],"");var at:Vector3=rest[BONES[i]]-(rest[up] if up!="" else Vector3.ZERO)
		if up!="":rig.set_bone_parent(i,BONES.find(up))
		rig.set_bone_rest(i,Transform3D(Basis.IDENTITY,at));rig.set_bone_pose_position(i,at);skin.add_bind(i,Transform3D(Basis.IDENTITY,-rest[BONES[i]]))
	var node:=MeshInstance3D.new();node.name="Pele";node.mesh=body;node.skin=skin;node.material_override=material(id);rig.add_child(node);node.skeleton=NodePath("..");return rig
