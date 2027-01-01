extends RefCounted
## Pecas pintadas do proprio Mythoria (fontes em tools/gear). O item guarda
## model_source "Mythoria" e o nome da peca em model_asset; itens antigos e as
## bibliotecas importadas continuam com o visual de antes.
const Shared=preload("res://scripts/characters/shared_animations.gd")
const Anchors=preload("res://scripts/characters/armor_anchors.gd")
const Stuffin=preload("res://scripts/characters/stuffin3d_armor.gd")
const DIR:="res://assets/gear/"
const SOURCE:="Mythoria"
const STYLE_KEYS:={"Placas":"placas","Malha":"malha","Couro":"couro","Tecido":"tecido"}
const FAMILY:={"sword":"espada","dagger":"adaga","hammer":"martelo","axe":"machado","staff":"cajado","wand":"varinha","bow":"arco","shield":"escudo"}
## Tamanho das lendarias em relacao a arma comum da mesma familia.
const SCALE:={"lend_guerreiro":1.18,"lend_paladino":1.28,"lend_ladino":0.92,"lend_escudo_tanque":0.98,"lend_escudo_curandeiro":0.92}
## Cor de cada classe: tecido ou esmalte, e acabamento.
const DYES:=[["8f3b30","c9964a"],["d9d2c0","dcae56"],["35579f","d6b36a"],["47683f","b98f52"],["4a3a5e","9fb0b8"],["e6dfcf","e0bd70"],["57397f","a58fc4"],["5d6a35","b08a4e"]]
static var scenes:Dictionary={}
static var suits:Dictionary={}

## Acabamento: simples ate comum, fino em incomum e raro, rico dai em diante.
static func tier(rarity:int)->int:return 0 if rarity<=1 else (1 if rarity<=3 else 2)
static func is_ours(item:Dictionary)->bool:return item.get("model_source","")==SOURCE
static func available(asset:String)->bool:return ResourceLoader.exists(DIR+asset+".glb")

## Escolhe a peca nova para um item gerado pelo jogo.
static func dress(item:Dictionary,style:String,weapon_key:String)->void:
	if item.has("model_source"):return
	var slot:=str(item.get("slot",""))
	var t:=tier(int(item.get("rarity",1)))
	var asset:=""
	if slot.begins_with("Arma"):
		for prefix in FAMILY:
			if weapon_key.begins_with(prefix):asset="%s_%d"%[FAMILY[prefix],t]
	elif slot=="Ombreiras":asset="ombro_%s_%d"%[STYLE_KEYS[style],t]
	elif slot in ["Peitoral","Calças"]:asset="traje_%s_%d"%[STYLE_KEYS[style],t]
	elif slot=="Camisa":asset="camisa_%s_%d"%[STYLE_KEYS[style],t]
	elif slot in ["Capa","Tabardo","Cinto","Luvas","Munhequeiras","Botas","Capacete"]:asset="cor_%d"%t
	if asset.is_empty():return
	item["model_source"]=SOURCE
	item["model_asset"]=asset

static func mesh_of(asset:String)->Mesh:
	if scenes.has(asset):return scenes[asset]
	if not available(asset):return null
	var packed:=ResourceLoader.load(DIR+asset+".glb") as PackedScene
	if not packed:return null
	var root:=packed.instantiate()
	var found:=root.find_children("*","MeshInstance3D",true,false)
	var mesh:Mesh=(found[0] as MeshInstance3D).mesh if not found.is_empty() else null
	root.free()
	if mesh:
		for i in mesh.get_surface_count():
			var mat:=mesh.surface_get_material(i) as StandardMaterial3D
			if not mat:continue
			mat.cull_mode=BaseMaterial3D.CULL_DISABLED
			# O Compatibility nao tem reflexo rico: metal total fica preto a sombra.
			mat.metallic=0.45
			mat.metallic_specular=0.35;mat.albedo_color=Color(0.80,0.80,0.80)
			if mat.emission_enabled:mat.emission_energy_multiplier=0.60
	scenes[asset]=mesh
	return mesh

