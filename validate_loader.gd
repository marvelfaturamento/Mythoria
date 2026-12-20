extends SceneTree
func _init():
 var s=load("res://character_loader_test.tscn")
 var n=s.instantiate()
 root.add_child(n)
 await process_frame
 print("CHARACTER_LOADER_OK", n.character != null, n.character.skeleton != null, n.character.anim != null, n.character._names.size())
 quit()
