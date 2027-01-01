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
var bubble: Node3D
var ward: Node3D
## Bonus com prazo: tipo -> {left, name, node}.
var buffs := {}
var timers := {}
const Ward := preload("res://scripts/effects/ward_fx.gd")
const Storm := preload("res://scripts/effects/storm.gd")
const Sigil := preload("res://scripts/effects/sigil.gd")
const Water := preload("res://scripts/effects/water_magic.gd")
var shield_key := ""

func _init(owner) -> void: game=owner

func clear() -> void:
	for z in zones:
		if is_instance_valid(z.node): z.node.queue_free()
		if is_instance_valid(z.get("storm")): z.storm.queue_free()
	hots.clear();zones.clear();absorb=0.0;absorb_time=0.0;haste=0.0;_bubble(false)
	for b in buffs.values():
		if is_instance_valid(b.node): b.node.queue_free()
	buffs.clear();timers.clear()
	if is_instance_valid(ward): ward.queue_free()
	ward=null

func buff(kind: String) -> bool: return buffs.has(kind)

## Segundos que faltam de cada efeito, para a barra acender a habilidade certa.
func running() -> Dictionary: return timers

func add_buff(kind: String,seconds: float,color: Color,style: int,title: String) -> void:
	if buffs.has(kind) and is_instance_valid(buffs[kind].node): buffs[kind].node.queue_free()
	timers[title]=seconds;buffs[kind]={"left":seconds,"name":title,"node":_aura(color,style,kind=="fury")}
	if kind=="vigor": game.hp=minf(game.max_health(),game.hp*1.25)

## Sinal discreto do bonus enquanto ele dura: circulo fino e faiscas que sobem.
func _aura(color: Color,style: int,fierce: bool) -> Node3D:
	var tall: float=game.hero.model_height;var node := Node3D.new();node.name="AuraDeBonus";game.add_child(node);node.global_position=game.hero.global_position
	var ring := MeshInstance3D.new();var quad := QuadMesh.new();quad.size=Vector2.ONE*tall*(1.0+0.16*buffs.size());ring.mesh=quad;ring.rotation.x=-PI/2;ring.position.y=0.07+0.015*buffs.size();ring.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;ring.material_override=Sigil.material(color,style);ring.material_override.set_shader_parameter("strength",0.62);node.add_child(ring)
	if fierce:
		var flame := MeshInstance3D.new();flame.mesh=Ward.band_mesh(tall*0.26,tall*0.36,tall*1.1);flame.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;var m := ShaderMaterial.new();m.shader=preload("res://scripts/effects/ward_band.gdshader");m.set_shader_parameter("tint",color);m.set_shader_parameter("strength",0.75);m.set_shader_parameter("speed",2.4);flame.material_override=m;node.add_child(flame)
	var p := CPUParticles3D.new();p.amount=12;p.lifetime=1.5;p.direction=Vector3.UP;p.spread=6.0;p.gravity=Vector3.UP*0.3;p.initial_velocity_min=0.4;p.initial_velocity_max=0.9;p.emission_shape=CPUParticles3D.EMISSION_SHAPE_RING;p.emission_ring_axis=Vector3.UP;p.emission_ring_radius=tall*0.42;p.emission_ring_inner_radius=tall*0.2;p.emission_ring_height=0.1
	var fade := Gradient.new();fade.set_color(0,color.lerp(Color.WHITE,0.5));fade.set_color(1,Color(color,0.0));p.color_ramp=fade;var q := QuadMesh.new();q.size=Vector2(0.05,0.11);q.material=preload("res://scripts/effects/combat_fx.gd")._soft(true);p.mesh=q;node.add_child(p);return node

func add_ward(seconds: float,color: Color,key: String,title: String) -> void:
	if is_instance_valid(ward): ward.queue_free()
	ward=Ward.new();ward.setup(game,key,color,game.hero.model_height);timers[title]=seconds

func struck() -> void:
	if is_instance_valid(ward): ward.struck()

## A mesma cura renova o tempo em vez de somar varias copias.
func add_hot(id: String,pulse: float,seconds: float,color: Color) -> void:
	for h in hots:
		if h.id==id: h.pulse=pulse;h.left=seconds;return
	hots.append({"id":id,"pulse":pulse,"left":seconds,"wait":2.0,"color":color})

