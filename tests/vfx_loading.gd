extends SceneTree
## godot --headless --path . --script tests/vfx_loading.gd
## Um .tscn pode existir e ainda assim falhar porque o som/textura que ele
## referencia nao foi importado. Carregar e instanciar e a unica prova.
const VFX := preload("res://scripts/effects/class_vfx.gd")

func _initialize(): call_deferred("run")

func run():
	var broken: Array[String] = []
	for key in VFX.PATHS:
		var node := VFX.instance(key)
		if node: node.free()
		else: broken.append(key)
	VFX.scenes.clear()
	if not broken.is_empty():
		push_error("Efeitos sem importacao: "+", ".join(broken)+". Rode Jogar.cmd ou godot --import.")
		quit(1)
		return
	print("VFX_LOADING_OK: ",VFX.PATHS.size())
	quit()
