extends Node3D
## Presenca das ombreiras lendarias: um efeito unico e animado por classe, preso
## ao tronco. Uma malha e poucas particulas por personagem.
const WING:=preload("res://scripts/effects/spirit_wing.gdshader")
const HALO:=preload("res://scripts/effects/rune_halo.gdshader")
const Magic:=preload("res://scripts/effects/magic_fx.gd")
var kind:=""
var unit:=1.0
var back:=Vector3.BACK
var clock:=0.0
var wings:Array[Node3D]=[]
var orbit:Node3D
var beat:=0.0

## shoulders: pontos dos ombros no espaco deste no; unit: altura do corpo.
func setup(asset:String,height:float,behind:Vector3,shoulders:Array)->void:
	name="LegendPresence";kind=asset.trim_prefix("lend_ombro_");unit=height/1.8;back=behind
	match kind:
		"sacerdote":
			_wings(Color("ffe2a0"),Color("8fb4ff"),1.0);_motes(Color("fff0c0"),26,Vector3(0.75,0.6,0.35),0.25,0.030)
		"paladino":_halo(Color("ffcf6a"),1.05,Vector3(0,0.30,0),1.0);_motes(Color("ffd98a"),22,Vector3(0.5,0.5,0.3),0.35,0.028)
		"mago":_halo(Color("6fc0ff"),0.95,Vector3(0,0.18,0),0.0);_crystals(Color("8fd4ff"))
		"bruxo":
			for p in shoulders:_fire(p+Vector3.UP*0.24*unit,Color("a64dff"),0.17);_fire(p+Vector3.UP*0.04*unit,Color("7dff5a"),0.10)
			_souls(Color("b98cff"))
		"guerreiro":
			for p in shoulders:_fire(p*Vector3(1.28,1,1)+Vector3.UP*0.25*unit,Color("ff6a1e"),0.17)
			_motes(Color("ff8a3a"),34,Vector3(0.42,0.3,0.25),1.0,0.024)
		"cacador":_wings(Color("6ff5dc"),Color("2f8f86"),0.52);_leaves(Color("58f0d8"),18)
		"ladino":_mist(Color(0.42,0.24,0.72),Color("9dff4a"))
		"druida":_leaves(Color("8fd24a"),30);_motes(Color("a8ffb8"),24,Vector3(0.7,0.7,0.5),0.18,0.034)

func _wings(near:Color,far:Color,size:float)->void:
	for side in [-1.0,1.0]:
		var pivot:=Node3D.new();add_child(pivot);pivot.position=Vector3(side*0.07,0.06,0)*unit+back*0.13*unit
		var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);var n:=0
		# Tres camadas: rémiges longas, coberteiras e plumas do braco.
		for layer in [[11,1.15,0.20,0.0],[9,0.72,0.17,0.02],[7,0.40,0.13,0.04]]:
			for i in int(layer[0]):
				var t:=float(i)/(float(layer[0])-1.0)
				var arm:=Vector3(0.05,0.0,0).cubic_interpolate(Vector3(0.66,0.42,0),Vector3(-0.3,-0.2,0),Vector3(1.05,0.18,0),t*0.94)
				var angle:=lerpf(-1.46,0.62,pow(t,0.85));var length:float=float(layer[1])*lerpf(0.62,1.0,sin(PI*(0.18+0.70*t)))
				var d:=Vector3(cos(angle),sin(angle),0);var s:=Vector3(-d.y,d.x,0)*float(layer[2])*(0.75+0.35*t)
				var z:float=-float(layer[3])-t*0.05
				for v in 5:
					var k:=v/4.0;var c:=arm+d*length*k+Vector3(0,-0.10*k*k*length,z+0.10*k*k)
					for e in [-1.0,1.0]:
						st.set_color(Color(fposmod(i*0.37+float(layer[1]),1.0),0,0));st.set_uv(Vector2(e*0.5+0.5,k))
						var q:Vector3=(c+s*e)*size;st.add_vertex(Vector3(q.x*side,q.y,0)*unit-back*q.z*unit*-1.0)
				for v in 4:
					for x in [0,1,2,1,3,2]:st.add_index(n+v*2+x)
				n+=10
		var mesh:=MeshInstance3D.new();mesh.mesh=st.commit();mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat:=ShaderMaterial.new();mat.shader=WING;mat.set_shader_parameter("tint",near);mat.set_shader_parameter("deep",far);mat.set_shader_parameter("presence",0.30);mesh.material_override=mat
		pivot.add_child(mesh);pivot.set_meta("side",side);wings.append(pivot)

