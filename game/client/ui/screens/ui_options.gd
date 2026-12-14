class_name UiOptions
extends UiScreen
## Opções: acessibilidade, áudio e remapeamento. Cada mudança vai para Settings e é salva.

signal closed

const TOGGLES := [
	["high_contrast", "Alto contraste"],
	["reduce_flashes", "Menos flashes"],
	["reduce_camera_motion", "Menos movimento de câmera"],
	["hold_to_toggle", "Alternar em vez de segurar"],
	["subtitles", "Legendas"],
]
const SLIDERS := [
	["ui_scale", "Escala da interface", 0.8, 1.5, 0.05],
	["camera_shake", "Tremor de câmera", 0.0, 1.0, 0.1],
	["volume_music", "Volume da música", 0.0, 1.0, 0.05],
	["volume_voice", "Volume das vozes", 0.0, 1.0, 0.05],
	["volume_sfx", "Volume dos efeitos", 0.0, 1.0, 0.05],
]
const REMAP := [
	["move_up", "Mover para cima"], ["move_down", "Mover para baixo"],
	["move_left", "Mover para a esquerda"], ["move_right", "Mover para a direita"],
	["dodge", "Esquiva"], ["interact", "Interagir"], ["echo", "Eco"],
	["ability_q", "Técnica Q"], ["ability_r", "Técnica R"], ["ability_f", "Técnica F"],
	["ability_c", "Técnica C"], ["awaken", "Despertar"], ["inventory", "Inventário"],
	["pause", "Pausa"], ["attack", "Ataque"], ["guard", "Defesa"],
]
const LISTENING_TEXT := "Pressione uma tecla…"

var settings: Node
var toggles: Dictionary = {}       # chave -> CheckButton
var sliders: Dictionary = {}       # chave -> HSlider
var slider_labels: Dictionary = {} # chave -> Label
var remap_buttons: Dictionary = {} # ação -> Button
var listening: String = ""
var scroll: ScrollContainer
var _list: VBoxContainer


func _init() -> void:
	super._init("Opções", Vector2(760, 0))
	settings = UiTheme.settings_node()
	scroll = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(700, 400)
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 8)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	_add_heading("Acessibilidade e vídeo")
	for t in TOGGLES:
		_add_toggle(t[0], t[1])
	for s in SLIDERS.slice(0, 2):
		_add_slider(s[0], s[1], s[2], s[3], s[4])
	_add_heading("Áudio")
	for s in SLIDERS.slice(2):
		_add_slider(s[0], s[1], s[2], s[3], s[4])
	_add_heading("Controles · Enter troca a tecla, Esc cancela")
	for r in REMAP:
		_add_remap(r[0], r[1])
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	body.add_child(row)
	var reset := add_button("Restaurar padrões", _on_reset, row)
	reset.custom_minimum_size = Vector2(240, 48)
	var back := add_button("Voltar", func() -> void: closed.emit(), row)
	back.custom_minimum_size = Vector2(160, 48)
	first_focus = toggles["high_contrast"]


func _add_heading(text: String) -> void:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = "TitleLabel"
	label.add_theme_font_size_override("font_size", 22)
	_list.add_child(label)


func _row(text: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var label := Label.new()
	label.text = text
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	_list.add_child(row)
	return row


func _value(key: String) -> Variant:
	return UiTheme.setting(key, null)


func _add_toggle(key: String, text: String) -> void:
	var check := CheckButton.new()
	check.button_pressed = bool(_value(key))
	check.toggled.connect(func(on: bool) -> void: _commit(key, on))
	_row(text).add_child(check)
	toggles[key] = check


func _add_slider(key: String, text: String, lo: float, hi: float, step: float) -> void:
	var slider := HSlider.new()
	slider.min_value = lo
	slider.max_value = hi
	slider.step = step
	slider.custom_minimum_size = Vector2(260, 28)
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.value = float(_value(key))
	var value_label := Label.new()
	value_label.custom_minimum_size = Vector2(110, 0)
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var row := _row(text)
	row.add_child(slider)
	row.add_child(value_label)
	sliders[key] = slider
	slider_labels[key] = value_label
	_refresh_slider_label(key)
	slider.value_changed.connect(func(v: float) -> void:
		_commit(key, v)
		_refresh_slider_label(key))


func _refresh_slider_label(key: String) -> void:
	var v := (sliders[key] as HSlider).value
	var text := "%d%%" % int(round(v * 100.0))
	if key == "camera_shake" and v <= 0.001:
		text = "Zero"
	(slider_labels[key] as Label).text = text


func _add_remap(action: String, text: String) -> void:
	var b := Button.new()
	b.custom_minimum_size = Vector2(200, 40)
	b.pressed.connect(func() -> void: _begin_listen(action))
	_row(text).add_child(b)
	remap_buttons[action] = b
	_refresh_remap()


func _refresh_remap() -> void:
	for action in remap_buttons.keys():
		(remap_buttons[action] as Button).text = LISTENING_TEXT if action == listening else UiKeys.label(action)


func _begin_listen(action: String) -> void:
	listening = action
	_refresh_remap()


func _input(event: InputEvent) -> void:
	if listening == "" or not is_visible_in_tree() or event.is_echo():
		return
	var key := event as InputEventKey
	var mouse := event as InputEventMouseButton
	if key == null and mouse == null:
		return
	if (key != null and not key.pressed) or (mouse != null and not mouse.pressed):
		return
	get_viewport().set_input_as_handled()
	if key != null and key.physical_keycode == KEY_ESCAPE:
		listening = ""
	elif settings != null and settings.rebind(listening, event):
		settings.save_settings()
		listening = ""
	_refresh_remap()


func _commit(key: String, value: Variant) -> void:
	if settings == null:
		return
	settings.set_value(key, value)
	settings.save_settings()


func _on_reset() -> void:
	if settings == null:
		return
	settings.reset_defaults()
	settings.save_settings()
	for key in toggles.keys():
		(toggles[key] as CheckButton).set_pressed_no_signal(bool(_value(key)))
	for key in sliders.keys():
		(sliders[key] as HSlider).set_value_no_signal(float(_value(key)))
		_refresh_slider_label(key)
	listening = ""
	_refresh_remap()
