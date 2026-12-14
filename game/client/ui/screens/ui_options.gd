class_name UiOptions
extends UiScreen
## Opções em abas: acessibilidade e vídeo, áudio e controles. Cada mudança vai para Settings e é salva.

signal closed

const TOGGLES := [
	["high_contrast", "Alto contraste"],
	["reduce_flashes", "Menos flashes"],
	["reduce_camera_motion", "Menos movimento de câmera"],
	["hold_to_toggle", "Alternar em vez de segurar"],
	["subtitles", "Legendas"],
	["relogio_calmo", "Relógio calmo"],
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
	["jump", "Pulo"], ["dodge", "Rolamento (esquiva)"], ["dash", "Dash"],
	["interact", "Interagir"], ["echo", "Eco"],
	["ability_q", "Técnica Q"], ["ability_r", "Técnica R"], ["ability_f", "Técnica F"],
	["ability_c", "Técnica C"], ["awaken", "Despertar"], ["inventory", "Inventário"],
	["pause", "Pausa"], ["attack", "Ataque"], ["guard", "Defesa"],
]
const PAGE_TITLES := ["Acessibilidade", "Áudio", "Controles"]
const LISTENING_TEXT := "Pressione uma tecla…"
const HINT_OPTIONS := "Setas escolhem · Enter confirma · Esc volta"
const PANEL_WIDTH := 860.0
const SCROLL_WIDTH := 740.0
const SCROLL_MIN_HEIGHT := 220.0
const SCROLL_MAX_HEIGHT := 480.0
const SCROLL_RESERVED_HEIGHT := 380.0
const PAGE_SEPARATION := 10
const ROW_HEIGHT := 56
const ROW_SEPARATION := 16
const SLIDER_WIDTH := 380.0
const SLIDER_HEIGHT := 40.0
const VALUE_WIDTH := 110.0
const VALUE_MARGIN_RIGHT := 14
const REMAP_WIDTH := 260.0
const REMAP_HEIGHT := 48.0
const TAB_WIDTH := 240.0
const TAB_ACTIVE_BORDER := 3
const TAB_ACTIVE_RADIUS := 8
const HEADING_SIZE := 26
const OPTION_LABEL_SIZE := 22

var settings: Node
var toggles: Dictionary = {}       # chave -> CheckButton
var sliders: Dictionary = {}       # chave -> HSlider
var slider_labels: Dictionary = {} # chave -> Label
var remap_buttons: Dictionary = {} # ação -> Button
var listening: String = ""
var scroll: ScrollContainer
var pages: Array = []              # VBoxContainer por aba
var tabs: Array = []               # Button por aba


func _init() -> void:
	super._init("Opções", Vector2(UiScreen.fit_width(PANEL_WIDTH), 0))
	settings = UiTheme.settings_node()
	body.add_child(_build_tabs())
	scroll = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(SCROLL_WIDTH, _scroll_height())
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", PAGE_SEPARATION)
	scroll.add_child(content)
	for page in [_page_video(), _page_audio(), _page_controls()]:
		content.add_child(page)
		pages.append(page)
	_show_page(0)
	_build_footer()
	add_hint(HINT_OPTIONS)
	first_focus = toggles["high_contrast"]


static func _scroll_height() -> float:
	return clampf(UiScreen.available_size().y - SCROLL_RESERVED_HEIGHT, SCROLL_MIN_HEIGHT, SCROLL_MAX_HEIGHT)


func _build_tabs() -> Control:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	var group := ButtonGroup.new()
	for i in PAGE_TITLES.size():
		var tab := add_button(PAGE_TITLES[i], func() -> void: _show_page(i), row)
		tab.toggle_mode = true
		tab.button_group = group
		tab.custom_minimum_size = Vector2(TAB_WIDTH, ROW_HEIGHT)
		_style_tab(tab)
		tabs.append(tab)
	return row


