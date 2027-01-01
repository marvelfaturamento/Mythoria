extends Node3D
## Chuva magica sobre um lugar: circulo de runas, nuvem, queda, batida no chao e
## o que sobra na terra. Cinco malhas no total, seja qual for o tamanho.
const Sigil:=preload("res://scripts/effects/sigil.gd")
const SKY:=8.5
const COUNT:={2:96,3:64,0:72,1:60,4:120,5:66,6:50}
var parts:Array[ShaderMaterial]=[]
var ground:ShaderMaterial
var lamp:OmniLight3D
var style:=0
var left:=6.0

func setup(game,at:Vector3,radius:float,seconds:float,color:Color,which:int,burning:=false)->void:
	name="MagicStorm";style=which;left=seconds;game.add_child(self);global_position=at
	var slope:=Vector2((game.land_height(at.x+2,at.z)-game.land_height(at.x-2,at.z))/4.0,(game.land_height(at.x,at.z+2)-game.land_height(at.x,at.z-2))/4.0).limit_length(0.6)
	var wet:float=game.water_at(at)
	if is_finite(wet):slope=Vector2.ZERO;global_position.y=maxf(at.y,wet)
	var ring:=Sigil.lay(game,self,radius,color,which);ground=ring.material_override;ground.set_shader_parameter("reveal",0.0)
	create_tween().tween_method(func(v:float):ground.set_shader_parameter("reveal",v),0.0,1.0,0.55)
	if not is_finite(wet):create_tween().tween_method(func(v:float):ground.set_shader_parameter("residue",v),0.0,1.0,minf(2.0,seconds*0.5)).set_delay(0.5)
	if burning:
		# Chao em chamas ou santificado: nada cai do ceu, a energia sobe da terra.
		var wall:=MeshInstance3D.new();wall.mesh=preload("res://scripts/effects/ward_fx.gd").band_mesh(radius*0.90,radius*0.96,1.5,56);wall.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;var wm:=ShaderMaterial.new();wm.shader=preload("res://scripts/effects/ward_band.gdshader");wm.set_shader_parameter("tint",color);wall.material_override=wm;add_child(wall);parts.append(wm)
		var tongues:Array=[]
		for i in 46:tongues.append(Color((i+0.5)/46.0,randf_range(0.9,1.8),randf(),0))
		var card:=QuadMesh.new();card.size=Vector2.ONE*0.5;var up:=_field(card,"storm_hit",tongues,radius,color,slope);up.set_shader_parameter("flat_ring",0.0);up.set_shader_parameter("rate",1.3)
		lamp=OmniLight3D.new();lamp.light_color=color;lamp.light_energy=2.4;lamp.omni_range=radius*2.0;lamp.position.y=1.6;add_child(lamp);return
	var sky:=MeshInstance3D.new();var quad:=QuadMesh.new();quad.size=Vector2.ONE*radius*2.7;sky.mesh=quad;sky.rotation.x=-PI/2;sky.position.y=SKY;sky.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat:=ShaderMaterial.new();mat.shader=preload("res://scripts/effects/storm_sky.gdshader");mat.set_shader_parameter("tint",color);mat.set_shader_parameter("hot",1.0 if which==3 else 0.0);mat.set_shader_parameter("strength",0.0);sky.material_override=mat;add_child(sky);parts.append(mat);create_tween().tween_method(func(v:float):mat.set_shader_parameter("strength",v),0.0,1.0,0.5)
	if which in [0,1]:
		var seal:=MeshInstance3D.new();var face:=QuadMesh.new();face.size=Vector2.ONE*radius*1.9;seal.mesh=face;seal.rotation.x=-PI/2;seal.position.y=SKY-0.5;seal.material_override=Sigil.material(color,which);seal.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(seal);parts.append(seal.material_override)
	var rng:=RandomNumberGenerator.new();rng.seed=int(at.x*13.0+at.z*7.0);var many:int=COUNT[which];var data:Array=[]
	for i in many:data.append(Color((i+0.5)/many,rng.randf_range(0.8,1.7),rng.randf(),0))
	_field(drop_mesh(which),"storm_fall",data,radius,color,slope)
	var flat:=QuadMesh.new();flat.size=Vector2.ONE*0.5;_field(flat,"storm_hit",data,radius,color,slope).set_shader_parameter("flat_ring",1.0)
	if which!=4:_field(flat,"storm_hit",data,radius,color,slope).set_shader_parameter("flat_ring",0.0)
	lamp=OmniLight3D.new();lamp.light_color=color;lamp.light_energy=2.2;lamp.omni_range=radius*2.2;lamp.position.y=2.6;add_child(lamp)

