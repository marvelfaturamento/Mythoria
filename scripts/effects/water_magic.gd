extends RefCounted
## Reacao do rio a magia: gelo congela a superficie, fogo ferve e solta vapor,
## meteoro arremessa a agua. Em terra seca nada acontece.
const Sigil:=preload("res://scripts/effects/sigil.gd")
const CombatFX:=preload("res://scripts/effects/combat_fx.gd")

## Centro da parte molhada do circulo, ou INF se estiver tudo seco.
static func wet_center(game,at:Vector3,radius:float)->Vector3:
	var sum:=Vector3.ZERO;var n:=0
	for i in 17:
		var d:float=0.0 if i==0 else radius*(0.5 if i<9 else 0.95);var p:=at+Vector3(cos(i*TAU/8.0)*d,0,sin(i*TAU/8.0)*d);var level:float=game.water_at(p)
		if is_finite(level) and level-at.y<14.0 and level-at.y>-3.0:sum+=Vector3(p.x,level,p.z);n+=1
	return sum/n if n>0 else Vector3.INF

static func react(game,at:Vector3,style:int,radius:float,heavy:=false,seconds:=3.0)->void:
	var c:=wet_center(game,at,radius)
	if not c.is_finite():return
	if style==Sigil.ICE:freeze(game,at,radius,seconds,c.y)
	elif style==Sigil.FIRE:
		if heavy:burst(game,c,radius)
		else:CombatFX.splash(game,c,0.9)
		steam(game,c,radius,seconds+(1.5 if heavy else 0.0))
	else:CombatFX.splash(game,c,1.1 if heavy else 0.8)

static func freeze(game,at:Vector3,radius:float,seconds:float,level:float)->Node3D:
	for old in game.get_tree().get_nodes_in_group("gelo_no_rio"):
		if old.global_position.distance_to(Vector3(at.x,level,at.z))<radius*0.6:old.set_meta("ate",game.clock+seconds);return old
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);var step:=0.5;var n:=ceili(radius*1.15/step);var any:=false
	for z in range(-n,n):
		for x in range(-n,n):
			var p:=Vector3(x*step,0,z*step);var mid:=at+p+Vector3(step*0.5,0,step*0.5)
			if Vector2(p.x,p.z).length()>radius*1.15 or not is_finite(game.water_at(mid)):continue
			any=true
			for k in [[0,0],[1,0],[0,1],[1,0],[1,1],[0,1]]:st.set_normal(Vector3.UP);st.add_vertex(p+Vector3(k[0]*step,0,k[1]*step))
	if not any:return null
	var node:=MeshInstance3D.new();node.name="GeloNoRio";node.add_to_group("gelo_no_rio");node.mesh=st.commit();node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;var mat:=ShaderMaterial.new();mat.shader=preload("res://scripts/effects/ice_sheet.gdshader");mat.set_shader_parameter("radius",radius);node.material_override=mat;game.add_child(node);node.global_position=Vector3(at.x,level+0.06,at.z);node.set_meta("ate",game.clock+seconds)
	var tw:=node.create_tween();tw.tween_method(func(v:float):mat.set_shader_parameter("grow",v),0.0,1.0,1.1).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD);_wait_thaw(game,node,mat,seconds);return node

static func _wait_thaw(game,node:MeshInstance3D,mat:ShaderMaterial,seconds:float)->void:
	game.get_tree().create_timer(maxf(0.1,seconds)).timeout.connect(func():
		if not is_instance_valid(node):return
		var more:float=float(node.get_meta("ate"))-game.clock
		if more>0.15:_wait_thaw(game,node,mat,more);return
		node.remove_from_group("gelo_no_rio");var tw:=node.create_tween();tw.tween_method(func(v:float):mat.set_shader_parameter("grow",v),1.0,0.0,2.2);tw.tween_callback(node.queue_free))

static func steam(game,at:Vector3,radius:float,seconds:float)->Node3D:
	if game.get_tree().get_nodes_in_group("vapor").size()>=4:return null
	var multi:=MultiMesh.new();multi.transform_format=MultiMesh.TRANSFORM_3D;multi.use_custom_data=true;multi.mesh=QuadMesh.new();multi.instance_count=clampi(int(radius*7.0),10,34)
	for i in multi.instance_count:multi.set_instance_transform(i,Transform3D.IDENTITY);multi.set_instance_custom_data(i,Color(randf(),randf(),0,0))
	var node:=MultiMeshInstance3D.new();node.name="Vapor";node.add_to_group("vapor");node.multimesh=multi;node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;node.custom_aabb=AABB(Vector3(-radius-3,-1,-radius-3),Vector3(radius*2+6,11,radius*2+6));var mat:=ShaderMaterial.new();mat.shader=preload("res://scripts/effects/steam.gdshader");mat.set_shader_parameter("radius",radius*0.85);mat.set_shader_parameter("high",3.0+radius*0.5);mat.set_shader_parameter("strength",0.0);node.material_override=mat;game.add_child(node);node.global_position=at
	var tw:=node.create_tween();tw.tween_method(func(v:float):mat.set_shader_parameter("strength",v),0.0,1.0,0.35);tw.tween_interval(maxf(0.2,seconds));tw.tween_method(func(v:float):mat.set_shader_parameter("strength",v),1.0,0.0,1.8);tw.tween_callback(node.queue_free);return node

## Coroa de agua alta, colunas em volta e ondas que correm ate a margem.
static func burst(game,at:Vector3,radius:float)->void:
	var host:=Node3D.new();host.name="ErupcaoDeAgua";game.add_child(host);host.global_position=at
	for i in 2:
		var wall:=MeshInstance3D.new();wall.mesh=preload("res://scripts/effects/ward_fx.gd").band_mesh(0.55,1.0,1.0,48);wall.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;var m:=ShaderMaterial.new();m.shader=preload("res://scripts/effects/water_column.gdshader");wall.material_override=m;host.add_child(wall);wall.scale=Vector3(0.4,0.2,0.4);var wide:=radius*(0.95-i*0.45);var high:=radius*(0.85+i*0.75)
		var tw:=wall.create_tween();tw.tween_property(wall,"scale",Vector3(wide*0.8,high,wide*0.8),0.34).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD);tw.tween_property(wall,"scale",Vector3(wide*1.35,0.05,wide*1.35),0.62).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD);var fade:=wall.create_tween();fade.tween_interval(0.65);fade.tween_method(func(v:float):m.set_shader_parameter("strength",v),1.0,0.0,0.3)
	CombatFX.splash(game,at,1.6);CombatFX.droplets(host,190,11.5,38.0,0.20,1.5);CombatFX.droplets(host,90,8.0,62.0,0.13,1.2)
	for i in 6:
		var p:=at+Vector3(cos(i*TAU/6.0),0,sin(i*TAU/6.0))*radius*0.75
		if is_finite(game.water_at(p)):game.get_tree().create_timer(0.08+i*0.05).timeout.connect(func():if is_instance_valid(host):CombatFX.ripple(game,p,1.8,1.3))
	for i in 3:game.get_tree().create_timer(i*0.22).timeout.connect(func():if is_instance_valid(host):CombatFX.ripple(game,at,radius*(1.3+i*0.5),1.9))
	game.get_tree().create_timer(2.4).timeout.connect(func():if is_instance_valid(host):host.queue_free())
