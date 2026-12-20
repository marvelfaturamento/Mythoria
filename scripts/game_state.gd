extends Node
## Estado global do jogo (autoload "GameState") e registro dos controles.
## Os controles são registrados por código para facilitar a remapeação futura.

var selected_race: String = "dragonide"
var selected_sex: String = "M"

const DEFAULT_KEYS := {
	"move_forward": KEY_W,
	"move_back": KEY_S,
	"move_left": KEY_A,
	"move_right": KEY_D,
	"jump": KEY_SPACE,
	"sprint": KEY_SHIFT,
	"target_next": KEY_TAB,
	"interact": KEY_E,
	"inventory": KEY_I,
	"character_info": KEY_C,
	"map": KEY_M,
	"bag": KEY_B,
	"menu": KEY_ESCAPE,
}


func _ready() -> void:
	register_default_inputs()


func register_default_inputs() -> void:
	for action in DEFAULT_KEYS:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		var ev := InputEventKey.new()
		ev.physical_keycode = DEFAULT_KEYS[action]
		InputMap.action_add_event(action, ev)
