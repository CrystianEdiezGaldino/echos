class_name UiMinimap
extends Control
## Minimapa redondo: miolo de papel com aliados e a seta do jogador, sob a moldura da arte
## (minimapa-moldura). Orientado como a câmera. Os botões + e − mudam o alcance em metros.

const ZOOM_OFFSET := Vector2(-6, 150)   # canto inferior esquerdo da moldura, em lógico
const ALLY_HALF := 4.0
const EDGE_PADDING := 6.0

var right_xz: Vector2 = Vector2(1, 0)      # direita da câmera projetada no plano XZ
var forward_xz: Vector2 = Vector2(0, -1)   # frente da câmera projetada no plano XZ
var local_pos: Vector3 = Vector3.ZERO
var allies: Dictionary = {}                # id -> Vector3
var range_meters: float = UiHudArt.MINIMAP_RANGE_DEFAULT
var _zoom_box: VBoxContainer


func _init(p_size: Vector2 = UiHudArt.px(UiHudArt.MINIMAP_SIZE)) -> void:
	custom_minimum_size = p_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_zoom()


func set_orientation(right: Vector2, forward: Vector2) -> void:
	right_xz = right.normalized() if right.length() > 0.001 else Vector2(1, 0)
	forward_xz = forward.normalized() if forward.length() > 0.001 else Vector2(0, -1)
	queue_redraw()


func set_world(p_local: Vector3, p_allies: Dictionary) -> void:
	local_pos = p_local
	allies = p_allies
	queue_redraw()


## Aumenta (`step` negativo) ou diminui o alcance, limitado a MIN e MAX.
func zoom(step: float) -> void:
	range_meters = clampf(range_meters + step, UiHudArt.MINIMAP_RANGE_MIN, UiHudArt.MINIMAP_RANGE_MAX)
	queue_redraw()


## Converte deslocamento no mundo (XZ) em posição relativa ao centro, em pixels.
func to_map(offset_xz: Vector2) -> Vector2:
	var radius := _disk_radius()
	var p := Vector2(offset_xz.dot(right_xz), -offset_xz.dot(forward_xz)) * (radius / range_meters)
	return p.limit_length(radius - EDGE_PADDING)


func _disk_radius() -> float:
	return minf(size.x, size.y) * 0.5 * UiHudArt.MINIMAP_RING


func _draw() -> void:
	var c := size * 0.5
	draw_circle(c, _disk_radius(), Color(UiTheme.PAPER, 0.92))
	var moldura := UiHudArt.hud("minimapa-moldura")
	if moldura != null:
		draw_texture_rect(moldura, Rect2(Vector2.ZERO, size), false)
	for id in allies.keys():
		var d: Vector3 = (allies[id] as Vector3) - local_pos
		draw_rect(Rect2(c + to_map(Vector2(d.x, d.z)) - Vector2.ONE * ALLY_HALF, Vector2.ONE * ALLY_HALF * 2.0), UiTheme.DENIM)
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -8), c + Vector2(6, 6), c + Vector2(-6, 6)]), UiTheme.INDIGO)


func _build_zoom() -> void:
	_zoom_box = VBoxContainer.new()
	_zoom_box.position = UiHudArt.px(ZOOM_OFFSET)
	_zoom_box.add_theme_constant_override("separation", UiHudArt.px(Vector2(0, 4)).y)
	add_child(_zoom_box)
	_zoom_box.add_child(_zoom_button("minimapa-zoom-mais", -UiHudArt.MINIMAP_ZOOM_STEP))
	_zoom_box.add_child(_zoom_button("minimapa-zoom-menos", UiHudArt.MINIMAP_ZOOM_STEP))


func _zoom_button(piece: String, step: float) -> TextureButton:
	var b := TextureButton.new()
	b.texture_normal = UiHudArt.hud(piece)
	b.ignore_texture_size = true
	b.stretch_mode = TextureButton.STRETCH_SCALE
	b.custom_minimum_size = UiHudArt.px(UiHudArt.ZOOM_SIZE)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(zoom.bind(step))
	return b
