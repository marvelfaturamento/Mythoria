extends RefCounted
## Efeitos que continuam depois do golpe: curas progressivas, barreiras,
## corrida e areas no chao. O jogo chama tick() uma vez por quadro.
const MagicFX := preload("res://scripts/effects/magic_fx.gd")
const ClassVFX := preload("res://scripts/effects/class_vfx.gd")
var game
var hots: Array[Dictionary] = []
var zones: Array[Dictionary] = []
var absorb := 0.0
var absorb_time := 0.0
var absorb_color := Color.WHITE
var haste := 0.0
var bubble: MeshInstance3D

func _init(owner) -> void: game=owner

func clear() -> void:
	for z in zones:
		if is_instance_valid(z.node): z.node.queue_free()
	hots.clear();zones.clear();absorb=0.0;absorb_time=0.0;haste=0.0;_bubble(false)

## A mesma cura renova o tempo em vez de somar varias copias.
func add_hot(id: String,pulse: float,seconds: float,color: Color) -> void:
	for h in hots:
		if h.id==id: h.pulse=pulse;h.left=seconds;return
	hots.append({"id":id,"pulse":pulse,"left":seconds,"wait":2.0,"color":color})

func add_zone(pos: Vector3,spec: Dictionary) -> void:
	var node := Node3D.new();node.name="SkillZone";game.add_child(node);node.global_position=pos
	var ring := MagicFX.circle(node,spec.color,spec.radius);ring.position.y=0.10
	spec["node"]=node;spec["pos"]=pos;spec["wait"]=0.0;zones.append(spec)
	node.add_child(_rain(spec))

## Flocos ou brasas caindo sobre a area.
static func _rain(spec: Dictionary) -> CPUParticles3D:
	var p := CPUParticles3D.new();p.amount=90;p.lifetime=0.9;p.preprocess=0.3;p.position.y=5.5
	p.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX;p.emission_box_extents=Vector3(spec.radius*0.8,0.4,spec.radius*0.8)
	p.direction=Vector3.DOWN;p.spread=8.0;p.gravity=Vector3(0,-5,0);p.initial_velocity_min=4.0;p.initial_velocity_max=7.0
	p.scale_amount_min=0.5;p.scale_amount_max=1.5
	var mesh := QuadMesh.new();mesh.size=Vector2(0.10,0.34)
	var mat := StandardMaterial3D.new();mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;mat.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;mat.billboard_mode=BaseMaterial3D.BILLBOARD_PARTICLES;mat.albedo_color=spec.color
	var host := Node3D.new();var glow := MagicFX.glow(host,Color.WHITE,1.0);mat.albedo_texture=glow.texture;host.free()
	mesh.material=mat;p.mesh=mesh;return p

func add_absorb(amount: float,seconds: float,color: Color) -> void:
	absorb=maxf(absorb,amount);absorb_time=seconds;absorb_color=color;_bubble(true)

## Devolve o dano que passou pela barreira.
func soak(amount: int) -> int:
	if absorb<=0.0: return amount
	var held := minf(absorb,float(amount));absorb-=held
	if absorb<=0.0: absorb_time=0.0;_bubble(false)
	return amount-int(held)

func _bubble(show: bool) -> void:
	if not show:
		if is_instance_valid(bubble): bubble.queue_free()
		bubble=null;return
	if not is_instance_valid(bubble):
		bubble=MeshInstance3D.new();bubble.name="AbsorbShell";var ball := SphereMesh.new();ball.radius=0.5;ball.height=1.0;ball.radial_segments=32;ball.rings=16
		bubble.mesh=ball;bubble.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := ShaderMaterial.new();mat.shader=preload("res://scripts/effects/absorb_shell.gdshader");bubble.material_override=mat;game.add_child(bubble)
	(bubble.material_override as ShaderMaterial).set_shader_parameter("tint",absorb_color)

func tick(dt: float) -> void:
	haste=maxf(0.0,haste-dt)
	if absorb_time>0.0:
		absorb_time-=dt
		if absorb_time<=0.0: absorb=0.0;_bubble(false)
	if is_instance_valid(bubble):
		var tall: float=game.hero.model_height
		bubble.global_position=game.hero.global_position+Vector3.UP*tall*0.52;bubble.scale=Vector3(tall*0.86,tall*1.22,tall*0.86)
	if game.hp<=0: hots.clear()
	for h in hots.duplicate():
		h.left-=dt;h.wait-=dt
		if h.wait<=0.0:
			h.wait+=2.0
			if not game.underwater: game.heal_self(h.pulse,h.color,true)
		if h.left<=0.0: hots.erase(h)
	for z in zones.duplicate():
		z.left-=dt;z.wait-=dt
		if z.wait<=0.0:
			z.wait+=1.0
			for m in game.mobs:
				if m.hp<=0 or ((m.node.global_position-z.pos)*Vector3(1,0,1)).length()>z.radius: continue
				ClassVFX.impact(game,m.node.global_position+Vector3.UP*0.8,z.color,"magic")
				game.damage(m,z.damage,false)
				if m.hp>0 and z.status in ["slow","burn"]: m[z.status]=maxf(float(m.get(z.status,0.0)),1.6)
		if z.left<=0.0:
			if is_instance_valid(z.node): z.node.queue_free()
			zones.erase(z)
