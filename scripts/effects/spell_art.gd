extends RefCounted
## Cenas curtas de magia: bonus, cura, nova, pedras que rompem o chao e meteoro.
const Sigil:=preload("res://scripts/effects/sigil.gd")
const Ward:=preload("res://scripts/effects/ward_fx.gd")
const Storm:=preload("res://scripts/effects/storm.gd")
const MagicFX:=preload("res://scripts/effects/magic_fx.gd")
const CombatFX:=preload("res://scripts/effects/combat_fx.gd")
const Water:=preload("res://scripts/effects/water_magic.gd")

static func style_of(game,color:String)->int:return int(Sigil.KINDS.get(game.magic_kind(color),0))

static func light(game,at:Vector3,color:Color,power:float,seconds:float,reach:=10.0)->void:
	var lamp:=OmniLight3D.new();lamp.light_color=color;lamp.light_energy=power;lamp.omni_range=reach;game.add_child(lamp);lamp.global_position=at;var tw:=lamp.create_tween();tw.tween_property(lamp,"light_energy",0.0,seconds);tw.tween_callback(lamp.queue_free)

static func _host(game,at:Vector3,label:String)->Node3D:
	var n:=Node3D.new();n.name="ClassEffect_"+label;game.add_child(n,true);n.global_position=at;return n

static func band(host:Node3D,color:Color,low:float,top:float,high:float,look:int)->MeshInstance3D:
	var n:=MeshInstance3D.new();n.mesh=Ward.band_mesh(low,top,high);n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;var m:=ShaderMaterial.new();m.shader=preload("res://scripts/effects/ward_band.gdshader");m.set_shader_parameter("tint",color);m.set_shader_parameter("look",look);n.material_override=m;host.add_child(n);return n

static func _fade(tw:Tween,mat:ShaderMaterial,from:float,to:float,seconds:float)->MethodTweener:return tw.tween_method(func(v:float):mat.set_shader_parameter("strength",v),from,to,seconds)

## Bonus: o circulo se desenha, a luz sobe pelo corpo e o sinal da magia paira acima da cabeca.
static func blessing(game,hero:Node3D,color:Color,style:int,icon:Texture2D)->void:
	var tall:float=hero.model_height;var host:=_host(game,hero.global_position,"bonus");var ring:=Sigil.lay(game,host,tall*1.15,color,style);var mat:ShaderMaterial=ring.material_override;mat.set_shader_parameter("spin",0.9);mat.set_shader_parameter("reveal",0.0)
	var tw:=host.create_tween().set_parallel(true);tw.tween_method(func(v:float):mat.set_shader_parameter("reveal",v),0.0,1.0,0.45);_fade(tw,mat,1.0,0.0,0.7).set_delay(1.5)
	var rays:=band(host,color,tall*0.62,tall*0.80,tall*1.7,1);var rm:ShaderMaterial=rays.material_override;_fade(tw,rm,0.0,1.0,0.3).set_delay(0.3);_fade(tw,rm,1.0,0.0,0.9).set_delay(0.9);tw.tween_property(rays,"rotation:y",1.6,1.9)
	for i in 3:
		var hoop:=MeshInstance3D.new();var q:=QuadMesh.new();q.size=Vector2.ONE*tall*(1.0-i*0.08);hoop.mesh=q;hoop.rotation.x=-PI/2;hoop.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;var hm:=ShaderMaterial.new();hm.shader=preload("res://scripts/effects/ward_hoop.gdshader");hm.set_shader_parameter("tint",color);hm.set_shader_parameter("strength",0.0);hoop.material_override=hm;host.add_child(hoop)
		var wait:=0.3+i*0.22;hoop.position.y=0.15;_fade(tw,hm,0.0,1.0,0.12).set_delay(wait);tw.tween_property(hoop,"position:y",tall*1.05,0.85).set_delay(wait).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD);tw.tween_property(hoop,"scale",Vector3.ONE*0.45,0.85).set_delay(wait);_fade(tw,hm,1.0,0.0,0.3).set_delay(wait+0.55)
	if icon:
		var sign:=Sprite3D.new();sign.texture=icon;sign.pixel_size=tall*0.30/maxf(1.0,icon.get_width());sign.billboard=BaseMaterial3D.BILLBOARD_ENABLED;sign.shaded=false;sign.no_depth_test=true;sign.modulate=Color(1,1,1,0);host.add_child(sign);sign.position.y=tall*1.15
		tw.tween_property(sign,"modulate:a",1.0,0.25).set_delay(0.55);tw.tween_property(sign,"position:y",tall*1.42,1.3).set_delay(0.55).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK);tw.tween_property(sign,"modulate:a",0.0,0.4).set_delay(1.6)
	_motes(host,color,tall,46);light(game,hero.global_position+Vector3.UP*tall*0.7,color,3.2,1.4,7.0);_glow_body(hero,color,1.2);tw.chain().tween_callback(host.queue_free)