static func display(asset:String)->Node3D:
	var mesh:=mesh_of(asset)
	if not mesh:return null
	var root:=Node3D.new()
	var node:=MeshInstance3D.new();node.name="GearMesh";node.mesh=mesh;root.add_child(node)
	root.set_meta("model_asset",asset)
	return root

static func weapon(asset:String)->Node3D:
	var root:=display(asset)
	if not root:return null
	var node:=root.get_child(0) as MeshInstance3D
	node.scale=Vector3.ONE*float(SCALE.get(asset,1.0))
	# O arco foi modelado com a empunhadura a frente da corda.
	if asset.begins_with("arco") or asset=="lend_cacador":node.position.z=-0.18
	return root

## Porte das lendarias: placas dominam a silhueta, as leves acompanham.
const SHOULDER_BULK:={"lend_ombro_guerreiro":1.45,"lend_ombro_paladino":1.38,"lend_ombro_bruxo":1.42}

## Ajusta a ombreira ao ombro medido de cada corpo e a prende ao osso.
static func shoulders(rig:Skeleton3D,actor:MeshInstance3D,holder:Node3D,data:Array,asset:String)->MeshInstance3D:
	var source:=mesh_of(asset)
	if not source or data.is_empty():return null
	var d:Dictionary=data[0]
	var h:float=d.height
	var hips:=_at(rig,"Hips",Vector3.ZERO)
	var forward:=Vector3.BACK if _at(rig,"LeftToes",Vector3.BACK).z>=_at(rig,"LeftFoot",Vector3.ZERO).z else Vector3.FORWARD
	var limbs:Dictionary=Anchors.limbs(rig,"Ombreiras",forward,h,"",data)
	var arrays:=source.surface_get_arrays(0)
	var verts:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
	var tangents:PackedFloat32Array=arrays[Mesh.ARRAY_TANGENT] if arrays[Mesh.ARRAY_TANGENT]!=null else PackedFloat32Array()
	var inv:Transform3D=d.to_rig.affine_inverse()
	var mesh:=ArrayMesh.new()
	for side in ["Left","Right"]:
		var shoulder:=_at(rig,side+"UpperArm",hips)
		if shoulder==hips:continue
		var out:=signf(shoulder.x-hips.x)
		var radius:=Vector3(h*0.080,h*0.072,h*0.072)
		var center:=shoulder+Vector3(out*h*0.016,h*0.010,0)
		var anchor:Dictionary=limbs.get(side+"UpperArm",{})
		if not anchor.is_empty():
			center=anchor.frame*anchor.bounds.get_center()
			var size:Vector3=anchor.bounds.size
			# Racas largas (orc, minotauro) pedem peca maior que a media.
			radius=Vector3(clampf(size.x*0.50,h*0.055,h*0.155),clampf(size.y*0.50,h*0.055,h*0.135),clampf(size.z*0.50,h*0.055,h*0.145))
		var bind:=Stuffin.stable_bind(rig,actor.skin,Anchors.shoulder_bone(rig,side))
		if bind<0:continue
		# Assenta a peca sobre o musculo; as simples ficam mais justas.
		var bulk:float=1.02 if asset.ends_with("_0") else (1.16 if asset.ends_with("_1") else float(SHOULDER_BULK.get(asset,1.32 if asset.begins_with("lend_") else 1.26)))
		center-=Vector3(out*radius.x*0.20,radius.y*0.16,0)
		# O que passa do ombro cresce para fora e para cima, longe do pescoco.
		center+=Vector3(out*radius.x*0.62,radius.y*0.42,0)*maxf(bulk-1.06,0.0)
		radius*=bulk
		var basis:=Basis(Vector3(out*radius.x,0,0),Vector3(0,radius.y,0),forward*radius.z).scaled_local(Vector3.ONE/0.30)
		var xf:=inv*Transform3D(basis,center)
		var normal_xf:=xf.basis.inverse().transposed()
		var flip:=xf.basis.determinant()<0
		var v:=PackedVector3Array();var n:=PackedVector3Array();var tan:=PackedFloat32Array()
		var j:=PackedInt32Array();var w:=PackedFloat32Array()
		for i in verts.size():
			v.append(xf*verts[i]);n.append((normal_xf*normals[i]).normalized())
			if not tangents.is_empty():
				var tv:Vector3=(xf.basis*Vector3(tangents[i*4],tangents[i*4+1],tangents[i*4+2])).normalized()
				tan.append_array(PackedFloat32Array([tv.x,tv.y,tv.z,tangents[i*4+3]*(-1.0 if flip else 1.0)]))
			j.append_array(PackedInt32Array([bind,0,0,0]));w.append_array(PackedFloat32Array([1,0,0,0]))
		var index:PackedInt32Array=arrays[Mesh.ARRAY_INDEX].duplicate()
		if flip:
			for i in range(0,index.size(),3):
				var a:=index[i+1];index[i+1]=index[i+2];index[i+2]=a
		var made:=[];made.resize(Mesh.ARRAY_MAX)
		made[Mesh.ARRAY_VERTEX]=v;made[Mesh.ARRAY_NORMAL]=n;made[Mesh.ARRAY_TEX_UV]=arrays[Mesh.ARRAY_TEX_UV]
		if not tan.is_empty():made[Mesh.ARRAY_TANGENT]=tan
		made[Mesh.ARRAY_BONES]=j;made[Mesh.ARRAY_WEIGHTS]=w;made[Mesh.ARRAY_INDEX]=index
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,made)
		mesh.surface_set_material(mesh.get_surface_count()-1,source.surface_get_material(0))
	if mesh.get_surface_count()==0:return null
	var node:=MeshInstance3D.new();node.name="Gear_Ombreiras";node.mesh=mesh;node.skin=actor.skin
	holder.add_child(node);node.skeleton=node.get_path_to(rig);node.custom_aabb=actor.custom_aabb
	node.set_meta("anatomical_fitting","Ombreiras");node.set_meta("library_model",asset)
	return node

