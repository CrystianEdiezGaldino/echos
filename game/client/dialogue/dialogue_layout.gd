class_name DialogueLayout
extends RefCounted
## Geometria da tela de diálogo para um viewport e uma escala de interface.
## `portrait` está em pixels do viewport; o resto em pixels lógicos da interface
## (viewport / escala), que é onde vivem a faixa, a placa, o texto e as escolhas.

const HINT_SIZE := Vector2(560, 30)
const EDGE := 12.0  # folga mínima até a borda da tela

var ui_scale: float = 1.0
var viewport: Vector2 = Vector2.ZERO
var logical: Vector2 = Vector2.ZERO
var portrait: Rect2 = Rect2()
var band: Rect2 = Rect2()
var plate_center: Vector2 = Vector2.ZERO
var text: Rect2 = Rect2()
var hint: Rect2 = Rect2()
var choices_bottom_left: Vector2 = Vector2.ZERO
var choices_width: float = 0.0


static func compute(vp: Vector2, scale: float) -> DialogueLayout:
	var l := DialogueLayout.new()
	l.ui_scale = UiScale.clamp_scale(scale)
	l.viewport = vp
	l.logical = UiScale.logical_size(vp, l.ui_scale)
	l._portrait_rect()
	l._band_and_text()
	l._plate()
	l._choices()
	return l


## Retângulo lógico → pixels do viewport.
func to_screen(r: Rect2) -> Rect2:
	return Rect2(r.position * ui_scale, r.size * ui_scale)


func _portrait_rect() -> void:
	var gain := 1.0 + (ui_scale - 1.0) * DialogueSkin.PORTRAIT_SCALE_GAIN
	var h := viewport.y * DialogueSkin.PORTRAIT_HEIGHT_FRAC * gain
	var w := h * DialogueSkin.PORTRAIT_ASPECT
	var top := viewport.y - h * DialogueSkin.PORTRAIT_VISIBLE_FRAC
	portrait = Rect2(viewport.x * DialogueSkin.PORTRAIT_LEFT_FRAC, top, w, h)


func _band_and_text() -> void:
	var y := logical.y - DialogueSkin.BAND_BOTTOM - DialogueSkin.BAND_HEIGHT
	band = Rect2(DialogueSkin.BAND_SIDE, y, logical.x - DialogueSkin.BAND_SIDE * 2.0, DialogueSkin.BAND_HEIGHT)
	var left := portrait.end.x / ui_scale + DialogueSkin.TEXT_GAP
	var right := band.end.x - DialogueSkin.TEXT_RIGHT
	var top := band.position.y + DialogueSkin.TEXT_TOP
	text = Rect2(left, top, maxf(right - left, 200.0), band.size.y - DialogueSkin.TEXT_TOP - DialogueSkin.TEXT_BOTTOM)
	hint = Rect2(band.end + DialogueSkin.HINT_OFFSET - Vector2(HINT_SIZE.x, 0.0), HINT_SIZE)


func _plate() -> void:
	var cx := portrait.get_center().x / ui_scale
	var cy := (portrait.position.y + portrait.size.y * DialogueSkin.PORTRAIT_PLATE_Y) / ui_scale
	var half := DialogueSkin.PLATE_SIZE * 0.5
	cx = clampf(cx, half.x + EDGE, logical.x - half.x - EDGE)
	cy = clampf(cy, half.y + EDGE, logical.y - half.y - EDGE)
	plate_center = Vector2(cx, cy)


func _choices() -> void:
	var left := portrait.end.x / ui_scale + DialogueSkin.CHOICE_LEFT_GAP
	choices_width = minf(DialogueSkin.CHOICE_SIZE.x, logical.x - left - EDGE)
	choices_bottom_left = Vector2(left, band.position.y - DialogueSkin.CHOICE_ABOVE_BAND)