func add_zone(pos: Vector3,spec: Dictionary) -> void:
	var node := Node3D.new();node.name="SkillZone";game.add_child(node);node.global_position=pos
	var style: int=spec.get("style",Sigil.ARCANE);var storm := Storm.new();storm.setup(game,pos,spec.radius,spec.left,spec.color,style,spec.get("burning",false));spec["storm"]=storm
	if style in [Sigil.ICE,Sigil.FIRE]: Water.react(game,pos,style,spec.radius,false,spec.left+(4.0 if style==Sigil.ICE else 0.0))
	spec["node"]=node;spec["pos"]=pos;spec["wait"]=0.0;zones.append(spec)

func add_absorb(amount: float,seconds: float,color: Color,key := "shield_arcane",title := "") -> void:
	if shield_key!=key: _bubble(false)
	absorb=amount if shield_key!=key else maxf(absorb,amount);absorb_time=seconds;absorb_color=color;shield_key=key
	for t in timers.keys():
		if timers[t]<0.0: timers.erase(t)
	if title!="": shield_title=title;timers[title]=seconds
	_bubble(true)

var shield_title := ""
## Devolve o dano que passou pela barreira. Fogo queima quem bate; arcano vira mana.
func soak(amount: int,attacker = null) -> int:
	if absorb<=0.0: return amount
	var held := minf(absorb,float(amount));absorb-=held
	if is_instance_valid(bubble): bubble.struck()
	if shield_key=="shield_arcane": game.mp=minf(100,game.mp+held*0.4)
	if shield_key=="shield_fire" and attacker!=null and attacker.hp>0:
		attacker["burn"]=maxf(float(attacker.get("burn",0.0)),2.5);attacker["poison_tick"]=1.0;ClassVFX.impact(game,attacker.node.global_position+Vector3.UP,absorb_color,"magic")
	if absorb<=0.0: absorb_time=0.0;timers.erase(shield_title);_bubble(false,true)
	return amount-int(held)

func _bubble(show: bool,broken := false) -> void:
	if not show:
		if is_instance_valid(bubble): bubble.close(broken)
		bubble=null;return
	if is_instance_valid(bubble): return
	bubble=Ward.new();bubble.setup(game,shield_key,absorb_color,game.hero.model_height)

func tick(dt: float) -> void:
	haste=maxf(0.0,haste-dt)
	if absorb_time>0.0:
		absorb_time-=dt
		if absorb_time<=0.0: absorb=0.0;_bubble(false)
	for t in timers.keys():
		timers[t]-=dt
		if timers[t]<=0.0: timers.erase(t)
	if is_instance_valid(bubble): bubble.follow(game.hero,dt)
	if is_instance_valid(ward):
		if game.ward_time>0.0: ward.follow(game.hero,dt)
		else: ward.close(false);ward=null
	for kind in buffs.keys():
		var b: Dictionary=buffs[kind];b.left-=dt
		if is_instance_valid(b.node): b.node.global_position=game.hero.global_position
		if b.left<=0.0 or game.hp<=0:
			if is_instance_valid(b.node): b.node.queue_free()
			buffs.erase(kind);timers.erase(b.name)
			if kind=="vigor": game.hp=minf(game.hp,game.max_health())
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
			if z.has("heal") and ((game.hero.global_position-z.pos)*Vector3(1,0,1)).length()<=z.radius: game.heal_self(z.heal,z.color,true)
			for m in game.mobs:
				if m.hp<=0 or ((m.node.global_position-z.pos)*Vector3(1,0,1)).length()>z.radius+float(m.get("girth",0.0)): continue
				if z.damage<=0: continue
				ClassVFX.impact(game,m.node.global_position+Vector3.UP*0.8,z.color,"magic")
				game.damage(m,z.damage,false)
				if m.hp>0 and z.status in ["slow","burn"]: m[z.status]=maxf(float(m.get(z.status,0.0)),1.6)
		if z.left<=0.0:
			if is_instance_valid(z.storm): z.storm.finish()
			if is_instance_valid(z.node): z.node.queue_free()
			zones.erase(z)
