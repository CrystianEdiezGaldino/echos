class_name DialogueText
extends RichTextLabel
## Texto da fala, letra por letra. complete() mostra tudo de uma vez.

signal typing_finished

var chars_per_second: float = DialogueSkin.CHARS_PER_SECOND
var _progress: float = 0.0
var _total: int = 0
var _typing: bool = false


func _init() -> void:
	bbcode_enabled = true
	scroll_active = false
	fit_content = false
	autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_font_override("normal_font", DialogueSkin.text_font())
	add_theme_font_override("italics_font", DialogueSkin.italic_font())
	add_theme_font_size_override("normal_font_size", DialogueSkin.FONT_TEXT)
	add_theme_font_size_override("italics_font_size", DialogueSkin.FONT_GESTURE)
	add_theme_color_override("default_color", DialogueSkin.INK)
	add_theme_constant_override("line_separation", DialogueSkin.LINE_SPACING)


## Começa a escrever a fala (BBCode). O gesto em itálico ganha a cor sépia.
func show_line(bbcode: String) -> void:
	var tinted := bbcode.replace("[i]", "[i][color=#%s]" % DialogueSkin.GESTURE.to_html(false))
	text = tinted.replace("[/i]", "[/color][/i]")
	_total = get_parsed_text().length()
	_progress = 0.0
	visible_characters = 0
	_typing = _total > 0
	set_process(_typing)
	if not _typing:
		typing_finished.emit()


func is_typing() -> bool:
	return _typing


## Mostra o resto do texto na hora.
func complete() -> void:
	if not _typing:
		return
	_typing = false
	visible_characters = -1
	set_process(false)
	typing_finished.emit()


func clear_line() -> void:
	text = ""
	_typing = false
	set_process(false)


func _process(delta: float) -> void:
	if not _typing:
		return
	_progress += delta * chars_per_second
	if int(_progress) >= _total:
		complete()
		return
	visible_characters = int(_progress)
