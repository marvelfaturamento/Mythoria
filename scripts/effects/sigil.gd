extends RefCounted
## Circulos magicos deitados no relevo, usados por magias, bonus e chefes.
const SHADER:=preload("res://scripts/effects/sigil.gdshader")
const ARCANE:=0
const HOLY:=1
const ICE:=2
const FIRE:=3
const NATURE:=4
const SHADOW:=5
const RAGE:=6
const KINDS:={"arcane":ARCANE,"holy":HOLY,"frost":ICE,"fire":FIRE,"nature":NATURE,"shadow":SHADOW,"physical":RAGE}

static func material(color:Color,style:int)->ShaderMaterial:
	var mat:=ShaderMaterial.new();mat.shader=SHADER;mat.set_shader_parameter("tint",color);mat.set_shader_parameter("style",style);return mat

## Malha que acompanha o chao; sobre a agua fica na superficie.
static func patch(game,at:Vector3,radius:float,cells:=14)->ArrayMesh:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in cells+1:
		for i in cells+1:
			var u:=float(i)/cells;var v:=float(j)/cells;var x:=(u-0.5)*2.0*radius;var z:=(v-0.5)*2.0*radius;var h:float=game.land_height(at.x+x,at.z+z);var wet:float=game.water_at(Vector3(at.x+x,at.y,at.z+z))
			if is_finite(wet):h=maxf(h,wet)
			st.set_uv(Vector2(u,v));st.set_normal(Vector3.UP);st.add_vertex(Vector3(x,clampf((h if is_finite(h) else at.y)-at.y,-3.0,3.0)+0.11,z))
	for j in cells:
		for i in cells:
			var a:=j*(cells+1)+i
			for k in [a,a+1,a+cells+1,a+1,a+cells+2,a+cells+1]:st.add_index(k)
	return st.commit()

static func lay(game,parent:Node3D,radius:float,color:Color,style:int)->MeshInstance3D:
	var node:=MeshInstance3D.new();node.name="CirculoMagico";node.mesh=patch(game,parent.global_position,radius);node.material_override=material(color,style);node.material_override.set_shader_parameter("lift",0.55 if radius>2.6 else 0.20);node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;parent.add_child(node);return node

## Circulo que se desenha, brilha e some sozinho.
static func flash(game,at:Vector3,radius:float,color:Color,style:int,seconds:=1.1)->Node3D:
	var host:=Node3D.new();host.name="ClassEffect_circulo";game.add_child(host,true);host.global_position=at;var mat:ShaderMaterial=lay(game,host,radius,color,style).material_override;mat.set_shader_parameter("spin",1.1);mat.set_shader_parameter("reveal",0.0)
	var tw:=host.create_tween();tw.tween_method(func(v:float):mat.set_shader_parameter("reveal",v),0.0,1.0,minf(0.35,seconds*0.4));tw.tween_interval(maxf(0.05,seconds*0.35));tw.tween_method(func(v:float):mat.set_shader_parameter("strength",v),1.0,0.0,seconds*0.45);tw.tween_callback(host.queue_free);return host
