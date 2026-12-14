class_name InputSetup
extends RefCounted
## Ações de entrada padrão (04-Combate). Criadas em código para permitir remapeamento.
## Movimento de combate: Espaço pula, Shift rola (esquiva), Ctrl dá o dash (também dois toques na direção).
## jump e dash também estão no [input] do project.godot, com as mesmas teclas.

const DEFAULTS := {
	"move_up": [KEY_W],
	"move_down": [KEY_S],
	"move_left": [KEY_A],
	"move_right": [KEY_D],
	"jump": [KEY_SPACE],
	"dodge": [KEY_SHIFT],
	"dash": [KEY_CTRL],
	"interact": [KEY_E],
	"echo": [KEY_V],
	"ability_q": [KEY_Q],
	"ability_r": [KEY_R],
	"ability_f": [KEY_F],
	"ability_c": [KEY_C],
	"awaken": [KEY_T],
	"inventory": [KEY_TAB],
	"pause": [KEY_ESCAPE],
	"attack": [MOUSE_BUTTON_LEFT],
	"guard": [MOUSE_BUTTON_RIGHT],
}


static func ensure_actions() -> void:
	for action in DEFAULTS.keys():
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for code in DEFAULTS[action]:
			InputMap.action_add_event(action, _make_event(action, code))


static func _make_event(action: String, code: int) -> InputEvent:
	if action == "attack" or action == "guard":
		var mb := InputEventMouseButton.new()
		mb.button_index = code
		return mb
	var key := InputEventKey.new()
	key.physical_keycode = code
	return key
