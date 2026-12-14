class_name UiDangerBanner
extends UiBusWidget
## Aviso de perigo ativo (faixa-perigo, com o símbolo de perigo): sempre visível enquanto houver aviso.
## Cor da arte intocada; o texto é clareado e ganha contorno escuro para ler sobre o ocre.

const ICON_SIZE := Vector2(22, 22)
const ROW_GAP := 8.0
const LABEL_FONT := 19
const TEXT_COLOR := Color("#FFF7E6")
const OUTLINE_COLOR := Color("#101A30")
const OUTLINE_PX := 5

var label: Label
var _warnings: Dictionary = {}   # id -> {"kind": String, "left": float}


func _init() -> void:
	theme_type_variation = "HudDanger"
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UiHudArt.px(Vector2(ROW_GAP, 0)).x)
	add_child(row)
	row.add_child(UiHudArt.icon(UiHudArt.symbol("perigo"), ICON_SIZE))
	label = Label.new()
	label.add_theme_font_size_override("font_size", LABEL_FONT)
	label.add_theme_color_override("font_color", TEXT_COLOR)
	label.add_theme_color_override("font_outline_color", OUTLINE_COLOR)
	label.add_theme_constant_override("outline_size", OUTLINE_PX)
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
