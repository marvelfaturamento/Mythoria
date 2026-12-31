extends RefCounted
## Agua, rastro de arma, energia das armas ricas e reacao ao dano.
## Tudo em particulas de CPU e quads, para caber no renderizador Compatibility.
const Native:=preload("res://scripts/effects/magic_fx.gd")
const AURA:=preload("res://scripts/effects/weapon_aura.gdshader")
const RING:=preload("res://scripts/effects/water_ring.gdshader")
const FLASH:=preload("res://scripts/effects/hurt_flash.gdshader")
const FOAM:=Color(0.88,0.96,1.0)
## Cor da energia das lendarias; as demais usam o azul da pedra epica.
const GLOW:={"lend_guerreiro":"ff7a24","lend_escudo_tanque":"ff7a24","lend_paladino":"ffd878","lend_escudo_curandeiro":"7dffae","lend_mago":"59b6ff","lend_varinha_mago":"59b6ff","lend_faca_mago":"59b6ff","lend_cacador":"58f0d8","lend_ladino":"a7ff5a","lend_sacerdote":"ffd878","lend_varinha_sacerdote":"ffd878","lend_faca_sacerdote":"ffd878","lend_bruxo":"b45cff","lend_faca_bruxo":"b45cff","lend_druida":"7dffae"}
## Limite de respingos ao mesmo tempo: muitos inimigos na agua nao pesam.
const MAX_SPLASHES:=10

static func droplets(parent:Node3D,amount:int,speed:float,spread:float,size:float,life:float)->CPUParticles3D:
	var p:=CPUParticles3D.new()
	p.amount=amount;p.lifetime=life;p.one_shot=true;p.explosiveness=0.93;p.local_coords=false
	p.direction=Vector3.UP;p.spread=spread;p.gravity=Vector3.DOWN*11.5
	p.initial_velocity_min=speed*0.45;p.initial_velocity_max=speed
	p.emission_shape=CPUParticles3D.EMISSION_SHAPE_RING;p.emission_ring_axis=Vector3.UP
	p.emission_ring_radius=0.12+speed*0.035;p.emission_ring_inner_radius=0.05;p.emission_ring_height=0.03
	p.scale_amount_min=0.45;p.scale_amount_max=1.25
	var shrink:=Curve.new();shrink.add_point(Vector2(0,0.7));shrink.add_point(Vector2(0.25,1));shrink.add_point(Vector2(1,0.15));p.scale_amount_curve=shrink
	var fade:=Gradient.new();fade.set_color(0,Color(FOAM,0.95));fade.set_color(1,Color(0.62,0.83,0.95,0.0));p.color_ramp=fade
	var quad:=QuadMesh.new();quad.size=Vector2(size,size*1.7)
	quad.material=_soft(true);p.mesh=quad
	parent.add_child(p);p.emitting=true
	return p

static func _soft(vertex_color:bool)->StandardMaterial3D:
	if Native.glow_texture==null:
		var probe:=Node3D.new();Native.glow(probe,Color.WHITE,0.1);probe.free()
	var mat:=StandardMaterial3D.new()
	mat.albedo_texture=Native.glow_texture;mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;mat.billboard_mode=BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo=vertex_color
	return mat

static func ripple(parent:Node3D,pos:Vector3,size:float,seconds:=1.1,strength:=1.0)->MeshInstance3D:
	var n:=MeshInstance3D.new();n.name="WaterRing"
	var q:=QuadMesh.new();q.size=Vector2.ONE*size*2.0;n.mesh=q;n.rotation.x=-PI/2
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat:=ShaderMaterial.new();mat.shader=RING;mat.set_shader_parameter("strength",strength);n.material_override=mat
	parent.add_child(n);n.global_position=pos+Vector3.UP*0.035
	var tw:=n.create_tween()
	tw.tween_method(func(v:float):mat.set_shader_parameter("age",v),0.0,1.0,seconds)
	tw.tween_callback(n.queue_free)
	return n