static func _at(rig:Skeleton3D,name:String,fallback:Vector3)->Vector3:
	var b:=Shared.target_bone(rig,name)
	return rig.get_bone_global_rest(b).origin if b>=0 else fallback

## A ombreira epica tem desenho da classe; as demais, da familia de armadura.
static func shoulder_asset(item:Dictionary)->String:
	var asset:=str(item.get("model_asset",""))
	if asset.begins_with("ombro_") and asset.ends_with("_2"):
		var epic:String="ombro_epico_"+CLASS_KEYS[clampi(int(item.get("class",0)),0,7)]
		if available(epic):return epic
	return asset

const CLASS_KEYS:=["guerreiro","paladino","mago","cacador","ladino","sacerdote","bruxo","druida"]
## Bordado do robe: brasao da classe nas ricas, galao simples nas comuns.
static func robe_material(item:Dictionary,height:float)->ShaderMaterial:
	var t:=tier(int(item.get("rarity",1)));var key:String=CLASS_KEYS[clampi(int(item.get("class",2)),0,7)]
	var asset:=DIR+"saia_"+(key if t==2 else "tecido")
	if not ResourceLoader.exists(asset+"_cor.png"):asset=DIR+"saia_tecido"
	var mat:=ShaderMaterial.new();mat.shader=preload("res://scripts/characters/robe_cloth.gdshader")
	mat.set_shader_parameter("art",load(asset+"_cor.png"));mat.set_shader_parameter("relief",load(asset+"_relevo.png"));mat.set_shader_parameter("orm",load(asset+"_orm.png"))
	mat.set_shader_parameter("fold",height*0.0085);mat.set_shader_parameter("glow",0.7 if t==2 else 0.0)
	mat.set_shader_parameter("tint",Color(0.70,0.70,0.70) if t==2 else (dye(item).lightened(0.25) if t==1 else Color("8f826f")))
	return mat

