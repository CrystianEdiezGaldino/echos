class_name DialogueChoiceItem
extends Control
## Uma escolha: faixa de pincel com número e texto; opcionalmente, embaixo, a etiqueta
## do teste com a chance, ex.: "(Furtividade) 50%". A etiqueta é só apresentação.
## O botão interno recebe hover/foco/pressão do UiMotionBinder (cresce e clareia).

signal chosen(index: int)
signal hovered(index: int)

var index: int = 0
var button: Button
var tag_text: String = ""
var _mark: TextureRect
var _tag: NinePatchRect
var _tag_label: RichTextLabel


func setup(p_index: int, choice: Dictionary) -> void:
	index = p_index
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_button("%d   %s" % [p_index + 1, String(choice.get("text", ""))])
	_build_mark()
	tag_text = chance_text(choice.get("check", {}) as Dictionary)
	if tag_text != "":
		_build_tag()
	custom_minimum_size = item_size()
	size = item_size()


## "(Perícia) 50%" a partir de {"skill", "chance"}; vazio sem teste.
static func chance_text(check: Dictionary) -> String:
	if check.is_empty():
		return ""
	var skill := String(check.get("skill", ""))
	var pct := roundi(clampf(float(check.get("chance", 0.0)), 0.0, 1.0) * 100.0)
	return "(%s) %d%%" % [skill, pct] if skill != "" else "%d%%" % pct


func item_size() -> Vector2:
	var h := DialogueSkin.CHOICE_SIZE.y
	if tag_text != "":
		h += DialogueSkin.TAG_SIZE.y - DialogueSkin.TAG_RISE
	return Vector2(DialogueSkin.CHOICE_SIZE.x, h)


func set_focused(on: bool) -> void:
	_mark.visible = on
	if on and button.focus_mode != Control.FOCUS_NONE and button.is_inside_tree() and not button.has_focus():
		button.grab_focus()


func is_focused() -> bool:
	return _mark.visible


func _build_button(label: String) -> void:
	button = Button.new()
	button.text = label
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.focus_mode = Control.FOCUS_ALL
	button.size = DialogueSkin.CHOICE_SIZE
	button.clip_text = true
	var normal := DialogueSkin.style("escolha.png", DialogueSkin.CHOICE_SLICE, DialogueSkin.CHOICE_TEXT_PAD)
	var hot := DialogueSkin.style("escolha-foco.png", DialogueSkin.CHOICE_SLICE, DialogueSkin.CHOICE_TEXT_PAD)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("disabled", normal)
	for state in ["hover", "pressed", "focus", "hover_pressed"]:
		button.add_theme_stylebox_override(state, hot)
	for col in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(col, DialogueSkin.INK)
	button.add_theme_font_override("font", DialogueSkin.text_font())
	button.add_theme_font_size_override("font_size", DialogueSkin.FONT_CHOICE)
	button.pressed.connect(func() -> void: chosen.emit(index))
	button.mouse_entered.connect(func() -> void: hovered.emit(index))
	add_child(button)


func _build_mark() -> void:
	_mark = TextureRect.new()
	_mark.texture = DialogueSkin.texture("marca-foco.png")
	_mark.size = DialogueSkin.MARK_SIZE
	_mark.position = Vector2(-DialogueSkin.MARK_SIZE.x - 2, (DialogueSkin.CHOICE_SIZE.y - DialogueSkin.MARK_SIZE.y) * 0.5)
	_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mark.visible = false
	add_child(_mark)


func _build_tag() -> void:
	_tag = DialogueSkin.nine("etiqueta-chance.png", Vector4i(20, 0, 20, 0))
	_tag.size = DialogueSkin.TAG_SIZE
	_tag.position = Vector2(DialogueSkin.TAG_INDENT, DialogueSkin.CHOICE_SIZE.y - DialogueSkin.TAG_RISE)
	add_child(_tag)
	move_child(_tag, 0)  # a etiqueta passa por baixo da faixa da escolha
	_tag_label = RichTextLabel.new()
	_tag_label.bbcode_enabled = true
	_tag_label.fit_content = false
	_tag_label.scroll_active = false
	_tag_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_tag_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_tag_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tag_label.add_theme_font_override("normal_font", DialogueSkin.text_font())
	_tag_label.add_theme_font_size_override("normal_font_size", DialogueSkin.FONT_TAG)
	_tag_label.add_theme_color_override("default_color", DialogueSkin.CREAM)
	_tag_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tag_label.position = Vector2(0, DialogueSkin.TAG_RISE + 1)
	_tag_label.size = Vector2(DialogueSkin.TAG_SIZE.x, DialogueSkin.TAG_SIZE.y - DialogueSkin.TAG_RISE)
	var parts := tag_text.rsplit(" ", true, 1)
	var pct := parts[parts.size() - 1]
	var head := tag_text.substr(0, tag_text.length() - pct.length())
	_tag_label.text = "%s[color=#%s]%s[/color]" % [head, DialogueSkin.ECO.to_html(false), pct]
	_tag.add_child(_tag_label)