## force 0.3 = passo, 0.6 = golpe de arma, 1.0 = mergulho, ate 1.6 numa queda.
static func splash(parent:Node3D,pos:Vector3,force:float,push:=Vector3.ZERO)->Node3D:
	var small:=force<0.45
	if parent.get_tree().get_nodes_in_group("splash").size()>=MAX_SPLASHES:
		if small:return null
		var oldest:=parent.get_tree().get_first_node_in_group("splash")
		oldest.remove_from_group("splash");oldest.queue_free()
	var fx:=Node3D.new();fx.name="WaterSplash";fx.add_to_group("splash")
	parent.add_child(fx);fx.global_position=pos
	ripple(parent,pos,0.45+force*1.5,0.7+force*0.6,0.7 if small else 1.0)
	var crown:=droplets(fx,int(14+force*70),2.2+force*4.8,24.0 if not small else 52.0,0.065+force*0.055,0.5+force*0.45)
	if push.length_squared()>0.001:crown.direction=(Vector3.UP+push).normalized()
	if not small:
		# Coluna de agua que sobe e abre, mais a nevoa que fica no ar.
		for i in 7:
			var a:=TAU*i/7.0;var out:=Vector3(cos(a),0,sin(a))
			var sheet:=Native.glow(fx,Color(FOAM,0.9),0.50+force*0.36)
			sheet.position=out*0.10*force
			var peak:Vector3=(out*0.42+push*0.5)*force+Vector3.UP*(0.45+0.9*force)*(0.8+0.2*sin(i*2.6))
			var tw:=sheet.create_tween().set_parallel(true)
			tw.tween_property(sheet,"position",peak,0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.tween_property(sheet,"scale",Vector3(0.8,1.7,1.0),0.24)
			tw.tween_property(sheet,"position",Vector3(peak.x*1.5,0.05,peak.z*1.5),0.36).set_delay(0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.tween_property(sheet,"modulate:a",0.0,0.42).set_delay(0.18)
	_sound(fx,"mergulho" if force>=0.85 else "respingo",-16.0 if small else -5.0+4.0*minf(force,1.0),randf_range(0.92,1.1)*(1.25 if small else 1.0))
	parent.get_tree().create_timer(1.5).timeout.connect(func():if is_instance_valid(fx):fx.queue_free())
	return fx

static func _sound(parent:Node3D,key:String,db:float,pitch:float)->void:
	var path:="res://assets/audio/%s.wav"%key
	if not ResourceLoader.exists(path):return
	var player:=AudioStreamPlayer3D.new();player.stream=load(path);player.volume_db=db;player.pitch_scale=pitch
	player.max_distance=30.0;player.unit_size=5.0;parent.add_child(player);player.play()

static func glow_color(item:Dictionary)->Color:
	if GLOW.has(item.get("model_asset","")):return Color(GLOW[item.model_asset])
	return Color("8fc7ff") if int(item.get("rarity",1))==4 else Color("ffb45e")

## Energia viva na arma: epicas de leve, lendarias mais forte.
static func charge(scene:Node3D,item:Dictionary)->void:
	var rank:=int(item.get("rarity",1))
	if rank<4:return
	var mat:=ShaderMaterial.new();mat.shader=AURA
	mat.set_shader_parameter("tint",glow_color(item))
	mat.set_shader_parameter("power",0.14 if rank==4 else 0.26)
	for node in scene.find_children("*","MeshInstance3D",true,false):node.material_overlay=mat
	scene.set_meta("aura",mat)

## Clarao da energia no instante do golpe.
static func surge(scene:Node3D)->void:
	if not is_instance_valid(scene) or not scene.has_meta("aura"):return
	var mat:ShaderMaterial=scene.get_meta("aura")
	var tw:=scene.create_tween()
	tw.tween_method(func(v:float):mat.set_shader_parameter("surge",v),1.0,0.0,0.45)

## Contorno que acende no corpo atingido.
static func flash(meshes:Array,color:Color,strength:float,seconds:=0.32)->void:
	for mesh in meshes:
		if not is_instance_valid(mesh) or not mesh is MeshInstance3D or not mesh.is_inside_tree():continue
		var mat:ShaderMaterial=mesh.material_overlay as ShaderMaterial
		if not mat or mat.shader!=FLASH:
			if mesh.material_overlay:continue
			mat=ShaderMaterial.new();mat.shader=FLASH
		mat.set_shader_parameter("tint",color)
		mesh.material_overlay=mat
		if mesh.has_meta("flash_tween"):
			var old=mesh.get_meta("flash_tween")
			if old is Tween and old.is_valid():old.kill()
		var tw:Tween=mesh.create_tween();mesh.set_meta("flash_tween",tw)
		tw.tween_method(func(v:float):mat.set_shader_parameter("strength",v),strength,0.0,seconds)
		tw.tween_callback(func():if is_instance_valid(mesh) and mesh.material_overlay==mat:mesh.material_overlay=null)

## Estilhacos que saltam do ponto atingido, na direcao do golpe.
static func shards(parent:Node3D,pos:Vector3,direction:Vector3,color:Color,amount:=14)->void:
	var p:=CPUParticles3D.new();p.name="HitShards"
	p.amount=amount;p.lifetime=0.42;p.one_shot=true;p.explosiveness=1.0;p.local_coords=false
	p.direction=(direction+Vector3.UP*0.5).normalized();p.spread=38.0;p.gravity=Vector3.DOWN*9.0
	p.initial_velocity_min=1.8;p.initial_velocity_max=4.6;p.scale_amount_min=0.4;p.scale_amount_max=1.1
	var fade:=Gradient.new();fade.set_color(0,color.lightened(0.45));fade.set_color(1,Color(color,0.0));p.color_ramp=fade
	var q:=QuadMesh.new();q.size=Vector2(0.05,0.11);var mat:=_soft(true);mat.blend_mode=BaseMaterial3D.BLEND_MODE_ADD;q.material=mat;p.mesh=q
	parent.add_child(p);p.global_position=pos;p.emitting=true
	parent.get_tree().create_timer(0.9).timeout.connect(func():if is_instance_valid(p):p.queue_free())
