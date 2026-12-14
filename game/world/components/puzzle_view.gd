class_name PuzzleView
extends Node3D
## Apresentação dos quebra-cabeças (world/components). Não decide nada: cada peça é criada com add_*, e
## apply_event() troca cor, altura e visibilidade pelos eventos do servidor (o cenário repassa os eventos).
## Ids das peças: "<puzzle_id>/a", "<puzzle_id>/b" (placa dupla), "<puzzle_id>/<pedra>" (sequência),
## "<shell_id>" (concha), "<platform_id>" (tábua), "<current_id>" (vento), "<marker_id>" (marcador).

const PLATE_HEIGHT := 0.1
const PLATE_IDLE := Color("#6E6A62")
const PLATE_OFF := Color("#3D6F74")   # placa do eco apagada: aro ciano fraco, sem brilho
const PLATE_LIT := GameConst.COLOR_ECHO
const TABUA_COLOR := Color("#B08A5A")
const WIND_IDLE := Color("#9FB7C2")
const SHELL_IDLE := Color("#E9C9B8")
const SHELL_HEARD := GameConst.COLOR_TIME
const STONE_HEIGHT := 0.25
const MARKER_LIFT := 0.5
const MARKER_RADIUS := 0.35
const MARKER_HEIGHT := 1.0
const ECHO_COLOR := GameConst.COLOR_ECHO
const SHELL_RADIUS := 0.35
const SHELL_HEIGHT := 0.12

var _parts: Dictionary = {}  # part_id -> {node, idle, lit, on}
var _echo: MeshInstance3D


## Placa do eco (alvo): apagada é um aro ciano fraco; acesa, ciano cheio com brilho.
func add_plate(part_id: String, center: Vector3, size: Vector2) -> void:
	var node := _add(part_id, ObjectiveVisuals.box(Vector3(size.x, PLATE_HEIGHT, size.y)),
		center + Vector3(0, PLATE_HEIGHT * 0.5, 0), PLATE_OFF, PLATE_LIT)
	UiEchoHint.anexar(node)


func add_stone(part_id: String, center: Vector3, size: Vector2) -> void:
	_add(part_id, ObjectiveVisuals.box(Vector3(size.x, STONE_HEIGHT, size.y)), center + Vector3(0, STONE_HEIGHT * 0.5, 0),
		PLATE_IDLE, PLATE_LIT)


## Tábua: visível só enquanto sólida (começa escondida).
func add_platform(part_id: String, center: Vector3, size: Vector2) -> void:
	var node := _add(part_id, ObjectiveVisuals.box(Vector3(size.x, 0.2, size.y)), center + Vector3(0, 0.1, 0),
		TABUA_COLOR, TABUA_COLOR)
	UiEchoHint.anexar(node)   # plataforma de eco: alvo do V, a dica só aparece quando ela está sólida
	node.visible = false


func add_wind(part_id: String, center: Vector3, size: Vector2) -> void:
	_add(part_id, ObjectiveVisuals.box(Vector3(size.x, 0.05, size.y)), center + Vector3(0, 0.03, 0), WIND_IDLE, PLATE_LIT)


func add_shell(part_id: String, position: Vector3) -> void:
	_add(part_id, ObjectiveVisuals.cylinder(SHELL_RADIUS, SHELL_HEIGHT), position + Vector3(0, SHELL_HEIGHT * 0.5, 0),
		SHELL_IDLE, SHELL_HEARD)


## Marcador de corpo (teste, eco ou pessoa de demonstração): cápsula com a cor dada.
func add_marker(part_id: String, position: Vector3, color: Color) -> void:
	var capsule := CapsuleMesh.new()
	capsule.radius = MARKER_RADIUS
	capsule.height = MARKER_HEIGHT
	_add(part_id, capsule, position + Vector3(0, MARKER_LIFT, 0), color, color)


func set_marker(part_id: String, position: Vector3) -> void:
	if _parts.has(part_id):
		(_parts[part_id]["node"] as Node3D).position = position + Vector3(0, MARKER_LIFT, 0)


func set_echo(position: Vector3, shown: bool) -> void:
	if _echo == null:
		var capsule := CapsuleMesh.new()
		capsule.radius = MARKER_RADIUS
		capsule.height = MARKER_HEIGHT
		_echo = ObjectiveVisuals.mesh_node(capsule, ECHO_COLOR, Vector3.ZERO, true)
		add_child(_echo)
	_echo.visible = shown
	_echo.position = position + Vector3(0, MARKER_LIFT, 0)


func is_lit(part_id: String) -> bool:
	return _parts.has(part_id) and bool(_parts[part_id]["on"])


func is_visible_part(part_id: String) -> bool:
	return _parts.has(part_id) and (_parts[part_id]["node"] as Node3D).visible


## Troca a apresentação pelo evento do servidor. Eventos sem peça aqui são ignorados.
func apply_event(ev: Dictionary) -> void:
	match str(ev.get("type", "")):
		"double_plate_changed":
			var pid := str(ev["puzzle_id"])
			_light(pid + "/a", bool(ev["a"]))
			_light(pid + "/b", bool(ev["b"]))
		"platform_solid_changed":
			_show(str(ev["platform_id"]), bool(ev["solid"]))
		"wind_changed":
			_light(str(ev["current_id"]), bool(ev["blowing"]))
		"shell_heard":
			_light(str(ev["shell_id"]), true)
		"sequence_step":
			_light(str(ev["puzzle_id"]) + "/" + str(ev["stone"]), true)
		"sequence_reset":
			_clear_prefix(str(ev["puzzle_id"]) + "/")


func _add(part_id: String, mesh: Mesh, pos: Vector3, idle: Color, lit: Color) -> MeshInstance3D:
	var node := ObjectiveVisuals.mesh_node(mesh, idle, pos)
	add_child(node)
	_parts[part_id] = {"node": node, "idle": idle, "lit": lit, "on": false}
	return node


func _light(part_id: String, on: bool) -> void:
	if not _parts.has(part_id):
		return
	var part: Dictionary = _parts[part_id]
	part["on"] = on
	var node := part["node"] as MeshInstance3D
	ObjectiveVisuals.set_color(node, part["lit"] if on else part["idle"], on)


func _show(part_id: String, shown: bool) -> void:
	if _parts.has(part_id):
		(_parts[part_id]["node"] as Node3D).visible = shown


func _clear_prefix(prefix: String) -> void:
	for part_id in _parts:
		if str(part_id).begins_with(prefix):
			_light(str(part_id), false)
