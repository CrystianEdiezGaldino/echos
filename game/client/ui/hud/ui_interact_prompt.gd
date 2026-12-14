class_name UiInteractPrompt
extends UiBusWidget
## Prompt de E (aviso-interacao): tecla no poço da arte, ação e nome do alvo; barra de progresso
## (aviso-progresso) e aviso de interrupção.

const NOTICE_SECONDS := 1.8
const CANCEL_TEXT := "Interrompido: alvo fora de alcance"
const KEY_SIZE := Vector2(36, 24)
const KEY_FONT := 17
const PROGRESS_SIZE := Vector2(150, 14)   # dentro da coluna de texto: a tecla fica centrada no poço
const PROGRESS_CHANNEL := Rect2(0.035, 0.25, 0.93, 0.5)
const NOTICE_COLOR := Color("#F0A08F")
const KEY_GAP := 10.0
const ROW_GAP := 6.0    # entre a linha da tecla e o aviso de interrupção

var target_id: String = ""
var action_text: String = ""
var target_name: String = ""
var notice_left: float = 0.0
var key_label: Label
var action_label: Label
var name_label: Label
var progress: UiArtMeter
var notice_label: Label
var _row: HBoxContainer


func _init() -> void:
	theme_type_variation = "HudPrompt"
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", UiHudArt.px(Vector2(0, ROW_GAP)).y)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(col)
	_row = HBoxContainer.new()
	_row.add_theme_constant_override("separation", UiHudArt.px(Vector2(KEY_GAP, 0)).x)
	col.add_child(_row)
	key_label = Label.new()
	key_label.custom_minimum_size = UiHudArt.px(KEY_SIZE)
	key_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	key_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	key_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	key_label.add_theme_font_size_override("font_size", KEY_FONT)
	_row.add_child(key_label)
	var texts := VBoxContainer.new()
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_row.add_child(texts)
	action_label = Label.new()
	texts.add_child(action_label)
	name_label = Label.new()
	name_label.theme_type_variation = "HintLabel"
	texts.add_child(name_label)
	progress = UiArtMeter.new("aviso-progresso", "aviso-progresso-trilho", UiHudArt.px(PROGRESS_SIZE), PROGRESS_CHANNEL)
	progress.visible = false
	texts.add_child(progress)
	notice_label = Label.new()
	notice_label.add_theme_color_override("font_color", NOTICE_COLOR)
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
