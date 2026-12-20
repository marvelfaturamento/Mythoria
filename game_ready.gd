extends Node3D

@onready var hero: Node3D = $Dragonide
var anim: AnimationPlayer
var elapsed := 0.0

func _ready() -> void:
	anim = hero.find_child("AnimationPlayer", true, false)
	if anim:
		var names := anim.get_animation_list()
		for preferred in ["Idle", "idle", "Walk", "Run"]:
			if preferred in names:
				anim.play(preferred)
				break

func _process(delta: float) -> void:
	elapsed += delta
	if anim and not anim.is_playing():
		anim.play("Idle") if "Idle" in anim.get_animation_list() else anim.play()
	$Camera3D.look_at(hero.global_position + Vector3(0, 1.1, 0))
