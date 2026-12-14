class_name UiOffscreenMarkers
extends Control
## Marcadores de aliados fora de vista (marcador-aliado) nas bordas da tela, girados para o aliado.
## API: `update_markers(entradas, camera, escala, zonas)` com entradas [{id, name, pos: Vector3}].
## Zonas são áreas proibidas em coordenadas deste controle (barra de técnicas com a legenda do
## eco, minimapa, painéis). O marcador para na borda da zona, do lado de quem olha, sem sair da
## zona. A barra e os painéis não mudam: quem se ajusta é o marcador.

const EDGE_MARGIN := 28.0
const ZONE_CLEARANCE := 40.0   # meia marca (30 px) mais uma folga, em pixels do HUD
const NO_HIT := INF

var markers: Array = []   # [{id, name, pos: Vector2, angle: float}]


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Posição na borda para um ponto da tela (coordenadas do controle). `visible` = false se estiver dentro.
## Com `zones`, o marcador para antes da primeira zona que o raio do centro atravessa.
static func compute_marker(screen_pos: Vector2, behind: bool, area: Vector2, margin: float,
		zones: Array = [], clearance: float = 0.0) -> Dictionary:
	var rect := Rect2(Vector2.ZERO, area).grow(-margin * 0.5)
	if not behind and rect.has_point(screen_pos):
		return {"visible": false, "pos": screen_pos, "angle": 0.0}
	var center := area * 0.5
	var dir := screen_pos - center
	if behind:
		dir = -dir
	if dir.length() < 0.001:
		dir = Vector2(0, 1)
	var edge := _edge_point(center, dir, area, margin)
	var pos := _stop_before_zones(center, edge, zones, clearance)
	return {"visible": true, "pos": pos, "angle": dir.angle()}


## Ponto na borda da área (com a margem) na direção `dir` a partir do centro.
static func _edge_point(center: Vector2, dir: Vector2, area: Vector2, margin: float) -> Vector2:
	var half := area * 0.5 - Vector2(margin, margin)
	var tx := INF if absf(dir.x) < 0.001 else half.x / absf(dir.x)
	var ty := INF if absf(dir.y) < 0.001 else half.y / absf(dir.y)
	return center + dir * minf(tx, ty)


static func _stop_before_zones(center: Vector2, edge: Vector2, zones: Array, clearance: float) -> Vector2:
	var reach := edge - center
	var length := reach.length()
	if zones.is_empty() or length <= 0.0:
		return edge
	var unit := reach / length
	var hit := first_zone_distance(center, unit, zones, clearance)
	if hit >= length:
		return edge
	return center + unit * maxf(hit, 0.0)


## Distância até o primeiro ponto em que o raio (origem, direção unitária) entra numa zona
## inflada pela folga. INF se o raio não entra em nenhuma.
static func first_zone_distance(origin: Vector2, unit: Vector2, zones: Array, clearance: float) -> float:
	var best := NO_HIT
	for zone in zones:
		best = minf(best, _ray_entry(origin, unit, (zone as Rect2).grow(clearance)))
	return best


static func _ray_entry(origin: Vector2, unit: Vector2, rect: Rect2) -> float:
	var t_min := 0.0
	var t_max := NO_HIT
	for axis in 2:
		var o := origin[axis]
		var d := unit[axis]
		var lo := rect.position[axis]
		var hi := rect.end[axis]
		if absf(d) < 0.000001:
			if o < lo or o > hi:
				return NO_HIT
			continue
		var t1 := (lo - o) / d
		var t2 := (hi - o) / d
		t_min = maxf(t_min, minf(t1, t2))
		t_max = minf(t_max, maxf(t1, t2))
	if t_min > t_max or t_min <= 0.0:
		return NO_HIT
	return t_min


## `ui_scale`: escala da raiz (as posições da câmera vêm em pixels de viewport).
## `zones`: áreas proibidas, em coordenadas deste controle.
func update_markers(entries: Array, camera: Camera3D, ui_scale: float = 1.0, zones: Array = []) -> void:
	markers.clear()
	if camera != null:
		for entry in entries:
			var world: Vector3 = entry["pos"]
			var behind := camera.is_position_behind(world)
			var sp := camera.unproject_position(world) / ui_scale
			var m := compute_marker(sp, behind, size, EDGE_MARGIN, zones, ZONE_CLEARANCE)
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
