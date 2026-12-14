class_name UiOffscreenMarkers
extends Control
## Marcadores de aliados fora de vista (marcador-aliado) nas bordas da tela, girados para o aliado.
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
	var tex := UiHudArt.hud("marcador-aliado")
	var half := UiHudArt.px(UiHudArt.MARKER_SIZE) * 0.5
	for m in markers:
		var p: Vector2 = m["pos"]
		var a: float = m["angle"]
		if tex != null:
			draw_set_transform(p, a, Vector2.ONE)
			draw_texture_rect(tex, Rect2(-half, half * 2.0), false)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		var letter := str(m["name"]).substr(0, 1).to_upper()
		UiSkillArt.draw_label(self, p, letter, UiHudArt.MARKER_FONT)
