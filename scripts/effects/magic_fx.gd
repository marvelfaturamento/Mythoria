extends RefCounted
## Reusable lightweight handcrafted spells for the GL Compatibility renderer.
const CIRCLE = preload("res://scripts/effects/magic_circle.gdshader")
static var glow_texture: Texture2D

static func glow(parent: Node3D,color: Color,diameter: float) -> Sprite3D:
	if glow_texture==null:
		var gradient := Gradient.new()
		gradient.set_offsets(PackedFloat32Array([0.0,0.12,0.28,0.55,1.0]))
		gradient.set_colors(PackedColorArray([Color(1,1,1,1),Color(1,1,1,0.93),Color(1,1,1,0.42),Color(1,1,1,0.10),Color(1,1,1,0)]))
		var texture := GradientTexture2D.new()
		texture.gradient = gradient
		texture.fill = GradientTexture2D.FILL_RADIAL
		texture.fill_from = Vector2(0.5,0.5)
		texture.fill_to = Vector2(1,0.5)
		texture.width = 96
		texture.height = 96
		glow_texture = texture
	var sprite := Sprite3D.new()
	sprite.texture = glow_texture
	sprite.pixel_size = diameter/96.0
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.modulate = color
	sprite.shaded = false
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(sprite)
	return sprite

static func circle(parent: Node3D,color: Color,radius: float) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	var plane := QuadMesh.new()
	plane.size = Vector2.ONE*radius*2.0
	n.mesh = plane
	n.rotation.x = -PI/2
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = CIRCLE
	mat.set_shader_parameter("tint",color)
	n.material_override = mat
	parent.add_child(n)
	return n

static func burst(parent: Node3D,pos: Vector3,color: Color,radius: float,kind: String) -> Node3D:
	var effect := Node3D.new()
	effect.name = "MagicBurst"
	parent.add_child(effect)
	effect.global_position = pos
	var reach := clampf(radius*0.55,0.75,3.5)
	var glyph := circle(effect,color,reach)
	glyph.position.y = 0.12
	glyph.scale = Vector3.ONE*0.35
	var lamp := glow(effect,color.lerp(Color.WHITE,0.25),reach*1.3)
	lamp.position.y = 0.55
	lamp.modulate.a = 0.55
	var duration := 0.72
	var tw := effect.create_tween().set_parallel(true)
	tw.tween_property(glyph,"scale",Vector3.ONE,0.31).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(value: float): glyph.material_override.set_shader_parameter("strength",value),1.0,0.0,duration).set_delay(0.12)
	tw.tween_property(lamp,"scale",Vector3.ONE*1.5,0.38)
	tw.tween_property(lamp,"modulate:a",0.0,0.60)
	var lift := 1.8 if kind=="holy" or kind=="nature" else 0.75
	var num := 24 if kind=="fire" or kind=="arcane" else 18
	for i in num:
		var a := TAU*i/num
		var spark := glow(effect,color.lerp(Color.WHITE,0.5 if i%3==0 else 0.16),0.17 if i%3 else 0.26)
		var outward := Vector3(cos(a),0,sin(a))
		spark.position = outward*reach*0.12+Vector3.UP*0.42
		var ending := outward*reach*(0.55+0.27*sin(i*2.4))+Vector3.UP*(0.3+lift*(0.5+0.5*cos(i*1.7)))
		if kind=="frost":
			ending.y *= 0.6
			spark.scale = Vector3(0.65,1.6,1)
		tw.tween_property(spark,"position",ending,0.52+0.13*(i%4)/3.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(spark,"modulate:a",0.0,0.36).set_delay(0.24)
	tw.chain().tween_callback(effect.queue_free)
	return effect

static func projectile(parent: Node3D,origin: Vector3,dest: Vector3,color: Color) -> Node3D:
	var effect := Node3D.new()
	effect.name = "MagicProjectile"
	parent.add_child(effect)
	var sprites: Array[Sprite3D] = []
	for i in range(9):
		var p := glow(effect,color.lerp(Color.WHITE,0.52 if i==0 else 0.08),0.48-i*0.032)
		p.global_position = origin
		p.modulate.a = 1.0-i*0.095
		sprites.append(p)
	var tw := effect.create_tween()
	var duration := clampf(origin.distance_to(dest)*0.026,0.15,0.55)
	tw.tween_method(func(t: float):
		for i in range(sprites.size()):
			var progress := clampf(t-i*0.045,0.0,1.0)
			sprites[i].global_position = origin.lerp(dest,progress)+Vector3.UP*sin(progress*PI)*0.18
			sprites[i].modulate.a = (1.0-i*0.095)*(1.0-smoothstep(1.0,1.4,t))
	,0.0,1.40,duration*1.40)
	tw.tween_callback(effect.queue_free)
	return effect
