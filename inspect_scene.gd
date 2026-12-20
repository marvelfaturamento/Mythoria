extends SceneTree
func _init():
 var s=load("res://assets/Mythoria_dragonide_M_Rig.glb") as PackedScene
 var n=s.instantiate()
 n.print_tree()
 quit()

