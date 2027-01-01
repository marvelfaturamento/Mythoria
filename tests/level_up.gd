extends SceneTree
## Sobe de nivel dentro do jogo: o efeito nasce uma vez, cura e se remove so.
func _initialize()->void:call_deferred("run")
func run()->void:
	var g:Node=load(ProjectSettings.get_setting("application/run/main_scene")).instantiate();root.add_child(g)
	for i in 5:await process_frame
	g.sex="M";g.select(root.get_node("RaceDB").order.find("orc"));g.play()
	for i in 10:await process_frame
	g.hp=30.0;g.xp=(int(g.xp/100)+1)*100
	for i in 4:await process_frame
	var fx:Node=g.get_node_or_null("LevelUp");var bad:=0
	if not fx:bad+=1;printerr("FALHA: efeito nao apareceu")
	if g.hp<g.max_health()-1.0:bad+=1;printerr("FALHA: vida nao voltou")
	if not g.ui.get_node_or_null("LevelTitle"):bad+=1;printerr("FALHA: titulo nao apareceu")
	for i in 300:await process_frame
	if g.get_node_or_null("LevelUp"):bad+=1;printerr("FALHA: efeito ficou na cena")
	print("level_up: ","OK" if bad==0 else "%d falhas"%bad);quit(0 if bad==0 else 1)
