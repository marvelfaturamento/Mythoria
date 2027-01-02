extends SceneTree
## Aparencia: salva, aplica, desfaz e nao atrapalha equipamento nem punhos.
const Model:=preload("res://scripts/characters/character_model.gd")
const Look:=preload("res://scripts/characters/appearance.gd")
const Visuals:=preload("res://scripts/characters/equipment_visuals.gd")
var failures:=0
func check(ok:bool,text:String)->void:
	if not ok:failures+=1;printerr("FALHA: ",text)
func _initialize()->void:call_deferred("run")
func run()->void:
	var file:=ConfigFile.new();var look:=Look.blank();look.cabelo="Moicano";look.olhos=9;look.musculos=0.7;look.marca=3
	Look.write(file,"orc_M",look);check(Look.read(file,"orc_M")==look,"a escolha volta igual do arquivo");check(Look.read(file,"humano_F")==Look.blank(),"cada corpo guarda a sua")
	for who in [["humano","F"],["orc","M"],["velyriano","F"],["minotauro","F"],["corvo","M"],["kitsune","M"],["golem","M"]]:
		var m:=Model.new();root.add_child(m);check(m.setup(who[0],who[1]),"carrega %s"%who[0]);var key:String=who[0]+"_"+who[1]
		if who[0]=="golem": # corpo da arte: muda pele, olhos e porte; o cabelo nao existe
			check(Look.ready_for(m),"golem da arte e personalizavel");check(Look.hair_options(key)==["Original"] and not Look.can_dye(key),"golem nao tem penteados");Look.apply(m,look);check(m.look.cabelo==look.get("cabelo","Original"),"golem aceita a escolha");m.free();continue
		check(Look.ready_for(m),"%s e personalizavel"%key);var original:Mesh=m.model_mesh.mesh;var width:=_arm(m);var fist:=m.model_mesh.find_blend_shape_by_name(&"Punho_D")>=0
		var suit:={"Peitoral":{"name":"Teste","rarity":3,"class":0,"slot":"Peitoral"},"Capacete":{"name":"Teste","rarity":3,"class":0,"slot":"Capacete"}};Visuals.apply(m,suit,"Placas",who[0]);var pieces:=m.model_mesh.get_node("EquippedArmor").get_child_count();Visuals.apply(m,{},"Placas",who[0])
		for style in Look.hair_options(key):
			var pick:=Look.blank();pick.cabelo=style;pick.olhos=3;if not Look.beard_options(key).is_empty():pick.barba="Barba trançada"
			Look.apply(m,pick);var added:=m.skeleton.get_node_or_null("Penteado")
			check((added!=null)==(style not in ["Original","Careca","Raspado"]),"%s: penteado %s"%[key,style]);check(m.skeleton.get_node_or_null("Olhos")!=null,"%s: olhos"%key)
			if style!="Original" and not Look.info(key).scalp.is_empty():
				var mesh:=m.model_mesh.mesh as ArrayMesh;check(mesh.get_surface_count()==original.get_surface_count()+1,"%s: pele nova no lugar do cabelo"%key)
				var w:PackedFloat32Array=mesh.surface_get_arrays(mesh.get_surface_count()-1)[Mesh.ARRAY_WEIGHTS];var wide:int=w.size()/mesh.surface_get_arrays(mesh.get_surface_count()-1)[Mesh.ARRAY_VERTEX].size();var loose:=0
				for i in range(0,w.size(),wide):
					var sum:=0.0
					for k in wide:sum+=w[i+k]
					if absf(sum-1.0)>0.02:loose+=1
				check(loose==0,"%s: %d pontos da pele nova sem osso"%[key,loose])
			if added:
				var box:AABB=added.mesh.get_aabb();check(box.size.y<m.model_height*0.5 and box.size.x<m.model_height*0.4,"%s: %s do tamanho da cabeca"%[key,style])
				for v in added.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:if not v.is_finite():check(false,"%s: %s com ponto invalido"%[key,style]);break
		check((m.skeleton.get_node_or_null("Barba")!=null)==Look.has_beard(key),"%s: barba"%key)
		var strong:=Look.blank();strong.musculos=1.0;Look.apply(m,strong);check(_arm(m)>width*1.08,"%s: braco cresce (%.3f -> %.3f)"%[key,width,_arm(m)])
		check((m.model_mesh.find_blend_shape_by_name(&"Punho_D")>=0)==fist,"%s: mantem o punho fechado"%key)
		Visuals.apply(m,suit,"Placas",who[0]);check(m.model_mesh.get_node("EquippedArmor").get_child_count()==pieces,"%s: veste a mesma armadura no corpo forte"%key)
		Visuals.apply(m,{},"Placas",who[0]);Look.apply(m,Look.blank())
		check(m.skeleton.get_node_or_null("Penteado")==null and m.skeleton.get_node_or_null("Olhos")==null,"%s: volta ao original"%key);check(absf(_arm(m)-width)<0.0005,"%s: braco volta ao tamanho"%key);check(not m.model_mesh.get_meta("cabelo_cortado",false),"%s: cabelo volta"%key)
		m.free()
	print("appearance: ","OK" if failures==0 else "%d falhas"%failures);quit(0 if failures==0 else 1)

## Largura do braco esquerdo na metade, com as formas do corpo aplicadas.
func _arm(m:Node3D)->float:
	var actor:MeshInstance3D=m.model_mesh;var rig:Skeleton3D=m.skeleton;var S:=Model.SHARED;var data:=Visuals.geometry(rig,actor,"");var a:=rig.get_bone_global_rest(S.target_bone(rig,"LeftUpperArm")).origin;var b:=rig.get_bone_global_rest(S.target_bone(rig,"LeftLowerArm")).origin;var axis:=(b-a).normalized();var long:=a.distance_to(b);var sum:=0.0;var n:=0
	for s in data:
		for i in s.vertices.size():
			if s.names[i]!="LeftUpperArm":continue
			var p:Vector3=s.to_rig*s.vertices[i]-a;var t:=p.dot(axis)
			if absf(t/long-0.5)<0.15:sum+=(p-axis*t).length();n+=1
	return sum/maxi(1,n)
