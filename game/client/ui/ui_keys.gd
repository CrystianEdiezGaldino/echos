class_name UiKeys
extends RefCounted
## Texto curto da tecla ligada a uma ação (reflete remapeamento).


static func label(action: String) -> String:
	if not InputMap.has_action(action):
		return "?"
	for ev in InputMap.action_get_events(action):
		var text := describe_event(ev)
		if text != "":
			return text
	return "—"


static func describe_event(ev: InputEvent) -> String:
	if ev is InputEventKey:
		var code: int = ev.physical_keycode if ev.physical_keycode != 0 else ev.keycode
		return OS.get_keycode_string(code)
	if ev is InputEventMouseButton:
		match ev.button_index:
			MOUSE_BUTTON_LEFT: return "Mouse E"
			MOUSE_BUTTON_RIGHT: return "Mouse D"
			MOUSE_BUTTON_MIDDLE: return "Mouse M"
		return "Mouse %d" % ev.button_index
	return ""
