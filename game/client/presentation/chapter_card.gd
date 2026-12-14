class_name ChapterCard
extends Control
## Cartão de capítulo: "Capítulo N · Título". Dois modos:
##   full_paper = true   papel inteiro (sequência do prólogo, que já vem da aguada)
##   full_paper = false  faixa de papel centralizada sobre o jogo, com o título legível
## Entra e sai em fade lento. Disparado pelo EventBus.chapter_card_requested(number, title).

signal finished(number: int)

const FULL_BODY_PX_AT_REF := 56.0
const STRIP_BODY_PX_AT_REF := 48.0
const REF_HEIGHT := 1080.0
const STRIP_PAD_X_EM := 1.6
const STRIP_PAD_Y_EM := 0.9
const STRIP_MAX_RATIO := 2.4
const TEXT_COLOR := Color("#2B2C45")  # índigo de tinta, nunca preto puro

var _paper: ColorRect
var _strip: PaperStrip
var _label: Label
var _tween: Tween
var _number: int = 0
var _showing: bool = false
var _full: bool = true


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	modulate.a = 0.0
	visible = false
	_paper = ColorRect.new()
	_paper.color = NarrationTiming.PAPER_COLOR
	_paper.set_anchors_preset(Control.PRESET_FULL_RECT)
	_paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_paper)
	_strip = PaperStrip.new()
	add_child(_strip)
	_label = Label.new()
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.add_theme_font_override("font", UiTheme.serif_font())
	_label.add_theme_color_override("font_color", TEXT_COLOR)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_label)


func _ready() -> void:
	get_viewport().size_changed.connect(_place)


func show_chapter(number: int, title: String, full_paper: bool = true) -> void:
	_number = number
	_full = full_paper
	_label.text = "Capítulo %d · %s" % [number, title]
	_place()
	_showing = true
	visible = true
	modulate.a = 0.0
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 1.0, NarrationTiming.CARD_FADE_SECONDS)
	_tween.tween_interval(NarrationTiming.CARD_HOLD_SECONDS)
	_tween.tween_property(self, "modulate:a", 0.0, NarrationTiming.CARD_FADE_SECONDS)
	_tween.tween_callback(_on_done)


func is_showing() -> bool:
	return _showing


func is_full_paper() -> bool:
	return _full


func label_text() -> String:
	return _label.text


func _place() -> void:
	var vp := get_viewport_rect().size
	_paper.visible = _full
	_strip.visible = not _full
	if _full:
		_label.add_theme_font_size_override("font_size", roundi(FULL_BODY_PX_AT_REF * vp.y / REF_HEIGHT))
		_label.set_anchors_preset(Control.PRESET_FULL_RECT)
		_label.position = Vector2.ZERO
		_label.size = vp
		return
	var fs := roundi(STRIP_BODY_PX_AT_REF * vp.y / REF_HEIGHT)
	_label.add_theme_font_size_override("font_size", fs)
	var text_w := _label.get_theme_font("font").get_string_size(_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var width := minf(text_w + 2.0 * STRIP_PAD_X_EM * fs, vp.y * STRIP_MAX_RATIO)
	var height := fs * 1.6 + 2.0 * STRIP_PAD_Y_EM * fs
	var strip := Rect2((vp.x - width) * 0.5, vp.y * 0.42 - height * 0.5, width, height)
	_strip.set_strip(strip)
	_label.position = strip.position
	_label.size = strip.size


func _on_done() -> void:
	_showing = false
	visible = false
	finished.emit(_number)