func _halo(color:Color,size:float,offset:Vector3,rays:float)->void:
	var n:=MeshInstance3D.new();var q:=QuadMesh.new();q.size=Vector2.ONE*size*unit;n.mesh=q
	var mat:=ShaderMaterial.new();mat.shader=HALO;mat.set_shader_parameter("tint",color);mat.set_shader_parameter("rays",rays);mat.set_shader_parameter("presence",0.85);n.material_override=mat
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(n);n.position=offset*unit+back*0.20*unit
	n.basis=Basis.looking_at(-back,Vector3.UP)

func _crystals(color:Color)->void:
	orbit=Node3D.new();add_child(orbit);orbit.position=Vector3(0,0.10,0)*unit
	for i in 5:
		var c:=MeshInstance3D.new();var m:=CylinderMesh.new();m.top_radius=0.0;m.bottom_radius=0.030*unit;m.height=0.10*unit;m.radial_segments=5;m.rings=1;c.mesh=m
		var low:=MeshInstance3D.new();low.mesh=m;low.rotation.x=PI;low.position.y=-0.10*unit;c.add_child(low)
		var mat:=StandardMaterial3D.new();mat.albedo_color=color.darkened(0.25);mat.emission_enabled=true;mat.emission=color.darkened(0.1);mat.emission_energy_multiplier=0.9;mat.roughness=0.15;mat.metallic=0.2;c.material_override=mat;low.material_override=mat
		orbit.add_child(c);c.position=Vector3(cos(TAU*i/5.0)*0.62,0.07*sin(i*2.1),sin(TAU*i/5.0)*0.62)*unit;c.rotation.z=0.25
		var g:=Magic.glow(c,color,0.20*unit);g.modulate.a=0.35

func _souls(color:Color)->void:
	orbit=Node3D.new();add_child(orbit)
	for i in 3:
		for k in 6:
			var g:=Magic.glow(orbit,color.lerp(Color.WHITE,0.45 if k==0 else 0.0),(0.17-0.022*k)*unit);g.modulate.a=0.75-0.12*k
			var a:=TAU*i/3.0-k*0.13;g.position=Vector3(cos(a)*0.58,0.14*sin(a*2.0+i),sin(a)*0.58)*unit

func _fire(p:Vector3,color:Color,size:float)->void:
	var f:=Magic.flame(self,color,size*unit,true);f.position=p

func _motes(color:Color,amount:int,box:Vector3,rise:float,size:float)->CPUParticles3D:
	var p:=CPUParticles3D.new();p.amount=amount;p.lifetime=1.7;p.local_coords=false;p.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX;p.emission_box_extents=box*unit*0.7
	p.direction=Vector3.UP;p.spread=25;p.gravity=Vector3.UP*rise*0.4;p.initial_velocity_min=rise*0.3;p.initial_velocity_max=rise;p.scale_amount_min=0.5;p.scale_amount_max=1.3
	var g:=Gradient.new();g.set_color(0,Color(color,0.0));g.set_color(1,Color(color,0.0));g.add_point(0.3,Color(color.lerp(Color.WHITE,0.35),0.95));p.color_ramp=g
	var q:=QuadMesh.new();q.size=Vector2.ONE*size*unit;q.material=_dot();p.mesh=q;add_child(p)
	return p

