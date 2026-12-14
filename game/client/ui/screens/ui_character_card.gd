class_name UiCharacterCard
extends Button
## Cartão de personagem na seleção: retrato (ou inicial), nome, papel e nível.
## O foco do teclado ou o mouse sobre o cartão acende a moldura dourada.

const CARD_HEIGHT := 340.0
const PORTRAIT_DIAMETER := 150.0
const CARD_MARGIN := 18
const NAME_SIZE := 32
const ROLE_SIZE := 22
const LEVEL_SIZE := 22
const LEVEL_COLOR := Color("#E8C77A")
const ROLE_COLOR := Color(0.957, 0.925, 0.863, 0.85)


func setup(character: Dictionary, progress: String, width: float) -> void:
	text = ""
	custom_minimum_size = Vector2(width, CARD_HEIGHT)
	focus_mode = Control.FOCUS_ALL
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_theme_stylebox_override("normal", UiTheme.menu_card_box(false))
	add_theme_stylebox_override("hover", UiTheme.menu_card_box(true))
	add_theme_stylebox_override("pressed", UiTheme.menu_card_box(true))
	add_theme_stylebox_override("focus", UiTheme.menu_card_box(true))
	add_child(_content(character, progress))


func _content(character: Dictionary, progress: String) -> MarginContainer:
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, CARD_MARGIN)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 8)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(col)
	var portrait := UiPortrait.new()
	portrait.setup(str(character.get("id", "")), str(character.get("name", "")), PORTRAIT_DIAMETER)
	portrait.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(portrait)
	col.add_child(_label(str(character.get("name", "")), NAME_SIZE, UiTheme.CREAM, true))
	col.add_child(_label(str(character.get("role", "")), ROLE_SIZE, ROLE_COLOR, false))
	col.add_child(_label(progress, LEVEL_SIZE, LEVEL_COLOR, false))
	return margin


func _label(value: String, font_size: int, color: Color, serif: bool) -> Label:
	var label := UiScreen.text_label(value, font_size, color, serif)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label