static func _glow_body(hero:Node3D,color:Color,seconds:float)->void:
	if not is_instance_valid(hero.model_mesh):return
	var all:Array=[hero.model_mesh];var armor:Node=hero.model_mesh.get_node_or_null("EquippedArmor")
	if armor:all.append_array(armor.find_children("*","MeshInstance3D",true,false))
	CombatFX.flash(all,color,0.85,seconds)

static func _motes(host:Node3D,color:Color,tall:float,many:int)->void:
	var p:=CPUParticles3D.new();p.amount=many;p.lifetime=1.3;p.one_shot=true;p.explosiveness=0.35;p.direction=Vector3.UP;p.spread=10.0;p.gravity=Vector3.UP*0.6;p.initial_velocity_min=tall*0.5;p.initial_velocity_max=tall*1.1;p.emission_shape=CPUParticles3D.EMISSION_SHAPE_RING;p.emission_ring_axis=Vector3.UP;p.emission_ring_radius=tall*0.55;p.emission_ring_inner_radius=tall*0.15;p.emission_ring_height=0.1;p.orbit_velocity_min=0.15;p.orbit_velocity_max=0.35;p.scale_amount_min=0.4;p.scale_amount_max=1.2
	var fade:=Gradient.new();fade.set_color(0,color.lerp(Color.WHITE,0.6));fade.set_color(1,Color(color,0.0));p.color_ramp=fade;var q:=QuadMesh.new();q.size=Vector2(0.07,0.15);q.material=CombatFX._soft(true);p.mesh=q;host.add_child(p);p.emitting=true

## Cura: petalas de luz, circulo verde-dourado e fitas que envolvem o corpo.
static func heal(game,hero:Node3D,color:Color,style:int,strong:bool)->void:
	var tall:float=hero.model_height;var host:=_host(game,hero.global_position,"cura");var mat:ShaderMaterial=Sigil.lay(game,host,tall*(1.05 if strong else 0.7),color,style).material_override;mat.set_shader_parameter("reveal",0.0);mat.set_shader_parameter("spin",1.3)
	var tw:=host.create_tween().set_parallel(true);tw.tween_method(func(v:float):mat.set_shader_parameter("reveal",v),0.0,1.0,0.3);_fade(tw,mat,1.0,0.0,0.6).set_delay(0.7 if not strong else 1.2)
	for i in (3 if strong else 2):
		var wave:=band(host,color,tall*0.34,tall*0.40,tall*0.30,2);wave.position.y=0.05;var wm:ShaderMaterial=wave.material_override;wm.set_shader_parameter("strength",0.0);_fade(tw,wm,0.0,1.0,0.1).set_delay(i*0.24);tw.tween_property(wave,"position:y",tall*0.95,0.75).set_delay(i*0.24).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE);_fade(tw,wm,1.0,0.0,0.3).set_delay(i*0.24+0.48)
	if strong:
		var rays:=band(host,color,tall*0.50,tall*0.62,tall*1.9,1);_fade(tw,rays.material_override,1.0,0.0,1.2).set_delay(0.3)
	_motes(host,color,tall,60 if strong else 28);light(game,hero.global_position+Vector3.UP*tall*0.6,color,3.0 if strong else 1.6,0.9,6.0);_glow_body(hero,color,0.8);tw.tween_interval(1.9);tw.chain().tween_callback(host.queue_free)

