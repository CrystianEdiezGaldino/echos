class_name UiScreen
extends Control
## Tela de menu em papel: faixa de título, corpo vertical e botões navegáveis por teclado.

signal navigate(state: String)
signal action(action_name: String, data: Dictionary)

const BUTTON_SIZE := Vector2(300, 52)
const RIBBON_WIDTH := 430.0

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
	body.add_theme_constant_override("separation", 12)
	panel.add_child(body)
	if title_text != "":
		body.add_child(make_ribbon(title_text))


static func make_ribbon(text: String) -> Control:
	var holder := CenterContainer.new()
	var ribbon := Control.new()
	ribbon.custom_minimum_size = Vector2(RIBBON_WIDTH, 64)
	holder.add_child(ribbon)
	var tex := TextureRect.new()
	tex.texture = UiTheme.half_texture("menu/faixa-titulo.png")
	tex.set_anchors_preset(Control.PRESET_FULL_RECT)
	tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex.stretch_mode = TextureRect.STRETCH_SCALE
	ribbon.add_child(tex)
	var label := Label.new()
	label.text = text
	label.theme_type_variation = "TitleLabel"
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", UiTheme.CREAM)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0))
	label.add_theme_font_size_override("font_size", 24)
	ribbon.add_child(label)
	return holder


func add_text(text: String, small: bool = false) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(540, 0)
	if small:
		label.theme_type_variation = "HintLabel"
	body.add_child(label)
	return label


func add_button(text: String, callback: Callable, parent: Control = null) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = BUTTON_SIZE
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(callback)
	(parent if parent != null else body).add_child(b)
	register_focus(b)
	return b


func register_focus(c: Control) -> void:
	if first_focus == null:
		first_focus = c


func focus_first() -> void:
	if first_focus != null and first_focus.is_inside_tree():
		first_focus.grab_focus()