## Aba ativa vira um bloco de papel com tinta escura, para não se confundir com as abas azuis.
func _style_tab(tab: Button) -> void:
	var active := UiTheme.flat(UiTheme.PAPER, UiTheme.BRASS, TAB_ACTIVE_BORDER, TAB_ACTIVE_RADIUS, 6)
	tab.add_theme_stylebox_override("pressed", active)
	tab.add_theme_stylebox_override("hover_pressed", active)
	tab.add_theme_color_override("font_pressed_color", UiTheme.INK)
	tab.add_theme_color_override("font_hover_pressed_color", UiTheme.INK)


func _show_page(index: int) -> void:
	for i in pages.size():
		(pages[i] as Control).visible = i == index
	(tabs[index] as Button).set_pressed_no_signal(true)
	scroll.scroll_vertical = 0


func _build_footer() -> void:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", ROW_SEPARATION)
	body.add_child(row)
	add_button("Restaurar padrões", _on_reset, row)
	add_button("Voltar", func() -> void: closed.emit(), row)


func _new_page() -> VBoxContainer:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", PAGE_SEPARATION)
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return page


func _page_video() -> VBoxContainer:
	var page := _new_page()
	_add_heading(page, "Acessibilidade e vídeo")
	for t in TOGGLES:
		_add_toggle(page, t[0], t[1])
	for s in SLIDERS.slice(0, 2):
		_add_slider(page, s[0], s[1], s[2], s[3], s[4])
	return page


func _page_audio() -> VBoxContainer:
	var page := _new_page()
	_add_heading(page, "Áudio")
	for s in SLIDERS.slice(2):
		_add_slider(page, s[0], s[1], s[2], s[3], s[4])
	return page


func _page_controls() -> VBoxContainer:
	var page := _new_page()
	_add_heading(page, "Controles · Enter troca a tecla, Esc cancela")
	for r in REMAP:
		_add_remap(page, r[0], r[1])
	return page


func _add_heading(list: VBoxContainer, text: String) -> void:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = "TitleLabel"
	label.add_theme_font_size_override("font_size", HEADING_SIZE)
	list.add_child(label)


func _row(list: VBoxContainer, text: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", ROW_SEPARATION)
	row.custom_minimum_size = Vector2(0, ROW_HEIGHT)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var label := Label.new()
	label.text = text
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	label.add_theme_font_size_override("font_size", OPTION_LABEL_SIZE)
	row.add_child(label)
	list.add_child(row)
	return row


func _value(key: String) -> Variant:
	return UiTheme.setting(key, null)


func _add_toggle(list: VBoxContainer, key: String, text: String) -> void:
	var check := CheckButton.new()
	check.add_theme_icon_override("checked", UiTheme.full_texture("menu/alternador-ligado.png"))
	check.add_theme_icon_override("unchecked", UiTheme.full_texture("menu/alternador-desligado.png"))
	check.button_pressed = bool(_value(key))
	check.toggled.connect(func(on: bool) -> void: _commit(key, on))
	_row(list, text).add_child(check)
	toggles[key] = check


func _add_slider(list: VBoxContainer, key: String, text: String, lo: float, hi: float, step: float) -> void:
	var slider := HSlider.new()
	slider.min_value = lo
	slider.max_value = hi
	slider.step = step
	slider.custom_minimum_size = Vector2(SLIDER_WIDTH, SLIDER_HEIGHT)
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for icon in ["grabber", "grabber_highlight", "grabber_disabled"]:
		slider.add_theme_icon_override(icon, UiTheme.full_texture("menu/deslizante-botao.png"))
	slider.value = float(_value(key))
	var value_label := Label.new()
	value_label.custom_minimum_size = Vector2(VALUE_WIDTH, 0)
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_right", VALUE_MARGIN_RIGHT)
	margin.add_child(value_label)
	var row := _row(list, text)
	row.add_child(slider)
	row.add_child(margin)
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


func _add_remap(list: VBoxContainer, action: String, text: String) -> void:
	var b := Button.new()
	b.custom_minimum_size = Vector2(REMAP_WIDTH, REMAP_HEIGHT)
	b.pressed.connect(func() -> void: _begin_listen(action))
	_row(list, text).add_child(b)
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