static var spike_mesh:ArrayMesh
## Cristais ou pedras que brotam do centro para a borda e afundam depois.
static func spikes(game,at:Vector3,radius:float,color:Color,style:int,many:int,high:float,stay:=1.1,seconds:=0.4,inner:=0.25)->Node3D:
	if spike_mesh==null:spike_mesh=Ward._plate(0.42,1.0,0.20)
	var multi:=MultiMesh.new();multi.transform_format=MultiMesh.TRANSFORM_3D;multi.use_custom_data=true;multi.mesh=spike_mesh;multi.instance_count=many;var rng:=RandomNumberGenerator.new();rng.randomize();var host:=_host(game,at,"espinhos")
	for i in many:
		var far:=lerpf(inner,1.0,sqrt((i+0.5)/many));var a:=i*2.39996+rng.randf()*0.5;var x:=cos(a)*far*radius;var z:=sin(a)*far*radius;var h:float=game.land_height(at.x+x,at.z+z);var wet:float=game.water_at(Vector3(at.x+x,at.y,at.z+z))
		if is_finite(wet):h=maxf(h,wet)
		var size:=high*rng.randf_range(0.55,1.15)*(1.0-0.35*absf(far-0.6));var lean:=Basis(Vector3(sin(a),0,-cos(a)),-rng.randf_range(0.15,0.55))*Basis(Vector3.UP,rng.randf()*TAU)
		multi.set_instance_transform(i,Transform3D(lean.scaled_local(Vector3(size*0.55,size,size*0.55)),Vector3(x,clampf(h-at.y,-3,3)-0.08,z)));multi.set_instance_custom_data(i,Color(far,rng.randf(),0,0))
	var n:=MultiMeshInstance3D.new();n.multimesh=multi;var m:=ShaderMaterial.new();m.shader=preload("res://scripts/effects/spike.gdshader");m.set_shader_parameter("tint",color);m.set_shader_parameter("style",style);m.set_shader_parameter("rise",0.0);n.material_override=m;n.custom_aabb=AABB(Vector3(-radius-2,-4,-radius-2),Vector3(radius*2+4,high+8,radius*2+4));host.add_child(n)
	var tw:=host.create_tween();tw.tween_method(func(v:float):m.set_shader_parameter("rise",v),0.0,1.0,seconds);tw.tween_interval(stay);tw.tween_method(func(v:float):m.set_shader_parameter("sink",v),0.0,1.0,0.5);tw.tween_callback(host.queue_free);return host

## Onda que se abre do corpo ou do impacto.
static func nova(game,at:Vector3,radius:float,color:Color,style:int,grow:=true)->void:
	var host:=_host(game,at,"nova");var wave:=band(host,color,1.0,1.12,1.0,2);var wm:ShaderMaterial=wave.material_override;wave.scale=Vector3(0.3,0.5,0.3);var tw:=host.create_tween().set_parallel(true);tw.tween_property(wave,"scale",Vector3(radius,clampf(radius*0.42,1.2,4.0),radius),0.42).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD);_fade(tw,wm,1.3,0.0,0.3).set_delay(0.26)
	var fire:=band(host,color,0.85,1.0,1.0,0);var fm:ShaderMaterial=fire.material_override;fire.scale=Vector3(0.2,0.7,0.2);tw.tween_property(fire,"scale",Vector3(radius*0.8,1.6,radius*0.8),0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD);_fade(tw,fm,1.0,0.0,0.35).set_delay(0.3)
	tw.chain().tween_callback(host.queue_free);Sigil.flash(game,at,radius,color,style,1.3);light(game,at+Vector3.UP*1.4,color,5.5,0.6,radius*2.5)
	if grow:spikes(game,at,radius*0.95,color,style,int(18+radius*3.0),0.85,0.7,0.36)

## Explosao no ponto de impacto de um projetil.
static func blast(game,at:Vector3,color:Color,style:int,force:=1.0)->void:
	var floor:=Vector3(at.x,game.land_height(at.x,at.z),at.z);nova(game,floor,1.9*force,color,style,false)
	if style in [Sigil.ICE,Sigil.ARCANE,Sigil.SHADOW,Sigil.NATURE]:spikes(game,floor,1.25*force,color,style,int(9*force),0.75*force,0.8,0.18,0.1)
	CombatFX.shards(game,at,Vector3.UP,color.lerp(Color.WHITE,0.3),int(16*force));Water.react(game,at,style,1.6*force)

