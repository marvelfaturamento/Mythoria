extends RefCounted
## Golpes especiais dos chefes: sempre anunciados no chao antes de acertar.
## forma: circulo (em volta do chefe), marcas (onde o jogador pisa) ou linhas.
const Model:=preload("res://scripts/bosses/boss_model.gd")
const ClassVFX:=preload("res://scripts/effects/class_vfx.gd")
const SPECS:={
	"guardiao":{"name":"Guardião de Bronze","hp":420,"level":3,"damage":15,"scale":4.4,"color":"ff9a3c","pause":8.0,
		"moves":[{"forma":"circulo","nome":"Badalada","raio":10.0,"aviso":1.7,"dano":26},{"forma":"marcas","nome":"Calor do circuito","raio":2.6,"aviso":1.3,"dano":18,"quantas":3}],
		"phases":["O primeiro circuito se apagou.","Resta um circuito: o núcleo está exposto!"]},
	"tharok":{"name":"Tharok, o Último Guardião","hp":900,"level":8,"damage":24,"scale":8.5,"color":"8dff5a","pause":7.5,
		"moves":[{"forma":"marcas","nome":"Raízes profundas","raio":3.4,"aviso":1.5,"dano":28,"quantas":4,"prende":1.6},{"forma":"circulo","nome":"Pulso de pedra","raio":15.0,"aviso":2.0,"dano":38}],
		"phases":["As raízes de Tharok despertam.","A Âncora de Elaris brilha no peito do guardião!"]},
	"kaelvar":{"name":"Kaelvar, o Portador do Abismo","hp":1100,"level":12,"damage":28,"scale":3.5,"color":"a04dff","pause":6.5,
		"moves":[{"forma":"linhas","nome":"Fendas do Limiar","comprimento":15.0,"largura":1.5,"aviso":1.25,"dano":34,"quantas":3},{"forma":"circulo","nome":"Colapso da Âncora","raio":10.0,"aviso":1.8,"dano":42},{"forma":"linhas","nome":"Fendas do Limiar","comprimento":15.0,"largura":1.3,"aviso":1.1,"dano":30,"quantas":6}],
		"phases":["O primeiro selo se rompe.","A Âncora do Limiar sai de controle!"]},
	"seraphyne":{"name":"Seraphyne, a Rainha do Inverno","hp":1000,"level":9,"damage":24,"scale":3.3,"color":"7fc8ff","pause":6.5,
		"moves":[{"forma":"marcas","nome":"Estilhaços do Relógio","raio":3.0,"aviso":1.3,"dano":28,"quantas":5},{"forma":"circulo","nome":"Hora Congelada","raio":9.5,"aviso":1.9,"dano":38},{"forma":"linhas","nome":"Lanças do Inverno","comprimento":15.0,"largura":1.6,"aviso":1.2,"dano":30,"quantas":5}],
		"phases":["O Relógio da Aurora volta a girar.","O tempo ao redor da rainha se parte!"]},
	"malreth":{"name":"Malreth, o Rei dos Mortos","hp":1000,"level":10,"damage":25,"scale":3.1,"color":"66e6b4","pause":6.5,
		"moves":[{"forma":"linhas","nome":"Correntes da memória","comprimento":15.0,"largura":1.5,"aviso":1.25,"dano":30,"quantas":4},{"forma":"marcas","nome":"Lanternas dos mortos","raio":2.8,"aviso":1.3,"dano":27,"quantas":6},{"forma":"circulo","nome":"Círculo das vozes","raio":9.0,"aviso":1.9,"dano":38}],
		"phases":["As lanternas de Malreth se acendem.","As vozes respondem ao chamado!"]},
	"aurelius":{"name":"Aurelius, o Santo Imperador","hp":1400,"level":14,"damage":30,"scale":3.7,"color":"ffcf5a","pause":6.0,
		"moves":[{"forma":"circulo","nome":"Decreto do Sol","raio":10.0,"aviso":1.9,"dano":42},{"forma":"linhas","nome":"Sete raios","comprimento":17.0,"largura":1.6,"aviso":1.25,"dano":34,"quantas":7},{"forma":"marcas","nome":"Selos da obediência","raio":3.0,"aviso":1.3,"dano":32,"quantas":5}],
		"phases":["As correntes douradas se esticam.","A coroa de Aurelius arde como o sol!"]},
	"vharzun":{"name":"Vharzun, o Dragão Acorrentado","hp":1700,"level":15,"damage":34,"scale":6.4,"girth":3.6,"preso":true,"color":"ff7a2a","pause":5.5,
		"moves":[{"forma":"linhas","nome":"Sopro de brasa","comprimento":24.0,"largura":4.2,"aviso":1.5,"dano":40,"quantas":1},{"forma":"marcas","nome":"Chuva de brasas","raio":3.4,"aviso":1.4,"dano":32,"quantas":7},{"forma":"circulo","nome":"Asas da fornalha","raio":15.0,"aviso":2.2,"dano":46}],
		"phases":["Uma das correntes se parte.","Vharzun ruge: as correntes não vão segurar!"]},
	"inominavel":{"name":"O Inominável, a Falha que Aprendeu","hp":2400,"level":18,"damage":38,"scale":7.2,"color":"8f7bff","pause":5.0,
		"moves":[{"forma":"circulo","nome":"A mesma conclusão","raio":14.0,"aviso":2.1,"dano":48},{"forma":"linhas","nome":"Caminhos repetidos","comprimento":20.0,"largura":1.9,"aviso":1.3,"dano":40,"quantas":8},{"forma":"marcas","nome":"Ecos da falha","raio":3.4,"aviso":1.3,"dano":36,"quantas":8}],
		"phases":["A falha aprendeu os seus passos.","O vazio no peito se abre!"]}
}

