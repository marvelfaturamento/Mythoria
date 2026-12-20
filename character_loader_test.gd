extends Node3D

var character: Node3D

func _ready() -> void:
	var model_script=preload("res://scripts/characters/character_model.gd")
	character = model_script.new()
	add_child(character)
	character.setup("dragonide", "M")
	character.play(&"Idle")

func _process(delta: float) -> void:
	if character:
		$Camera3D.look_at(character.global_position + Vector3(0, 1.0, 0))
