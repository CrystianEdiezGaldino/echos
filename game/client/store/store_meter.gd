class_name StoreMeter
extends Control
## Barra de progresso do passe: trilho da arte (hud/barra-trilho) e preenchimento dourado da paleta
## do menu. Não desenha texto dentro da barra; o rótulo fica acima, para ler com clareza.

const INSET := 5.0
const FALLBACK_TRACK := Color(0.18, 0.15, 0.1, 0.45)
const HIGHLIGHT_ALPHA := 0.28
const HIGHLIGHT_HEIGHT := 0.28
const TRACK_ART := "hud/barra-trilho.png"

var value := 0.0
var max_value := 1.0
var fill := StoreStyle.BRASS


func _init(min_size: Vector2 = Vector2(900, 34)) -> void:
	custom_minimum_size = min_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func fraction() -> float:
	return 0.0 if max_value <= 0.0 else clampf(value / max_value, 0.0, 1.0)


func set_values(p_value: float, p_max: float) -> void:
	value = p_value
	max_value = p_max
	queue_redraw()


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	var track := UiTheme.full_texture(TRACK_ART)
	if track != null:
		draw_texture_rect(track, rect, false)
	else:
		draw_rect(rect, FALLBACK_TRACK)
	var inner_w := (size.x - INSET * 2.0) * fraction()
	if inner_w <= 0.0:
		return
	var inner := Rect2(INSET, INSET, inner_w, size.y - INSET * 2.0)
	draw_rect(inner, fill)
	draw_rect(Rect2(inner.position, Vector2(inner.size.x, inner.size.y * HIGHLIGHT_HEIGHT)), Color(1, 1, 1, HIGHLIGHT_ALPHA))
