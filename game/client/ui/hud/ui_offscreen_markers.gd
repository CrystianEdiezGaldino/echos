class_name UiOffscreenMarkers
extends Control
## Setas nas bordas da tela apontando aliados fora de vista.
## API: `update_markers(entradas, camera, escala)` com entradas [{id, name, pos: Vector3}].

const EDGE_MARGIN := 28.0

var markers: Array = []   # [{id, name, pos: Vector2, angle: float}]


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Posição na borda para um ponto da tela (coordenadas do controle). `visible` = false se estiver dentro.
static func compute_marker(screen_pos: Vector2, behind: bool, area: Vector2, margin: float) -> Dictionary:
	var rect := Rect2(Vector2.ZERO, area).grow(-margin * 0.5)
	if not behind and rect.has_point(screen_pos):
		return {"visible": false, "pos": screen_pos, "angle": 0.0}
	var center := area * 0.5
	var dir := screen_pos - center
	if behind:
		dir = -dir
	if dir.length() < 0.001:
		dir = Vector2(0, 1)
	var half := area * 0.5 - Vector2(margin, margin)
	var tx := INF if absf(dir.x) < 0.001 else half.x / absf(dir.x)
	var ty := INF if absf(dir.y) < 0.001 else half.y / absf(dir.y)
	var t := minf(tx, ty)
	return {"visible": true, "pos": center + dir * t, "angle": dir.angle()}


## `ui_scale`: escala da raiz (as posições da câmera vêm em pixels de viewport).
func update_markers(entries: Array, camera: Camera3D, ui_scale: float = 1.0) -> void:
	markers.clear()
	if camera != null:
		for entry in entries:
			var world: Vector3 = entry["pos"]
			var behind := camera.is_position_behind(world)
			var sp := camera.unproject_position(world) / ui_scale
			var m := compute_marker(sp, behind, size, EDGE_MARGIN)
			if m["visible"]:
				markers.append({"id": entry.get("id", ""), "name": entry.get("name", ""),
					"pos": m["pos"], "angle": m["angle"]})
	queue_redraw()


func _draw() -> void:
	var font := get_theme_default_font()
	for m in markers:
		var p: Vector2 = m["pos"]
		var a: float = m["angle"]
		var tip := p + Vector2.from_angle(a) * 16.0
		var l := p + Vector2.from_angle(a + 2.5) * 14.0
		var r := p + Vector2.from_angle(a - 2.5) * 14.0
		draw_colored_polygon(PackedVector2Array([tip, l, r]), UiTheme.TURQUOISE)
		draw_polyline(PackedVector2Array([tip, l, r, tip]), UiTheme.INDIGO, 2.0)
		var label := str(m["name"]).substr(0, 1).to_upper()
		draw_string_outline(font, p + Vector2(-6, 6), label, HORIZONTAL_ALIGNMENT_LEFT, -1, UiTheme.FONT_SIZE_SMALL, 4, UiTheme.INDIGO)
		draw_string(font, p + Vector2(-6, 6), label, HORIZONTAL_ALIGNMENT_LEFT, -1, UiTheme.FONT_SIZE_SMALL, Color.WHITE)
