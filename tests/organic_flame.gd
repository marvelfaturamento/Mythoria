extends SceneTree
const FX=preload("res://scripts/effects/magic_fx.gd")
func _initialize():call_deferred("run")
func run():
 var node=Node3D.new();root.add_child(node)
 var flame=FX.flame(node,Color("f2bd5a"),0.27,true)
 assert(flame.get_child_count()==5)
 assert(flame.find_children("*","CPUParticles3D",true,false).size()==1)
 var eye=FX.flame(node,Color("aa88ff"),0.065,false)
 assert(eye.get_child_count()==4)
 print("ORGANIC_FLAME_OK")
 quit()
