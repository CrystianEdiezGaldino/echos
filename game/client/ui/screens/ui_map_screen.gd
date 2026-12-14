class_name UiMapScreen
extends UiScreen
## Mapa de expedição: pinos sobre o mapa pintado + painel de detalhes. Tudo navegável por teclado.

const MAP_ASPECT := 0.625
const MAP_MIN_WIDTH := 440.0
const MAP_MAX_WIDTH := 900.0
const MAP_SIDE_RESERVED := 620.0
const MAP_HEIGHT_RESERVED := 200.0
const MAP_MIN_HEIGHT := 240.0
const PIN_BUTTON := Vector2(190, 118)
const PIN_TIP_Y := 100.0
const PLATE_TOP := 104.0
const PLATE_FONT_SIZE := 20
const HALO_SIZE := 170.0
const HALO_CENTER_Y := 40.0
const HALO_COLOR := Color("#FFD76A")
const HALO_TEXTURE_SIZE := 128
const DETAILS_WIDTH := 400.0
const DETAILS_RIBBON_WIDTH := 300.0
const DETAIL_LABEL_WIDTH := 300.0
const DETAIL_BUTTON_MIN := 240.0
const HINT_MAP := "Setas escolhem · Enter confirma · Esc volta"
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

var map_size: Vector2
var selected: Dictionary = {}
var pins: Dictionary = {}        # id -> Button
var halos: Dictionary = {}       # id -> TextureRect (halo dourado do pino escolhido)
var detail_labels: Dictionary = {}
var solo_button: Button
var group_button: Button


func _init() -> void:
	super._init("", Vector2(0, 0))
	map_size = map_size_for(available_size())
	panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	body.add_child(row)
	row.add_child(_build_map())
	row.add_child(_build_details())
	add_hint(HINT_MAP, true)
	_select(EXPEDITIONS[0])
	first_focus = pins["temple_tides"]


## Tamanho do mapa: cresce com a tela lógica e cabe ao lado do painel de detalhes.
static func map_size_for(available: Vector2) -> Vector2:
	var width := clampf(available.x - MAP_SIDE_RESERVED, MAP_MIN_WIDTH, MAP_MAX_WIDTH)
	var height := width * MAP_ASPECT
	var max_height := available.y - MAP_HEIGHT_RESERVED
	if height > max_height:
		height = maxf(max_height, MAP_MIN_HEIGHT)
		width = height / MAP_ASPECT
	return Vector2(width, height)


func _build_map() -> Control:
	var frame := PanelContainer.new()
	frame.theme_type_variation = "PaperPanel"
	var map := TextureRect.new()
	map.texture = UiTheme.full_texture("mapa/mapa-orla.png")
	map.custom_minimum_size = map_size
	map.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	map.stretch_mode = TextureRect.STRETCH_SCALE
	frame.add_child(map)
	for e in EXPEDITIONS:
		var pin := _make_pin(e)
		pin.position = (e["pos"] as Vector2) * map_size - Vector2(PIN_BUTTON.x * 0.5, PIN_TIP_Y)
		map.add_child(pin)
		pins[e["id"]] = pin
	return frame


func _make_pin(e: Dictionary) -> Button:
	var b := Button.new()
	b.icon = UiTheme.full_texture(_pin_file(e))
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	b.custom_minimum_size = PIN_BUTTON
	b.size = PIN_BUTTON
	b.tooltip_text = ("%s (bloqueado)" % e["name"]) if e["locked"] else e["name"]
	b.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	b.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
	b.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.focus_entered.connect(func() -> void: _select(e))
	b.pressed.connect(func() -> void:
		_select(e)
		if not e["locked"]:
			solo_button.grab_focus())
	var halo := _make_halo()
	b.add_child(halo)
	halos[e["id"]] = halo
	b.add_child(_make_plate(e))
	return b


func _pin_file(e: Dictionary) -> String:
	if e["locked"]:
		return "mapa/pino-bloqueado.png"
	return "mapa/pino-atual.png" if e.get("current", false) else "mapa/pino-aberto.png"


## Halo dourado suave atrás do pino; só aparece no pino escolhido (ou em foco).
func _make_halo() -> TextureRect:
	var halo := TextureRect.new()
	halo.texture = _halo_texture()
	halo.custom_minimum_size = Vector2(HALO_SIZE, HALO_SIZE)
	halo.size = Vector2(HALO_SIZE, HALO_SIZE)
	halo.position = Vector2((PIN_BUTTON.x - HALO_SIZE) * 0.5, HALO_CENTER_Y - HALO_SIZE * 0.5)
	halo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	halo.stretch_mode = TextureRect.STRETCH_SCALE
	halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	halo.show_behind_parent = true
	halo.visible = false
	return halo


static func _halo_texture() -> Texture2D:
	var grad := Gradient.new()
	grad.set_colors(PackedColorArray([Color(HALO_COLOR, 0.7), Color(HALO_COLOR, 0.0)]))
	grad.set_offsets(PackedFloat32Array([0.0, 1.0]))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = HALO_TEXTURE_SIZE
	tex.height = HALO_TEXTURE_SIZE
	return tex


## Plaquinha de papel com o nome do lugar: legível sobre qualquer ilha.
func _make_plate(e: Dictionary) -> PanelContainer:
	var plate := PanelContainer.new()
	plate.add_theme_stylebox_override("panel", UiTheme.flat(Color(UiTheme.PAPER, 0.92), UiTheme.BRASS, 2, 6, 6))
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.set_anchors_preset(Control.PRESET_CENTER_TOP)
	plate.grow_horizontal = Control.GROW_DIRECTION_BOTH
	plate.offset_top = PLATE_TOP
	var text_value: String = ("%s (bloqueado)" % e["name"]) if e["locked"] else str(e["name"])
	var label := UiScreen.text_label(text_value, PLATE_FONT_SIZE, UiTheme.INK, true)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_child(label)
	return plate


func _build_details() -> Control:
	var details := PanelContainer.new()
	details.theme_type_variation = "PaperPanel"
	details.custom_minimum_size = Vector2(DETAILS_WIDTH, 0)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	details.add_child(col)
	col.add_child(make_ribbon("Expedição", DETAILS_RIBBON_WIDTH))
	for key in ["name", "objective", "duration", "rewards", "claimed"]:
		var label := Label.new()
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size = Vector2(DETAIL_LABEL_WIDTH, 0)
		if key == "name":
			label.theme_type_variation = "TitleLabel"
		col.add_child(label)
		detail_labels[key] = label
	solo_button = _flow_button(col, "Solo", "solo")
	group_button = _flow_button(col, "Encontrar grupo", "group")
	var back := add_button("Voltar", func() -> void: navigate.emit("port"), col)
	back.custom_minimum_size = Vector2(maxf(DETAIL_BUTTON_MIN, button_text_width("Voltar")), BUTTON_SIZE.y)
	return details


func _flow_button(parent: Control, text: String, mode: String) -> Button:
	var b := add_button(text, func() -> void: _request(mode), parent)
	b.custom_minimum_size = Vector2(maxf(DETAIL_BUTTON_MIN, button_text_width(text)), BUTTON_SIZE.y)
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
	for id in halos.keys():
		(halos[id] as Control).visible = id == e["id"]
	_set_mode_buttons(e["locked"])


func _set_mode_buttons(locked: bool) -> void:
	if solo_button == null:
		return
	solo_button.disabled = locked
	group_button.disabled = locked
	solo_button.focus_mode = Control.FOCUS_NONE if locked else Control.FOCUS_ALL
	group_button.focus_mode = Control.FOCUS_NONE if locked else Control.FOCUS_ALL
