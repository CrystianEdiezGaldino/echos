class_name UiMinimap
extends Control
## Minimapa circular (placeholder) orientado como a câmera. Mostra norte e aliados próximos.

const RADIUS_METERS := 20.0

var right_xz: Vector2 = Vector2(1, 0)      # direita da câmera projetada no plano XZ
var forward_xz: Vector2 = Vector2(0, -1)   # frente da câmera projetada no plano XZ
var local_pos: Vector3 = Vector3.ZERO
var allies: Dictionary = {}                # id -> Vector3


func _init(p_size: float = 150.0) -> void:
	custom_minimum_size = Vector2(p_size, p_size)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_orientation(right: Vector2, forward: Vector2) -> void:
	right_xz = right.normalized() if right.length() > 0.001 else Vector2(1, 0)
	forward_xz = forward.normalized() if forward.length() > 0.001 else Vector2(0, -1)
	queue_redraw()


func set_world(p_local: Vector3, p_allies: Dictionary) -> void:
	local_pos = p_local
	allies = p_allies
	queue_redraw()


## Converte deslocamento no mundo (XZ) em posição relativa ao centro, em pixels.
func to_map(offset_xz: Vector2) -> Vector2:
	var radius := minf(size.x, size.y) * 0.5
	var p := Vector2(offset_xz.dot(right_xz), -offset_xz.dot(forward_xz)) * (radius / RADIUS_METERS)
	return p.limit_length(radius - 6.0)


func _draw() -> void:
	var c := size * 0.5
	var r := minf(size.x, size.y) * 0.5
	draw_circle(c, r, UiTheme.INDIGO_PANEL)
	draw_arc(c, r - 1.0, 0.0, TAU, 48, UiTheme.BRASS, 3.0, true)
	draw_arc(c, r * 0.5, 0.0, TAU, 32, Color(UiTheme.BRASS, 0.4), 1.5, true)
	var north := to_map(Vector2(0, -1) * RADIUS_METERS).normalized() * (r - 14.0)
	var font := get_theme_default_font()
	draw_string(font, c + north + Vector2(-6, 6), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, UiTheme.FONT_SIZE_SMALL, UiTheme.CREAM)
	for id in allies.keys():
		var d: Vector3 = (allies[id] as Vector3) - local_pos
		draw_rect(Rect2(c + to_map(Vector2(d.x, d.z)) - Vector2(4, 4), Vector2(8, 8)), UiTheme.TURQUOISE)
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -8), c + Vector2(6, 6), c + Vector2(-6, 6)]), UiTheme.CREAM)
