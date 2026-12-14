class_name UiEchoWidget
extends UiBusWidget
## Widget de V: duas cargas, histórico de 4 s e três resultados com texto e forma próprios.

const RESULT_SECONDS := 1.6
const READY_TEXT := "Eco pronto"
const NO_CHARGES_TEXT := "Sem cargas"
const SAFE_TEXT := "Ponto seguro"
const RESULT_TEXTS := {
	"no_history": "Sem histórico",
	"blocked": "Caminho bloqueado",
	"confirmed": "Eco confirmado",
	"no_charges": "Sem cargas",
	"already_active": "Eco já ativo",
}
const RESULT_SHAPES := {
	"no_history": "no_history",
	"blocked": "blocked",
	"confirmed": "check",
	"no_charges": "no_history",
	"already_active": "check",
}

var charges: int = 0
var history_seconds: float = 0.0
var safe_point: bool = false
var result: String = ""
var result_left: float = 0.0
var key_label: Label
var state_label: Label
var state_icon: UiShape
var history: UiMeter
var _charge_icons: Array[UiShape] = []


func _init() -> void:
	var col := VBoxContainer.new()
	add_child(col)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	col.add_child(row)
	key_label = Label.new()
	key_label.text = "V"
	row.add_child(key_label)
	for i in GameConst.ECHO_CHARGES:
		var icon := UiShape.new("echo_empty", GameConst.COLOR_ECHO, 26.0)
		_charge_icons.append(icon)
		row.add_child(icon)
	state_icon = UiShape.new("echo", GameConst.COLOR_ECHO, 24.0)
	state_icon.visible = false
	row.add_child(state_icon)
	state_label = Label.new()
	state_label.theme_type_variation = "HintLabel"
	state_label.custom_minimum_size = Vector2(170, 0)
	row.add_child(state_label)
	history = UiMeter.new(GameConst.COLOR_ECHO, Vector2(260, 14))
	history.ticks = int(GameConst.ECHO_SECONDS) - 1
	history.mark_fraction = GameConst.ECHO_MIN_REMAINING / GameConst.ECHO_SECONDS
	col.add_child(history)
	_refresh()


func _bind_signals() -> void:
	_on(&"echo_state_changed", _on_state)
	_on(&"echo_result", _on_result)
	var settings := UiTheme.settings_node()
	if settings != null and not settings.changed.is_connected(_on_setting):
		settings.changed.connect(_on_setting)


func state_text() -> String:
	if result != "":
		return RESULT_TEXTS.get(result, result)
	if safe_point and charges > 0:
		return SAFE_TEXT
	return READY_TEXT if charges > 0 else NO_CHARGES_TEXT


func tick(delta: float) -> void:
	if result_left <= 0.0:
		return
	result_left -= delta
	if result_left <= 0.0:
		result = ""
		_refresh()


func _process(delta: float) -> void:
	tick(delta)


func _on_state(p_id: String, p_charges: int, p_history: float, p_safe: bool) -> void:
	if not _is_local(p_id):
		return
	charges = p_charges
	history_seconds = p_history
	safe_point = p_safe
	_refresh()


func _on_result(p_id: String, p_result: String) -> void:
	if not _is_local(p_id):
		return
	result = p_result
	result_left = RESULT_SECONDS
	_refresh()


func _on_setting(key: String, _v: Variant) -> void:
	if key == "bindings":
		key_label.text = UiKeys.label("echo")


func _refresh() -> void:
	for i in _charge_icons.size():
		_charge_icons[i].set_kind("echo" if i < charges else "echo_empty", GameConst.COLOR_ECHO)
	history.set_values(history_seconds, GameConst.ECHO_SECONDS, "%.1f s" % history_seconds)
	state_label.text = state_text()
	state_icon.visible = result != ""
	if result != "":
		state_icon.set_kind(RESULT_SHAPES.get(result, "echo"), GameConst.COLOR_ECHO)
	elif safe_point:
		state_icon.visible = true
		state_icon.set_kind("time", GameConst.COLOR_TIME)
