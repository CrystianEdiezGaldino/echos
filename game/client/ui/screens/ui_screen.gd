class_name UiScreen
extends Control
## Tela de menu em papel: faixa de título, corpo vertical e botões navegáveis por teclado.

signal navigate(state: String)
signal action(action_name: String, data: Dictionary)

const BUTTON_SIZE := Vector2(340, 56)
const BUTTON_PRIMARY_SIZE := Vector2(420, 64)
const BUTTON_PRIMARY_FONT := 28
const RIBBON_WIDTH := 380.0
const RIBBON_HEIGHT := 76.0
const RIBBON_PLATE_PAD := 150.0   # folga para as espirais da placa não encostarem no título
const RIBBON_PLATE_RATIO := 0.76
const BUTTON_TEXT_PAD := 80.0
const HINT_LIGHT_COLOR := Color(0.957, 0.925, 0.863, 0.95)
const SCREEN_MARGIN := 120.0
const BODY_SEPARATION := 14
const DEFAULT_UI_SCALE := 1.0

var panel: PanelContainer
var body: VBoxContainer
var first_focus: Control


func _init(title_text: String = "", min_size: Vector2 = Vector2(640, 0)) -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	panel = PanelContainer.new()
	panel.theme_type_variation = "PaperPanel"
	panel.custom_minimum_size = min_size
	center.add_child(panel)
	body = VBoxContainer.new()
	body.add_theme_constant_override("separation", BODY_SEPARATION)
	panel.add_child(body)
	if title_text != "":
		body.add_child(make_ribbon(title_text))


## Área lógica disponível (a janela dividida pela escala da interface).
static func available_size() -> Vector2:
	var loop := Engine.get_main_loop() as SceneTree
	var viewport := Vector2(1920, 1080)
	if loop != null and loop.root != null:
		viewport = loop.root.get_visible_rect().size
	var ui_scale := float(UiTheme.setting("ui_scale", DEFAULT_UI_SCALE))
	return UiScale.logical_size(viewport, ui_scale)


## Largura preferida, reduzida quando a tela lógica não comporta.
static func fit_width(preferred: float) -> float:
	return minf(preferred, available_size().x - SCREEN_MARGIN)


## Largura da faixa: a placa central ocupa ~76% da faixa, então o texto precisa caber nela com folga.
static func ribbon_width_for(text: String, min_width: float = RIBBON_WIDTH) -> float:
	var text_w := UiTheme.serif_font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiTheme.MENU_TITLE_SIZE).x
	return maxf(min_width, (text_w + RIBBON_PLATE_PAD) / RIBBON_PLATE_RATIO)


## Largura de botão que acompanha o texto, para não passar dos ornamentos.
static func button_text_width(text: String, font_size: int = UiTheme.MENU_BUTTON_SIZE) -> float:
	var text_w := UiTheme.serif_font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	return text_w + BUTTON_TEXT_PAD


static func button_min_width(text: String, font_size: int = UiTheme.MENU_BUTTON_SIZE) -> float:
	return maxf(BUTTON_SIZE.x, button_text_width(text, font_size))


static func make_ribbon(text: String, min_width: float = RIBBON_WIDTH) -> Control:
	var holder := CenterContainer.new()
	var ribbon := Control.new()
	ribbon.custom_minimum_size = Vector2(ribbon_width_for(text, min_width), RIBBON_HEIGHT)
	holder.add_child(ribbon)
	var tex := TextureRect.new()
	tex.texture = UiTheme.half_texture("menu/faixa-titulo.png")
	tex.set_anchors_preset(Control.PRESET_FULL_RECT)
	tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex.stretch_mode = TextureRect.STRETCH_SCALE
	tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ribbon.add_child(tex)
	var label := Label.new()
	label.text = text
	label.theme_type_variation = "TitleLabel"
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", UiTheme.serif_font())
	label.add_theme_color_override("font_color", UiTheme.CREAM)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0))
	label.add_theme_font_size_override("font_size", UiTheme.MENU_TITLE_SIZE)
	ribbon.add_child(label)
	return holder


func add_text(text: String, small: bool = false) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if small:
		label.theme_type_variation = "HintLabel"
	body.add_child(label)
	return label


## Rótulo com tamanho e cor próprios; serif opcional para nomes e títulos curtos.
static func text_label(value: String, font_size: int, color: Color, serif: bool = false) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	if serif:
		label.add_theme_font_override("font", UiTheme.serif_font())
	return label


## Dica de teclas, discreta, no fim da tela.
func add_hint(text: String, on_dark: bool = false) -> Label:
	var label := add_text(text, true)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if on_dark:
		label.add_theme_color_override("font_color", HINT_LIGHT_COLOR)
	return label


func add_button(text: String, callback: Callable, parent: Control = null) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(button_min_width(text), BUTTON_SIZE.y)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(callback)
	(parent if parent != null else body).add_child(b)
	register_focus(b)
	return b


## Ação principal da tela: maior, com texto maior.
func add_primary_button(text: String, callback: Callable, parent: Control = null) -> Button:
	var b := add_button(text, callback, parent)
	b.custom_minimum_size = Vector2(button_min_width(text, BUTTON_PRIMARY_FONT), BUTTON_PRIMARY_SIZE.y)
	b.add_theme_font_size_override("font_size", BUTTON_PRIMARY_FONT)
	return b


func register_focus(c: Control) -> void:
	if first_focus == null:
		first_focus = c


func focus_first() -> void:
	if first_focus != null and first_focus.is_inside_tree():
		first_focus.grab_focus()
