class_name UiAbilitySlot
extends Control
## Um botão de técnica: tecla no canto, recarga numérica no centro, preenchimento sobe ao carregar.

var slot: String
var action: String
var cooldown: float = 0.0
var max_cooldown: float = 0.0
var expanded: bool = false
var center_text: String = ""
var key_text: String = ""


func _init(p_slot: String = "q", p_action: String = "ability_q") -> void:
	slot = p_slot
	action = p_action
	custom_minimum_size = UiAbilityBar.SLOT_SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	refresh_key()


func refresh_key() -> void:
	key_text = UiKeys.label(action)
	queue_redraw()


func set_cooldown(left: float, max_seen: float) -> void:
	cooldown = left
	max_cooldown = max_seen
	center_text = "" if left <= 0.0 else ("%.1f" % left if left < 10.0 else "%d" % int(ceil(left)))
	queue_redraw()


func set_expanded(value: bool) -> void:
	expanded = value
	custom_minimum_size = Vector2(UiAbilityBar.T_READY_WIDTH if value else UiAbilityBar.SLOT_SIZE.x, UiAbilityBar.SLOT_SIZE.y)
	queue_redraw()


func _draw() -> void:
	var ready := cooldown <= 0.0
	var rect := Rect2(Vector2.ZERO, size)
	draw_rect(rect, UiTheme.INDIGO_PANEL)
	if not ready and max_cooldown > 0.0:
		var h := size.y * clampf(cooldown / max_cooldown, 0.0, 1.0)
		draw_rect(Rect2(0, size.y - h, size.x, h), Color(0, 0, 0, 0.55))
	var border := GameConst.COLOR_TIME if expanded else (UiTheme.BRASS if ready else Color(UiTheme.BRASS, 0.45))
	draw_rect(rect.grow(-1.0), border, false, 4.0 if expanded else 2.0)
	var font := get_theme_default_font()
	var fs := UiTheme.FONT_SIZE_SMALL
	draw_string(font, Vector2(6, 17), key_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UiTheme.CREAM)
	if center_text != "":
		draw_string_outline(font, Vector2(0, size.y * 0.72), center_text, HORIZONTAL_ALIGNMENT_CENTER, size.x, UiTheme.FONT_SIZE, 4, UiTheme.INDIGO)
		draw_string(font, Vector2(0, size.y * 0.72), center_text, HORIZONTAL_ALIGNMENT_CENTER, size.x, UiTheme.FONT_SIZE, Color.WHITE)
	elif expanded:
		draw_string(font, Vector2(0, size.y * 0.72), "Pronto", HORIZONTAL_ALIGNMENT_CENTER, size.x, UiTheme.FONT_SIZE, GameConst.COLOR_TIME)