func _leaves(color:Color,amount:int)->void:
	var p:=CPUParticles3D.new();p.amount=amount;p.lifetime=2.4;p.local_coords=true;p.emission_shape=CPUParticles3D.EMISSION_SHAPE_RING;p.emission_ring_axis=Vector3.UP;p.emission_ring_radius=0.62*unit;p.emission_ring_inner_radius=0.5*unit;p.emission_ring_height=0.9*unit
	p.gravity=Vector3.ZERO;p.orbit_velocity_min=0.0;p.direction=Vector3.UP;p.spread=80;p.initial_velocity_min=0.05;p.initial_velocity_max=0.22;p.tangential_accel_min=0.5;p.tangential_accel_max=0.9;p.angular_velocity_min=-200;p.angular_velocity_max=200;p.particle_flag_rotate_y=true
	var q:=QuadMesh.new();q.size=Vector2(0.055,0.095)*unit;var m:=StandardMaterial3D.new();m.cull_mode=BaseMaterial3D.CULL_DISABLED;m.vertex_color_use_as_albedo=true;m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;m.albedo_texture=Magic.glow_texture;m.emission_enabled=true;m.emission=color*0.35;q.material=m;p.mesh=q
	var g:=Gradient.new();g.set_color(0,Color(color.darkened(0.2),0));g.set_color(1,Color(color,0));g.add_point(0.2,Color(color,1));g.add_point(0.8,Color(color.lightened(0.15),0.9));p.color_ramp=g;_dot();m.albedo_texture=Magic.glow_texture;add_child(p)

func _mist(dark:Color,spark:Color)->void:
	var p:=CPUParticles3D.new();p.amount=30;p.lifetime=1.5;p.local_coords=false;p.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX;p.emission_box_extents=Vector3(0.24,0.42,0.14)*unit;p.position=Vector3(0,-0.35,0)*unit+back*0.08*unit
	p.direction=back;p.spread=40;p.gravity=Vector3.UP*0.12;p.initial_velocity_min=0.05;p.initial_velocity_max=0.25
	var grow:=Curve.new();grow.max_value=2.0;grow.add_point(Vector2(0,0.5));grow.add_point(Vector2(1,2.0));p.scale_amount_curve=grow
	var g:=Gradient.new();g.set_color(0,Color(dark,0));g.set_color(1,Color(dark,0));g.add_point(0.35,Color(dark,0.13));p.color_ramp=g
	var q:=QuadMesh.new();q.size=Vector2.ONE*0.34*unit;var m:=_dot();q.material=m;p.mesh=q;add_child(p)
	_motes(spark,18,Vector3(0.45,0.5,0.3),0.20,0.022)

func _dot()->StandardMaterial3D:
	if Magic.glow_texture==null:
		var probe:=Node3D.new();Magic.glow(probe,Color.WHITE,0.1);probe.free()
	var m:=StandardMaterial3D.new();m.albedo_texture=Magic.glow_texture;m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;m.blend_mode=BaseMaterial3D.BLEND_MODE_ADD;m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;m.billboard_mode=BaseMaterial3D.BILLBOARD_PARTICLES;m.vertex_color_use_as_albedo=true
	return m

func _process(dt:float)->void:
	clock+=dt
	# As asas respiram paradas e batem com a queda ou a corrida.
	var speed:=0.0
	if has_meta("last"):speed=(global_position-get_meta("last")).length()/maxf(dt,0.001)
	set_meta("last",global_position)
	beat=lerpf(beat,clampf(speed/6.0,0.0,1.0),1.0-exp(-dt*3.0))
	var swing:=sin(clock*lerpf(1.5,5.2,beat))*lerpf(0.10,0.30,beat)
	for w in wings:
		var s:float=w.get_meta("side")
		w.rotation=Vector3(0,s*signf(back.z)*(-0.42-swing-0.25*beat),s*swing*0.45)
	if orbit:orbit.rotation.y=clock*0.9