const Art:=preload("res://scripts/effects/spell_art.gd")
const STYLE:={"guardiao":3,"tharok":4,"kaelvar":5,"seraphyne":2,"malreth":5,"aurelius":1,"vharzun":3,"inominavel":0}

## Pe, martelo ou corpo batendo na terra: tremor, poeira e pedras.
static func stomp(game,at:Vector3,m:Dictionary,force:float)->void:
	var size:float=m.node.scale.y;game.quake(at,force*clampf(size/4.0,0.6,1.7),12.0+size*5.0)
	if game.hero.global_position.distance_to(at)>45.0:return
	var ground:=Vector3(at.x,game.land_height(at.x,at.z),at.z);var wet:float=game.water_at(ground)
	if is_finite(wet):Art.CombatFX.splash(game,Vector3(at.x,wet,at.z),clampf(0.6+force*0.5,0.6,1.6));return
	dust(game,ground,size*0.22*(0.7+force*0.5),int(9+force*9))

static func dust(game,at:Vector3,radius:float,many:int)->void:
	var p:=CPUParticles3D.new();p.name="PoeiraDoPasso";p.amount=many;p.lifetime=1.1;p.one_shot=true;p.explosiveness=0.95;p.local_coords=false;p.direction=Vector3.UP;p.spread=78.0;p.gravity=Vector3.DOWN*0.7;p.initial_velocity_min=radius*0.8;p.initial_velocity_max=radius*2.0;p.damping_min=1.0;p.damping_max=2.0;p.emission_shape=CPUParticles3D.EMISSION_SHAPE_RING;p.emission_ring_axis=Vector3.UP;p.emission_ring_radius=radius*0.6;p.emission_ring_inner_radius=radius*0.2;p.emission_ring_height=0.1;p.scale_amount_min=0.7;p.scale_amount_max=1.6
	var grow:=Curve.new();grow.add_point(Vector2(0,0.35));grow.add_point(Vector2(1,1));p.scale_amount_curve=grow;var fade:=Gradient.new();fade.set_color(0,Color(0.52,0.45,0.35,0.55));fade.set_color(1,Color(0.60,0.54,0.45,0.0));p.color_ramp=fade;var q:=QuadMesh.new();q.size=Vector2.ONE*radius*1.1;q.material=Art.CombatFX._soft(true);p.mesh=q;game.add_child(p);p.global_position=at+Vector3.UP*0.15;p.emitting=true;game.get_tree().create_timer(1.6).timeout.connect(func():if is_instance_valid(p):p.queue_free())

## Passos pesados e a chegada: quem se aproxima sente o chao antes de ver o golpe.
static func presence(game,m:Dictionary,distance:float)->void:
	if distance>70.0:m["visto"]=false;return
	var visual:Node3D=m.visual;var player:AnimationPlayer=visual.animation_player
	if visual.current in ["Walk","Run","Backpedal"] and player.is_playing() and player.current_animation_length>0.0:
		var half:=int(floor(player.current_animation_position/player.current_animation_length*2.0))
		if half!=int(m.get("passo",half)):stomp(game,visual.foot_position(half),m,0.55 if visual.current=="Walk" else 0.8)
		m["passo"]=half
	if distance<24.0+float(m.node.scale.y)*2.0 and not m.get("visto",false) and m.hp>0 and not game.menu:
		m["visto"]=true;announce(game,m)

