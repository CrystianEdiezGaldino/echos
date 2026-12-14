class_name UiInteractPrompt
extends UiBusWidget
## Prompt de E: tecla, ação e nome do alvo; barra de progresso e aviso de interrupção.

const NOTICE_SECONDS := 1.8
const CANCEL_TEXT := "Interrompido: alvo fora de alcance"

var target_id: String = ""
var action_text: String = ""
var target_name: String = ""
var notice_left: float = 0.0
var key_label: Label
var action_label: Label
var name_label: Label
var progress: UiMeter
var notice_label: Label
var _row: HBoxContainer


func _init() -> void:
	var col := VBoxContainer.new()
	_add_child(col)
	var row := HBoxContainer.new()
	_row = row
	row.add_theme_constant_override("separation", 12)
	col.add_child(row)
	key_label = Label.new()
	key_label.custom_minimum_size = Vector2(40, 40)
	key_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	key_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	key_label.add_theme_stylebox_override("normal", UiTheme.flat(UiTheme.PAPER, UiTheme.BRASS, 2, 6, 4))
	key_label.add_theme_color_override("font_color", UiTheme.INK)
	key_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0))
	row.add_child(key_label)
	var texts := VBoxContainer.new()
	row.add_child(texts)
	action_label = Label.new()
	texts.add_child(action_label)
	name_label = Label.new()
	name_label.theme_type_variation = "HintLabel"
	texts.add_child(name_label)
	progress = UiMeter.new(GameConst.COLOR_TIME, Vector2(200, 12))
	progress.visible = false
	col.add_child(progress)
	notice_label = Label.new()
	notice_label.theme_type_variation = "HintLabel"
	notice_label.add_theme_color_override("font_color", GameConst.COLOR_DANGER)
	notice_label.visible = false
	col.add_child(notice_label)
	visible = false


func _ready() -> void:
	refresh_key()


func _bind_signals() -> void:
	_on(&"interact_target_changed", _on_target_changed)
	_on(&"interact_progress", _on_progress)
	var settings := UiTheme.settings_node()
	if settings != null and not settings.changed.is_connected(_on_setting):
		settings.changed.connect(_on_setting)


func refresh_key() -> void:
	key_label.text = UiKeys.label("interact")


func prompt_text() -> String:
	return "[%s] %s · %s" % [key_label.text, action_text, target_name]


func tick(delta: float) -> void:
	if notice_left > 0.0:
		notice_left -= delta
		if notice_left <= 0.0:
			notice_label.visible = false
			visible = target_id != ""


func _process(delta: float) -> void:
	tick(delta)


func _on_target_changed(p_id: String, p_action: String, p_name: String) -> void:
	if p_id != target_id:
		progress.visible = false
	target_id = p_id
	action_text = p_action
	target_name = p_name
	action_label.text = p_action
	name_label.text = p_name
	_row.visible = p_id != ""
	visible = p_id != "" or notice_left > 0.0
	refresh_key()


func _on_progress(p_id: String, p_value: float) -> void:
	if p_value < 0.0:
		progress.visible = false
		notice_label.text = CANCEL_TEXT
		notice_label.visible = true
		notice_left = NOTICE_SECONDS
		visible = true
		return
	if p_id != target_id:
		return
	progress.visible = p_value > 0.0
	progress.set_values(p_value, 1.0)


func _on_setting(key: String, _v: Variant) -> void:
	if key == "bindings":
		refresh_key()
