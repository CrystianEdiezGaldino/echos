class_name UiDangerBanner
extends UiBusWidget
## Aviso de perigo ativo (faixa-perigo, com o símbolo de perigo): sempre visível enquanto houver aviso.

const ICON_SIZE := Vector2(26, 26)

var label: Label
var _warnings: Dictionary = {}   # id -> {"kind": String, "left": float}


func _init() -> void:
	theme_type_variation = "HudDanger"
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UiHudArt.px(Vector2(10, 0)).x)
	add_child(row)
	row.add_child(UiHudArt.icon(UiHudArt.symbol("perigo"), ICON_SIZE))
	label = Label.new()
	row.add_child(label)
	visible = false


func _bind_signals() -> void:
	_on(&"danger_warning", _on_warning)
	_on(&"danger_cleared", _on_cleared)


func active_count() -> int:
	return _warnings.size()


func tick(delta: float) -> void:
	for id in _warnings.keys():
		_warnings[id]["left"] -= delta
		if _warnings[id]["left"] <= 0.0:
			_warnings.erase(id)
	_refresh()


func _process(delta: float) -> void:
	if not _warnings.is_empty():
		tick(delta)


func _on_warning(p_id: String, kind: String, _area: Dictionary, duration: float) -> void:
	_warnings[p_id] = {"kind": kind, "left": maxf(duration, 0.5)}
	_refresh()


func _on_cleared(p_id: String) -> void:
	_warnings.erase(p_id)
	_refresh()


func _refresh() -> void:
	visible = not _warnings.is_empty()
	if not visible:
		return
	var last_kind := ""
	for id in _warnings.keys():
		last_kind = str(_warnings[id]["kind"])
	label.text = "PERIGO · %s" % last_kind