static func announce(game,m:Dictionary)->void:
	var spec:Dictionary=SPECS.get(m.kind,{})
	if spec.is_empty():return
	m.visual.play_clip("Cast_Spell",0.25,true);m.action_wait=m.visual.animation_player.current_animation_length;stomp(game,m.node.global_position,m,1.3);_light(game,m.node.global_position+Vector3.UP*m.node.scale.y*1.3,Color(spec.color),8.0,1.6)
	if not is_instance_valid(game.ui):return
	var label:=Label.new();label.name="ChegadaDoChefe";label.text=spec.name.to_upper();label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;label.position=Vector2(140,168);label.size=Vector2(1000,70);label.mouse_filter=Control.MOUSE_FILTER_IGNORE;label.add_theme_font_size_override("font_size",44);label.add_theme_color_override("font_color",Color(spec.color).lerp(Color("fff1d0"),0.6));label.add_theme_color_override("font_outline_color",Color("0c0608"));label.add_theme_constant_override("outline_size",12);label.modulate.a=0.0;game.ui.add_child(label)
	var tw:Tween=label.create_tween();tw.tween_property(label,"modulate:a",1.0,0.5);tw.tween_interval(2.2);tw.tween_property(label,"modulate:a",0.0,0.9);tw.tween_callback(label.queue_free)

## Queda: dois tremores, o joelho e o corpo inteiro.
static func fall(game,m:Dictionary)->void:
	var at:Vector3=m.node.global_position
	for hit in [[0.55,1.0],[1.35,1.9]]:
		game.get_tree().create_timer(hit[0]).timeout.connect(func():
			if is_instance_valid(m.node) and m.hp<=0:stomp(game,at,m,hit[1]);dust(game,at,float(m.node.scale.y)*0.6,26))

## Preso no lugar: gira e ataca, mas nao anda.
static func held(m:Dictionary)->bool:return bool(SPECS.get(str(m.get("kind","")),{}).get("preso",false))

static func known(kind:String)->bool:return SPECS.has(kind) and Model.exists(kind)

static func phase_of(m:Dictionary)->int:
	var part:=float(m.hp)/maxf(1.0,float(m.get("max_hp",1)));return 2 if part<=0.34 else (1 if part<=0.67 else 0)

## Chamado a cada quadro com o chefe em combate. Devolve true se ele esta ocupado.
static func tick(game,m:Dictionary,dt:float)->bool:
	var spec:Dictionary=SPECS[m.kind];var phase:=phase_of(m)
	if phase>int(m.get("phase",0)):
		m["phase"]=phase;m["special"]=0.6;game.notice.text=spec.phases[phase-1]
		_light(game,m.node.global_position+Vector3.UP*2.5,Color(spec.color),7.0,0.6)
	m["special"]=float(m.get("special",4.0))-dt
	if m.special>0.0 or float(m.get("action_wait",0.0))>0.0:return false
	var n:=int(m.get("move",0));var list:Array=spec.moves;var move:Dictionary=list[n%list.size()];m["move"]=n+1
	m["special"]=float(spec.pause)*(1.0-0.2*phase)+move.aviso
	start(game,m,move,Color(spec.color));return true

static func start(game,m:Dictionary,move:Dictionary,color:Color)->void:
	var visual:Node3D=m.visual;var epoch:int=game.combat_epoch;var from:Vector3=m.node.global_position;var goal:Vector3=game.hero.global_position;var spots:Array=[]
	# O golpe no corpo termina junto com o aviso no chao.
	visual.play_clip("Slam",0.15,true);var hit:float=visual.strike_time("Slam");visual.animation_player.speed_scale=hit/float(move.aviso);m.action_wait=float(move.aviso)+0.9;game.notice.text=move.nome+"!"
	var size:float=move.get("raio",1.0)
	match move.forma:
		"circulo":spots.append([from,0.0,0.0])
		"marcas":
			spots.append([goal,0.0,0.0])
			for i in int(move.quantas)-1:
				var a:=randf()*TAU;spots.append([goal+Vector3(cos(a),0,sin(a))*randf_range(size*1.3,size*2.4),0.0,0.18*(i+1)])
		"linhas":
			var aim:=atan2(goal.x-from.x,goal.z-from.z);var many:int=move.quantas
			for i in many:spots.append([from,aim+((i-(many-1)*0.5)*(TAU/many if many>4 else 0.42)),0.0])
	for s in spots:_warn(game,m,move,s[0],s[1],float(move.aviso)+s[2],color,epoch)
	game.get_tree().create_timer(float(move.aviso)+0.5).timeout.connect(func():if is_instance_valid(visual) and is_instance_valid(visual.animation_player):visual.animation_player.speed_scale=1.0)

