extends SceneTree
## Um heroi anda sozinho: rua, porta, sala, cozinha, escada e quarto.
const City=preload("res://scripts/maps/city/stone_city.gd")
var bad:Array[String]=[]
func _initialize()->void:call_deferred("run")
func run()->void:
	var game=load("res://vale.tscn").instantiate();root.add_child(game);await process_frame
	if not game.forest or not game.stone_city:print("HOUSE_WALKTHROUGH_PULADO: floresta nao instalada");quit();return
	game.select(root.get_node("RaceDB").order.find("corvo"));await process_frame
	game.play();await process_frame
	var h:Array=City.HOUSES[0]
	var home:Transform3D=game.stone_city.global_transform*Transform3D(Basis(Vector3.UP,h[2]),Vector3(h[0],0,h[1]))
	var hero=game.hero
	hero.global_position=home*Vector3(0,0.3,9.0);hero.position.y=game.support_height(hero.position,hero.position.y+0.5);game.grounded=true;game.mobs=[]
	for step in [["porta",Vector3(0,0,5.2),0.2],["sala",Vector3(0,0,1.3),0.2],["cozinha",Vector3(2.9,0,1.25),0.2],["pe da escada",Vector3(3.0,0,-1.9),0.2],["canto",Vector3(4.75,0,-1.95),0.2],["degrau",Vector3(4.75,0,-3.35),0.2],["alto da escada",Vector3(0.1,0,-3.4),3.86],["corredor",Vector3(-2.9,0,-2.7),3.86],["quarto",Vector3(-2.9,0,0.0),3.86]]:
		var goal:Vector3=home*step[1];var left:=420
		while left>0:
			var d:Vector3=(goal-hero.global_position)*Vector3(1,0,1)
			if d.length()<0.38:break
			game.yaw=atan2(-d.x,-d.z);game.face=game.yaw;game.auto_run=true
			await process_frame;left-=1
		game.auto_run=false
		var y:float=(home.affine_inverse()*hero.global_position).y
		print(step[0]," altura %.2f"%y," ok" if left>0 else " TRAVOU")
		if left<=0:bad.append("travou em "+str(step[0]));break
		if absf(y-float(step[2]))>0.75:bad.append("altura errada em %s: %.2f"%[step[0],y])
	for b in bad:print("ERRO ",b)
	print("HOUSE_WALKTHROUGH_OK" if bad.is_empty() else "FALHAS")
	quit(0 if bad.is_empty() else 1)
