class_name NarrationLegend
extends Control
## Legenda de narrador: texto centralizado sobre faixa de papel, sem caixa de diálogo nem retrato.
## Corpo de 32 px a 1080p (escala com a altura da tela), sépia escura, no máximo duas linhas.
## Entra e sai em fade lento. Avanço fica com NarrationPlayer (E completa a letra; com a fala
## completa, E segue), igual ao diálogo.

const REF_HEIGHT := 1080.0
const BODY_PX_AT_REF := 32.0
const MIN_BODY_PX := 20
const MAX_LINES := 2
const LINE_HEIGHT := 1.35
const STRIP_WIDTH_FRAC := 0.7
const STRIP_MAX_RATIO := 1.3          # largura máxima = altura da tela × 1,3
const STRIP_CENTER_Y_FRAC := 0.74
const PAD_X_EM := 2.2
const PAD_Y_EM := 1.0
const TEXT_COLOR := Color("#3D2D21")  # sépia escura sobre o papel

var _strip: PaperStrip
var _label: Label
var _hint: Label
var _tween: Tween
var _showing: bool = false
var _typing: bool = false
var _progress: float = 0.0


static func font_size_for(viewport_height: float) -> int:
	return maxi(MIN_BODY_PX, roundi(BODY_PX_AT_REF * viewport_height / REF_HEIGHT))


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	modulate.a = 0.0
	visible = false
	_strip = PaperStrip.new()
	add_child(_strip)
	_label = Label.new()
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.add_theme_font_override("font", DialogueSkin.text_font())
	_label.add_theme_color_override("font_color", TEXT_COLOR)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_label)
	_hint = Label.new()
	_hint.add_theme_font_override("font", DialogueSkin.text_font())
	_hint.add_theme_color_override("font_color", DialogueSkin.HINT)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hint)
	set_process(false)


func _ready() -> void:
	get_viewport().size_changed.connect(_place)
	_place()


func _process(delta: float) -> void:
	if not _typing:
		return
	_progress += delta * NarrationTiming.LEGEND_CHARS_PER_SECOND
	var total := _label.get_total_character_count()
	if int(_progress) >= total:
		_finish_typing()
		return
	_label.visible_characters = int(_progress)


func is_showing() -> bool:
	return _showing


func is_typing() -> bool:
	return _typing


func current_text() -> String:
	return _label.text


func complete() -> void:
	if _typing:
		_finish_typing()


## Mostra uma fala. Com a legenda já visível, troca o texto sem nova entrada.
func show_line(line: String) -> void:
	_place()
	_label.text = line
	_label.visible_characters = 0
	_progress = 0.0
	_typing = line.length() > 0
	_hint.text = ""
	set_process(_typing)
	if not _typing:
		_finish_typing()
	if _showing and modulate.a >= 1.0:
		return
	_showing = true
	visible = true
	_fade_to(1.0)


## Sai em fade lento e some. Quem chama não precisa esperar o fim.
func hide_legend() -> void:
	_showing = false
	_typing = false
	set_process(false)
	_fade_to(0.0, true)


func _finish_typing() -> void:
	_typing = false
	set_process(false)
	_label.visible_characters = -1
	_hint.text = "%s  continuar" % UiKeys.label("interact")


func _fade_to(alpha: float, hide_at_end: bool = false) -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", alpha, NarrationTiming.LEGEND_FADE_SECONDS)
	if hide_at_end:
		_tween.tween_callback(_on_hidden)


func _on_hidden() -> void:
	if _showing:
		return
	visible = false
	_label.text = ""
	_hint.text = ""


func _place() -> void:
	var vp := get_viewport_rect().size
	var fs := font_size_for(vp.y)
	_label.add_theme_font_size_override("font_size", fs)
	_hint.add_theme_font_size_override("font_size", maxi(MIN_BODY_PX - 4, fs - 6))
	var width := minf(vp.x * STRIP_WIDTH_FRAC, vp.y * STRIP_MAX_RATIO)
	var text_w := width - 2.0 * PAD_X_EM * fs
	var text_h := fs * LINE_HEIGHT * MAX_LINES
	var strip_h := text_h + 2.0 * PAD_Y_EM * fs
	var top := vp.y * STRIP_CENTER_Y_FRAC - strip_h * 0.5
	var strip := Rect2((vp.x - width) * 0.5, top, width, strip_h)
	_strip.set_strip(strip)
	_label.position = strip.position + Vector2(PAD_X_EM * fs, PAD_Y_EM * fs)
	_label.size = Vector2(text_w, text_h)
	_hint.position = Vector2(strip.position.x, strip.end.y + 6.0)
	_hint.size = Vector2(width, fs)