static func inside(move:Dictionary,at:Vector3,yaw:float,p:Vector3)->bool:
	var d:=Vector2(p.x-at.x,p.z-at.z)
	if move.forma!="linhas":return d.length()<=float(move.raio)
	var ahead:=Vector2(sin(yaw),cos(yaw));var along:=d.dot(ahead);return along>=0.0 and along<=float(move.comprimento) and absf(d.dot(Vector2(ahead.y,-ahead.x)))<=float(move.largura)*0.5+0.3

static func _warn(game,m:Dictionary,move:Dictionary,at:Vector3,yaw:float,wait:float,color:Color,epoch:int)->void:
	var line:bool=move.forma=="linhas";var node:=MeshInstance3D.new();node.name="AvisoDeChefe";node.mesh=_ground(game,at,yaw,Vector2(move.largura,move.comprimento) if line else Vector2.ONE*float(move.raio)*2.0,line)
	var mat:=ShaderMaterial.new();mat.shader=preload("res://scripts/bosses/boss_warning.gdshader");mat.set_shader_parameter("tint",color);mat.set_shader_parameter("line",1.0 if line else 0.0);node.material_override=mat;node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;game.add_child(node);node.global_position=at
	var tween:Tween=node.create_tween();tween.tween_method(func(v:float):mat.set_shader_parameter("fill",v),0.0,1.0,wait)
	tween.tween_callback(func():
		if game.menu or epoch!=game.combat_epoch or m.hp<=0 or m.stun>0:node.queue_free();return
		_burst(game,move,at,yaw,color,int(STYLE.get(m.kind,0)));stomp(game,at,m,1.0)
		if game.hp>0 and inside(move,at,yaw,game.hero.global_position):
			game.receive_enemy_attack(int(move.dano)))
	tween.tween_method(func(v:float):mat.set_shader_parameter("flash",v),1.0,0.0,0.35);tween.tween_callback(node.queue_free)

## Malha que acompanha o relevo, para o aviso nunca sumir dentro do morro.
static func _ground(game,at:Vector3,yaw:float,size:Vector2,line:bool)->ArrayMesh:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);var nx:=4 if line else 16;var nz:=20 if line else 16;var turn:=Basis(Vector3.UP,yaw)
	for j in nz+1:
		for i in nx+1:
			var u:=float(i)/nx;var v:=float(j)/nz;var p:=turn*Vector3((u-0.5)*size.x,0,v*size.y if line else (v-0.5)*size.y);var h:float=game.land_height(at.x+p.x,at.z+p.z)
			p.y=clampf((h if is_finite(h) else at.y)-at.y,-3.0,3.0)+0.14;st.set_uv(Vector2(u,v));st.set_normal(Vector3.UP);st.add_vertex(p)
	for j in nz:
		for i in nx:
			var a:=j*(nx+1)+i
			for k in [a,a+1,a+nx+1,a+1,a+nx+2,a+nx+1]:st.add_index(k)
	return st.commit()

static func _burst(game,move:Dictionary,at:Vector3,yaw:float,color:Color,style:=0)->void:
	_light(game,at+Vector3.UP*1.5,color,6.0,0.35)
	var points:Array=[at]
	if move.forma=="linhas":
		points.clear()
		for i in 4:points.append(at+Vector3(sin(yaw),0,cos(yaw))*float(move.comprimento)*(i+0.6)/4.2)
	for p in points:
		var h:float=game.land_height(p.x,p.z);var q:=Vector3(p.x,h if is_finite(h) else p.y,p.z);var wide:float=float(move.get("raio",1.9));ClassVFX.impact(game,q+Vector3.UP*0.5,color,"magic");Art.nova(game,q,wide,color,style,false)
		if move.forma=="circulo":Art.spikes(game,q,wide*0.96,color,6 if style==3 else style,46,2.3,1.0,0.45,0.35)
		else:Art.spikes(game,q,wide*0.8,color,style,14,2.4,1.1,0.22,0.05)
		Art.Water.react(game,q,style,wide,true)

static func _light(game,at:Vector3,color:Color,power:float,seconds:float)->void:
	var lamp:=OmniLight3D.new();lamp.light_color=color;lamp.light_energy=power;lamp.omni_range=14.0;game.add_child(lamp);lamp.global_position=at
	var tween:Tween=lamp.create_tween();tween.tween_property(lamp,"light_energy",0.0,seconds);tween.tween_callback(lamp.queue_free)