## Relevo pintado do traje: textura do peitoral ou da calca deste item.
static func suit_texture(item:Dictionary,slot:String,kind:String)->Texture2D:
	if not is_ours(item) or slot not in ["Peitoral","Calças","Camisa"]:return null
	if slot=="Camisa" and not layered(item):return null
	if layered(item):
		var t:=tier(int(item.get("rarity",1)))
		var key:String=CLASS_KEYS[clampi(int(item.get("class",0)),0,7)] if t==2 else str(item.get("model_asset","")).get_slice("_",1)
		if key not in CLASS_KEYS and key not in STYLE_KEYS.values():key="tecido"
		var art:=DIR+("calca_" if slot=="Calças" else "camisa_")+key+"_"+kind+".png"
		if not suits.has(art):suits[art]=load(art) if ResourceLoader.exists(art) else null
		return suits[art]
	var path:=DIR+str(item.get("model_asset","")).replace("traje_","peito_" if slot=="Peitoral" else "perna_")+"_"+kind+".png"
	if not suits.has(path):suits[path]=load(path) if ResourceLoader.exists(path) else null
	return suits[path]

## Largura real da coxa: no orc e no minotauro o bordado cresce junto.
static func _leg_span(d:Dictionary,hips:Vector3)->float:
	if d.has("leg_span"):return d.leg_span
	var wide:Array[float]=[];var knee:Vector3=d.limits.LeftLowerLeg;var side:=signf(knee.x-hips.x)
	for i in range(0,d.vertices.size(),2):
		if d.names[i]!="LeftUpperLeg" or d.protected[i]:continue
		var p:Vector3=d.to_rig*d.vertices[i];var t:=(hips.y-p.y)/maxf(hips.y-knee.y,0.01)
		if t<0.3 or t>0.75:continue
		wide.append(absf((p.x-hips.x)*side-absf(knee.x-hips.x)*lerpf(0.92,1.0,t)))
	wide.sort()
	d.leg_span=clampf(wide[int((wide.size()-1)*0.92)]*2.1,d.height*0.11,d.height*0.30) if wide.size()>8 else d.height*0.165
	return d.leg_span

## Coordenada do relevo para um ponto do corpo. Bracos e costas param numa
## borda vazia da textura, para nenhum triangulo varrer o desenho.
static func suit_uv(slot:String,region:String,p:Vector3,hips:Vector3,d:Dictionary,front:float,split:bool=false)->Vector2:
	var limits:Dictionary=d.limits
	var part:=region.trim_prefix("Left").trim_prefix("Right")
	if slot in ["Peitoral","Camisa"] and split:
		# Atlas da camisa: tronco a esquerda, manga a direita. Na manga a volta
		# e espelhada (0 = fora, 1 = axila), entao nao ha costura.
		if part in ["Shoulder","UpperArm","LowerArm","Hand"]:
			var arm:="Left" if region.begins_with("Left") else "Right"
			var s:Vector3=limits[arm+"UpperArm"];var e:Vector3=limits[arm+"LowerArm"];var w:Vector3=limits[arm+"Hand"]
			var upper:=part in ["Shoulder","UpperArm"];var a:=s if upper else e;var b:=e if upper else w;var axis:=b-a
			var f:=(p-a).dot(axis)/maxf(axis.length_squared(),0.000001);var radial:=(p-a-axis*f).normalized()
			var outer:=Vector3(signf(s.x-hips.x),0.9,0);outer=(outer-axis*outer.dot(axis)/maxf(axis.length_squared(),0.000001)).normalized()
			return Vector2(0.512+0.48*acos(clampf(radial.dot(outer),-1.0,1.0))/PI,clampf((f if upper else 1.0+f)*0.5,0.01,0.99))
		var wide:float=maxf(d.height*0.05,absf(limits.LeftUpperArm.x-limits.RightUpperArm.x));var base:Vector3=limits.Neck
		if front<-0.05:return Vector2(0.25,0.002)
		return Vector2(clampf(0.25+(p.x-base.x)/(wide*1.02)*0.44,0.004,0.488),clampf(1.0-(p.y-hips.y)/maxf(d.height*0.1,base.y-hips.y),0.003,0.995))
	if slot=="Peitoral":
		var width:float=maxf(d.height*0.05,absf(limits.LeftUpperArm.x-limits.RightUpperArm.x))
		var neck:Vector3=limits.Neck
		var x:=(p.x-neck.x)/(width*1.02)
		var y:float=(p.y-hips.y)/maxf(d.height*0.1,neck.y-hips.y)
		var u:=0.5+x/1.1
		if part in ["UpperArm","LowerArm","Hand"]:u=0.998 if x>=0.0 else 0.002
		if front<-0.05:return Vector2(clampf(u,0.002,0.998),0.002)
		return Vector2(clampf(u,0.002,0.998),clampf(1.0-(y+0.05)/1.1,0.002,0.998))
	var side:="Left" if p.x*signf(limits.LeftFoot.x-hips.x)>hips.x*signf(limits.LeftFoot.x-hips.x) else "Right"
	var foot:Vector3=limits[side+"Foot"]
	var knee:Vector3=limits[side+"LowerLeg"]
	var t:float=clampf((hips.y-p.y)/maxf(d.height*0.1,hips.y-foot.y),0.0,1.0)
	var axis:float=lerpf(hips.x+(knee.x-hips.x)*0.92,foot.x,t)
	# Espelhado entre as pernas: na costura central os dois lados se encontram.
	var q:float=0.5+(p.x-axis)*signf(foot.x-hips.x)/(_leg_span(d,hips) if split else d.height*0.165)
	if front<-0.05:return Vector2(clampf(q,0.002,0.998),0.002)
	return Vector2(clampf(q,0.002,0.998),clampf(t,0.002,0.998))

