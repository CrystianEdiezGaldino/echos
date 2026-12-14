class_name UiMapScreen
extends UiScreen
## Mapa de expedição: pinos sobre o mapa pintado + painel de detalhes. Tudo navegável por teclado.

const MAP_SIZE := Vector2(660, 412)
const PIN_BUTTON := Vector2(150, 84)
const EXPEDITIONS := [
	{"id": "temple_tides", "name": "Templo das Marés", "pos": Vector2(0.14, 0.26), "locked": false,
		"objective": "Ative os três altares", "duration": "5 min · grupo de 1 a 4", "shells": 40, "fragments": 2, "claimed": "1 de 3"},
	{"id": "port_seven_sails", "name": "Porto das Sete Velas", "pos": Vector2(0.36, 0.5), "locked": false, "current": true,
		"objective": "Ponto de partida das expedições", "duration": "sem tempo", "shells": 0, "fragments": 0, "claimed": "—"},
	{"id": "shell_coast", "name": "Costa das Conchas", "pos": Vector2(0.66, 0.74), "locked": false,
		"objective": "Recupere as conchas perdidas", "duration": "8 min · grupo de 1 a 4", "shells": 60, "fragments": 3, "claimed": "0 de 3"},
	{"id": "salt_cliffs", "name": "Falésias do Sal", "pos": Vector2(0.72, 0.22), "locked": true,
		"objective": "Bloqueado: conclua o Templo das Marés", "duration": "—", "shells": 0, "fragments": 0, "claimed": "—"},
	{"id": "lighthouse", "name": "Farol", "pos": Vector2(0.9, 0.52), "locked": true,
		"objective": "Bloqueado: conclua a Costa das Conchas", "duration": "—", "shells": 0, "fragments": 0, "claimed": "—"},
]

var selected: Dictionary = {}
var pins: Dictionary = {}        # id -> Button
var detail_labels: Dictionary = {}
var solo_button: Button
var group_button: Button


func _init() -> void:
	super._init("", Vector2(0, 0))
	panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	body.add_child(row)
	row.add_child(_build_map())
	row.add_child(_build_details())
	_select(EXPEDITIONS[0])
	first_focus = pins["temple_tides"]


func _build_map() -> Control:
	var frame := PanelContainer.new()
	frame.theme_type_variation = "PaperPanel"
	var map := TextureRect.new()
	map.texture = UiTheme.half_texture("mapa/mapa-orla.png")
	map.custom_minimum_size = MAP_SIZE
	map.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	map.stretch_mode = TextureRect.STRETCH_SCALE
	frame.add_child(map)
	for e in EXPEDITIONS:
		var pin := _make_pin(e)
		pin.position = (e["pos"] as Vector2) * MAP_SIZE - Vector2(PIN_BUTTON.x * 0.5, 22.0)
		map.add_child(pin)
		pins[e["id"]] = pin
	return frame


func _make_pin(e: Dictionary) -> Button:
	var b := Button.new()
	var file := "mapa/pino-bloqueado.png" if e["locked"] else ("mapa/pino-atual.png" if e.get("current", false) else "mapa/pino-aberto.png")
	b.icon = UiTheme.half_texture(file)
	b.text = ("%s (bloqueado)" % e["name"]) if e["locked"] else e["name"]
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.custom_minimum_size = PIN_BUTTON
	b.size = PIN_BUTTON
	b.add_theme_font_size_override("font_size", UiTheme.FONT_SIZE_SMALL)
	b.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	b.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
	b.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
	b.add_theme_stylebox_override("focus", UiTheme.flat(Color(UiTheme.PAPER, 0.35), UiTheme.HC_FOCUS, 4, 8, 0))
	for col in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
		b.add_theme_color_override(col, UiTheme.INK)
	b.add_theme_constant_override("outline_size", 0)
	b.focus_entered.connect(func() -> void: _select(e))
	b.pressed.connect(func() -> void:
		_select(e)
		if not e["locked"]:
			solo_button.grab_focus())
	return b


func _build_details() -> Control:
	var details := PanelContainer.new()
	details.theme_type_variation = "PaperPanel"
	details.custom_minimum_size = Vector2(340, 0)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	details.add_child(col)
	col.add_child(make_ribbon("Expedição"))
	for key in ["name", "objective", "duration", "rewards", "claimed"]:
		var label := Label.new()
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size = Vector2(280, 0)
		if key == "name":
			label.theme_type_variation = "TitleLabel"
			label.add_theme_font_size_override("font_size", 24)
		col.add_child(label)
		detail_labels[key] = label
	solo_button = _flow_button(col, "Solo", "solo")
	group_button = _flow_button(col, "Encontrar grupo", "group")
	var back := add_button("Voltar", func() -> void: navigate.emit("port"), col)
	back.custom_minimum_size = Vector2(200, 44)
	return details


func _flow_button(parent: Control, text: String, mode: String) -> Button:
	var b := add_button(text, func() -> void: _request(mode), parent)
	b.custom_minimum_size = Vector2(240, 48)
	return b


func _request(mode: String) -> void:
	if selected.is_empty() or selected["locked"]:
		return
	action.emit("expedition_selected", {"expedition_id": selected["id"], "mode": mode, "name": selected["name"]})
	navigate.emit("confirm")


func _select(e: Dictionary) -> void:
	selected = e
	detail_labels["name"].text = e["name"]
	detail_labels["objective"].text = "Objetivo: %s" % e["objective"]
	detail_labels["duration"].text = "Duração: %s" % e["duration"]
	detail_labels["rewards"].text = "Recompensas: %d conchas · %d fragmentos" % [e["shells"], e["fragments"]]
	detail_labels["claimed"].text = "Já recebido hoje: %s" % e["claimed"]
	var locked: bool = e["locked"]
	if solo_button != null:
		solo_button.disabled = locked
		group_button.disabled = locked
		solo_button.focus_mode = Control.FOCUS_NONE if locked else Control.FOCUS_ALL
		group_button.focus_mode = Control.FOCUS_NONE if locked else Control.FOCUS_ALL