func _field(mesh:Mesh,shader:String,data:Array,radius:float,color:Color,slope:Vector2)->ShaderMaterial:
	var multi:=MultiMesh.new();multi.transform_format=MultiMesh.TRANSFORM_3D;multi.use_custom_data=true;multi.mesh=mesh;multi.instance_count=data.size()
	for i in data.size():multi.set_instance_transform(i,Transform3D.IDENTITY);multi.set_instance_custom_data(i,data[i])
	var node:=MultiMeshInstance3D.new();node.multimesh=multi;node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;node.custom_aabb=AABB(Vector3(-radius*1.6,-3,-radius*1.6),Vector3(radius*3.2,SKY+5,radius*3.2))
	var mat:=ShaderMaterial.new();mat.shader=load("res://scripts/effects/%s.gdshader"%shader);mat.set_shader_parameter("tint",color);mat.set_shader_parameter("style",style);mat.set_shader_parameter("radius",radius);mat.set_shader_parameter("slope",slope);mat.set_shader_parameter("height",SKY-0.5)
	mat.set_shader_parameter("rate",0.55 if style==4 else 0.95);node.material_override=mat;add_child(node);parts.append(mat);return mat

static var meshes:={}
## Cristal facetado, meteoro com cauda, estrela ou folha. A ponta fica em y=0.
static func drop_mesh(which:int)->Mesh:
	if meshes.has(which):return meshes[which]
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);st.set_smooth_group(-1)
	if which==4:
		for p in [[-0.07,0.0],[0.07,0.0],[0.0,0.26],[0.07,0.0],[-0.07,0.0],[0.0,-0.16]]:st.set_uv(Vector2(p[0]*7+0.5,p[1]*3+0.5));st.add_vertex(Vector3(p[0],p[1],absf(p[1])*0.25))
	else:
		# perfil: [raio, altura]; gelo e estrela tem ponta, fogo tem cabeca redonda.
		var rows:Array=[[0.0,0.0],[0.13,0.42],[0.10,0.95],[0.0,1.25]] if which==2 else ([[0.0,0.0],[0.17,0.10],[0.20,0.26],[0.13,0.7],[0.05,1.5],[0.0,2.1]] if which==3 else [[0.0,0.0],[0.10,0.22],[0.035,0.5],[0.02,1.4],[0.0,2.0]])
		var n:=6
		for r in rows.size()-1:
			for i in n:
				var a:=TAU*i/n;var b:=TAU*(i+1)/n;var lo:Array=rows[r];var hi:Array=rows[r+1]
				var v:=[Vector3(cos(a)*lo[0],lo[1],sin(a)*lo[0]),Vector3(cos(b)*lo[0],lo[1],sin(b)*lo[0]),Vector3(cos(b)*hi[0],hi[1],sin(b)*hi[0]),Vector3(cos(a)*hi[0],hi[1],sin(a)*hi[0])]
				for k in [0,2,1,0,3,2]:st.set_uv(Vector2(float(i+(1 if k in [1,2] else 0))/n,v[k].y));st.add_vertex(v[k])
	st.generate_normals();meshes[which]=st.commit();return meshes[which]

func finish()->void:
	var tw:=create_tween().set_parallel(true)
	tw.tween_method(func(v:float):
		for p in parts:p.set_shader_parameter("amount",v);p.set_shader_parameter("strength",v)
		if is_instance_valid(lamp):lamp.light_energy=2.2*v
	,1.0,0.0,0.7)
	tw.tween_method(func(v:float):ground.set_shader_parameter("strength",v),1.0,0.0,1.6)
	tw.chain().tween_callback(queue_free)