static func suit_material(mat:StandardMaterial3D,item:Dictionary,slot:String)->void:
	var color:=suit_texture(item,slot,"cor")
	if not color:return
	mat.detail_enabled=true
	mat.detail_uv_layer=BaseMaterial3D.DETAIL_UV_2
	mat.detail_blend_mode=BaseMaterial3D.BLEND_MODE_MIX
	mat.detail_albedo=color
	mat.metallic=minf(mat.metallic,0.35)

## Barra bordada da capa e, nas ricas, o emblema da classe.
static func cape_material(mat:StandardMaterial3D,item:Dictionary)->void:
	var t:=tier(int(item.get("rarity",1)))
	if not is_ours(item) or t==0:return
	var path:=DIR+("capa_1_cor.png" if t==1 else "capa_2_%d_cor.png"%clampi(int(item.get("class",0)),0,7))
	if not ResourceLoader.exists(path):return
	mat.detail_enabled=true;mat.detail_uv_layer=BaseMaterial3D.DETAIL_UV_2
	mat.detail_blend_mode=BaseMaterial3D.BLEND_MODE_MIX;mat.detail_albedo=load(path)

## Forro por baixo das chapas: tronco, mangas, calca e couro de luvas e botas.
## Tons diferentes de proposito, para o conjunto nunca virar uma cor so.
const LININGS:=[["3a2420","6b2c24","4a4038","33211b"],["6f5a3a","cbbd9c","57616b","7a5a38"],["1f2f58","3c5fa6","3a2f4d","3c2a24"],["2f4230","6a5a3c","4b3a29","5a3c26"],["221d2b","4b3c63","33303a","1f1a1c"],["3b4c77","ddd3bd","8f8168","7c5f3e"],["2a1a33","5a2a4a","2b2530","211a20"],["33421f","6b5a38","4a3825","5b4128"]]
const PLAIN:=[["4a4038","6a6f76","4a3a2e","4a3226"],["3b3a38","70706a","51402f","452f24"],["46301f","5c4c36","3a2b21","2e211a"],["3a4658","8b8474","4a4450","4f3826"]]
static func layered(item:Dictionary)->bool:return is_ours(item) and tier(int(item.get("rarity",1)))>0 and available("set_guerreiro")
static func lining(item:Dictionary,style:String,part:int)->Color:
	if tier(int(item.get("rarity",1)))>=2:return Color(LININGS[clampi(int(item.get("class",0)),0,7)][part])
	return Color(PLAIN[maxi(0,["Placas","Malha","Couro","Tecido"].find(style))][part])

static func dye(item:Dictionary)->Color:return Color(DYES[clampi(int(item.get("class",0)),0,7)][0])
static func trim(item:Dictionary)->Color:return Color(DYES[clampi(int(item.get("class",0)),0,7)][1])
## Tecido cru em pecas simples; a cor da classe aparece conforme o acabamento.
static func tint(item:Dictionary,base:Color)->Color:
	return base.lerp(dye(item),[0.18,0.55,0.80][tier(int(item.get("rarity",1)))])
