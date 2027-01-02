extends SceneTree
## Porto de Veyra: a estrada chega ao cais, os pieres sustentam o heroi, a agua
## funda faz nadar, a corrente devolve do mar aberto e as casas ficam no seco.
const Shape:=preload("res://scripts/maps/coast/coast_shape.gd")
var failures:=0
func check(ok:bool,text:String)->void:
	if not ok:failures+=1;print("FALHA: ",text)
func _initialize()->void:call_deferred("run")
func run()->void:
	var g:Node=load("res://vale.tscn").instantiate();root.add_child(g);for i in 3:await process_frame
	if not g.forest or not g.world_expansion:print("port: mapa da floresta ausente, nada a testar");quit();return
	g.inventory_save_path="";g.sex="M";g.select(root.get_node("RaceDB").order.find("atlante"));g.play();for i in 5:await physics_frame
	check(g.port!=null,"o porto existe")
	var last:float=g.land_height(720,144)
	for i in range(1,120): # rampa continua da Fortaleza ao cais
		var t:=i/119.0*(Shape.ROAD.size()-1);var k:=mini(int(t),Shape.ROAD.size()-2);var p:Vector2=(Shape.ROAD[k] as Vector2).lerp(Shape.ROAD[k+1],t-k);var h:float=g.land_height(p.x,p.y)
		check(is_finite(h) and absf(h-last)<0.75,"degrau na estrada em %s: %.2f"%[p,h-last]);check(g.forest.river.depth_at(p)<=0.0,"estrada alagada em %s"%p);last=h
	for q in g.Port.HOUSES:check(g.land_height(q[0],q[1])>Shape.SEA+1.5,"casa na agua %s"%[q])
	for q in [Vector3(870,12,132),Vector3(896,12,137),Vector3(870,12,104),Vector3(866,12,162)]:
		var y:float=g.support_height(q,11.2);check(absf(y-10.75)<0.12,"pier em %s sustenta: %.2f"%[q,y])
	check(g.forest.river.depth_at(Vector2(880,145))>3.0,"bacia funda ao lado do cais");check(g.forest.river.depth_at(Vector2(960,110))>6.0,"mar aberto fundo")
	for q in g.Port.PIERS:check(g.forest.river.depth_at(q[1])>1.0,"ponta do pier sobre a agua %s"%q[1])
	# Cair na agua: nada; e no limite a corrente puxa de volta.
	g.hero.position=Vector3(930,8.0,130);for i in 30:g._physics_process(1.0/60.0) if g.has_method("_physics_process") else await physics_frame
	check(g.swimming,"nada no mar");g.hero.position=Vector3(Shape.LIMIT-6.0,7.6,120);var x0:float=g.hero.position.x
	for i in 120:await physics_frame
	check(g.hero.position.x<x0-1.0,"a corrente devolve (%.1f -> %.1f)"%[x0,g.hero.position.x])
	check(g.port.boats.size()>=10 and g.port.sailing.size()==2 and g.port.gulls.size()>=8,"navios e gaivotas")
	var before:Vector3=g.port.sailing[0].node.position;g.port.tick(1.0,Vector3(850,11,130));check(before.distance_to(g.port.sailing[0].node.position)>0.5,"o veleiro navega")
	print("port: ","OK" if failures==0 else "%d falhas"%failures);quit(0 if failures==0 else 1)