## Rocha em chamas que desce do ceu; "landed" roda no instante da batida.
static func meteor(game,at:Vector3,radius:float,color:Color,fall:float,landed:Callable)->void:
	var host:=_host(game,at,"meteoro");var ring:ShaderMaterial=Sigil.lay(game,host,radius,color,Sigil.FIRE).material_override;ring.set_shader_parameter("reveal",0.0);var tw:=host.create_tween();tw.tween_method(func(v:float):ring.set_shader_parameter("reveal",v),0.0,1.0,fall*0.6)
	var rock:=MeshInstance3D.new();var ball:=SphereMesh.new();ball.radius=0.85;ball.height=1.7;ball.radial_segments=20;ball.rings=12;rock.mesh=ball;var rm:=ShaderMaterial.new();rm.shader=preload("res://scripts/effects/meteor_rock.gdshader");rock.material_override=rm;host.add_child(rock)
	var tail:=band(rock,color,0.95,0.25,5.4,0);tail.position.y=-0.3;(tail.material_override as ShaderMaterial).set_shader_parameter("speed",5.0);var core:=band(rock,Color("ffd27a"),0.6,0.1,3.4,0);core.position.y=-0.2;(core.material_override as ShaderMaterial).set_shader_parameter("speed",7.0)
	var lamp:=OmniLight3D.new();lamp.light_color=color;lamp.light_energy=4.0;lamp.omni_range=14.0;rock.add_child(lamp);var from:=Vector3(-7.5,18.0,4.0);rock.position=from;rock.quaternion=Quaternion(Vector3.UP,from.normalized())
	var drop:=host.create_tween();drop.tween_property(rock,"position",Vector3.UP*0.2,fall).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	drop.tween_callback(func():
		rock.hide();nova(game,at,radius,color,Sigil.FIRE,false);spikes(game,at,radius*0.75,color,Sigil.FIRE,22,1.3,2.0,0.22,0.3);light(game,at+Vector3.UP*2,Color("ffb066"),9.0,0.8,18.0);game.quake(at,1.5,24.0);Water.react(game,at,Sigil.FIRE,radius,true)
		ring.set_shader_parameter("residue",1.0)
		if landed.is_valid():landed.call())
	drop.tween_interval(2.2);drop.tween_method(func(v:float):ring.set_shader_parameter("strength",v),1.0,0.0,1.2);drop.tween_callback(host.queue_free)

## Arco de luz do golpe. Cada movimento corta num angulo diferente.
const CUTS:={&"shared/Sword slash":[0.45,2.6],&"shared/Sword combo A":[-0.55,2.9],&"shared/Sword combo B":[0.12,3.3],&"shared/One-handed slice diagonal":[0.85,2.6],&"shared/One-handed slice horizontal":[0.05,2.8],&"shared/Two-handed spin":[0.08,6.1],&"shared/Two-handed chop":[1.35,2.5],&"shared/One-handed chop":[1.15,2.3],&"shared/Dualwield slice":[0.35,3.0],&"shared/Dualwield chop":[1.0,2.3],&"shared/Dualwield stab":[0.0,0.9],&"shared/One-handed stab":[0.0,0.8]}
static func slash(game,hero:Node3D,clip:StringName,color:Color)->void:
	if not CUTS.has(clip):return
	var cut:Array=CUTS[clip];var tall:float=hero.model_height;var wide:float=cut[1];var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);var n:=30
	for i in n+1:
		var t:=float(i)/n;var a:=(t-0.5)*wide;var thick:=sin(t*PI)*0.30+0.02
		for j in 2:var far:=tall*(0.92-(thick if j else 0.0));st.set_uv(Vector2(t,j));st.set_normal(Vector3.UP);st.add_vertex(Vector3(sin(a)*far,0,-cos(a)*far))
	for i in n:
		for k in [0,1,2,1,3,2]:st.add_index(i*2+k)
	for twin in (2 if String(clip).contains("Dualwield") else 1):
		var node:=MeshInstance3D.new();node.name="ArcoDoGolpe";node.mesh=st.commit() if twin==0 else node.mesh
		if twin==1:node.mesh=game.get_meta("arco")
		game.set_meta("arco",node.mesh);node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;var m:=ShaderMaterial.new();m.shader=preload("res://scripts/effects/slash_arc.gdshader");m.set_shader_parameter("tint",color);m.set_shader_parameter("side",1.0 if twin==0 else -1.0);node.material_override=m;game.add_child(node)
		node.global_transform=Transform3D(hero.global_basis.orthonormalized()*Basis(Vector3.BACK,float(cut[0])*(1.0 if twin==0 else -1.0)),hero.global_position+Vector3.UP*tall*0.60)
		var tw:=node.create_tween();tw.tween_method(func(v:float):m.set_shader_parameter("age",v),0.0,1.0,0.30);tw.tween_callback(node.queue_free)
