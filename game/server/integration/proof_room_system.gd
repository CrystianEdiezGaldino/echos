class_name ProofRoomSystem
extends RefCounted
## Sala de prova na sessão (Integração). Liga EchoSystem e ObjectiveState à sessão:
##   - grava a trajetória de cada pessoa na sala a cada passo (com a placa sob os pés);
##   - processa a intenção "echo" (V): activate com a geometria da sala; só o dono é reposicionado;
##   - a grade fechada vira obstáculo na sessão (barra o movimento pelo mesmo CharacterSim);
##   - eventos de placa e grade vão para todos; estado de ecos só para o dono.
## Regra de jogo fica aqui e em Ecos/Expedições; o cliente só apresenta.

const ROOM_ID := GameConst.PROOF_ROOM_ID
const ROOM_SCENE := "res://world/rooms/proof_room.tscn"
const PLATE_MARKER := "PlateMarker"
const GATE_MARKER := "GateMarker"
const PLATE_ID := GameConst.PROOF_PLATE_ID
const GATE_ID := GameConst.PROOF_GATE_ID
const INTENT_ECHO := "echo"
const REJECT_OUT_OF_ROOM := "fora_da_sala"
const FALLBACK_PLATE := Vector3(-6.0, 0.0, 0.0)
const FALLBACK_GATE := Vector3(6.0, 0.0, 0.0)

var _session: NetSession
var _echo := EchoSystem.new()
var _objectives := ObjectiveState.new()
var _room: ObjectiveRoom
var _gate_was_open := true
var _last_echo_state: Dictionary = {}


func _init(session: NetSession) -> void:
	_session = session
	var layout := load_layout()
	_room = ObjectiveRoom.new()
	_room.room_id = ROOM_ID
	_room.training = false
	_room.plate = ObjectivePlate.new(PLATE_ID, layout["plate"], true)
	_room.gate = ObjectiveGate.new(GATE_ID, layout["gate"], layout["gate"] - layout["plate"])
	_room.start_position = _room.plate.center + Vector3(-1.0, 0.0, 0.0)
	_objectives.add_room(_room)


## Posições de placa e grade vindas dos marcadores da cena (fonte única do layout).
static func load_layout() -> Dictionary:
	var scene := load(ROOM_SCENE) as PackedScene
	if scene == null:
		push_error("ProofRoomSystem: cena da sala não carregou (%s)" % ROOM_SCENE)
		return {"plate": FALLBACK_PLATE, "gate": FALLBACK_GATE}
	var root := scene.instantiate()
	var plate_node := root.find_child(PLATE_MARKER, true, false) as Node3D
	var gate_node := root.find_child(GATE_MARKER, true, false) as Node3D
	var layout := {
		"plate": plate_node.position if plate_node != null else FALLBACK_PLATE,
		"gate": gate_node.position if gate_node != null else FALLBACK_GATE,
	}
	root.free()
	return layout


## Consultas de estado (testes e relatórios do servidor; nunca escrevem regra).
func gate_open() -> bool:
	return _room.gate.open


func gate_locked() -> bool:
	return _room.gate.locked


func echo_charges(player_id: String) -> int:
	return _echo.get_charges(player_id)


## Posições dos ecos ativos agora. A ponte e a arena (CervoSystem) leem daqui para a travessia e a placa lateral.
func echo_positions() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for item in _echo.get_active_echo_positions():
		out.append(item["position"])
	return out


func on_player_joined(player_id: String) -> void:
	_echo.add_player(player_id)
	_dispatch(_objectives.describe(), player_id)
	_send_echo_state(player_id, true)


func on_player_left(player_id: String) -> void:
	for event in _echo.remove_player(player_id):
		_broadcast_echo_removed(event)


func step(dt: float, ctx: Dictionary) -> void:
	var tick: int = ctx["tick"]
	var players: Dictionary = ctx["players"]
	var positions: Dictionary = ctx["positions"]
	_record_samples(tick, players)
	_handle_echo_intents(tick, ctx["intents"], players)
	for event in _echo.step(dt):
		_broadcast_echo_removed(event)
	var people := _people_in_room(players, positions)
	_dispatch(_objectives.step(dt, people, _echo_contacts()))
	_update_gate_barrier()
	for player_id in people:
		_send_echo_state(player_id, false)


## Geometria usada pelo eco: a cápsula precisa caber no piso e fora das caixas (grade fechada inclusa).
func is_free_position(pos: Vector3) -> bool:
	var r := GameConst.CAPSULE_RADIUS
	var inner := _session.room_bounds(ROOM_ID).grow(-r)
	var flat := Vector2(pos.x, pos.z)
	if not inner.has_point(flat):
		return false
	for box in _session.room_obstacles(ROOM_ID):
		if box.grow(r).has_point(flat):
			return false
	return true


func _record_samples(tick: int, players: Dictionary) -> void:
	for player_id in _sorted_keys(players):
		var player: SessionPlayer = players[player_id]
		if not _echo_room(player.room_id):
			continue
		var pos := player.sim.position
		var plate_id := PLATE_ID if _room.plate.contains(pos) and player.room_id == ROOM_ID else ""
		_echo.record(player_id, tick, pos, player.sim.yaw, plate_id)


## A trajetória grava na sala de prova e na ponte: o eco atravessa a ponte junto com o dono.
static func _echo_room(room_id: String) -> bool:
	return room_id == ROOM_ID or room_id == GameConst.CERVO_ROOM_ID


func _handle_echo_intents(tick: int, intents: Array, players: Dictionary) -> void:
	for item in intents:
		if str(item.get("intent", "")) != INTENT_ECHO:
			continue
		var owner_id: String = item["player_id"]
		var owner: SessionPlayer = players.get(owner_id)
		if owner == null:
			continue
		if owner.room_id != ROOM_ID:
			_session.send_event(owner_id, "echo_result", {"result": REJECT_OUT_OF_ROOM})
			continue
		var result := _echo.activate(owner_id, tick, Callable(self, "is_free_position"))
		var outcome: String = result["result"]
		if outcome == "confirmed":
			_session.reposition_player(owner_id, result["reposition"], float(result["reposition_yaw"]))
			_session.broadcast_event("echo_spawned", {
				"echo_id": result["echo_id"],
				"owner_id": owner_id,
				"path": result["path"],
				"start_time": result["start_time"],
			})
		_session.send_event(owner_id, "echo_result", {"result": outcome})


func _people_in_room(players: Dictionary, positions: Dictionary) -> Dictionary:
	var people := {}
	for player_id in _sorted_keys(players):
		var player: SessionPlayer = players[player_id]
		if player.room_id == ROOM_ID:
			people[player_id] = positions[player_id]
	return people


func _echo_contacts() -> Array:
	var contacts: Array = []
	for item in _echo.get_active_echo_positions():
		contacts.append({
			"id": item["echo_id"],
			"position": item["position"],
			"authorized": bool(item["can_press_plate"]),
		})
	return contacts


## Grade fechada = barreira na sessão, na linha da grade e inteira na largura da sala.
func _update_gate_barrier() -> void:
	if _room.gate.open == _gate_was_open:
		return
	_gate_was_open = _room.gate.open
	var obstacles: Array[Rect2] = []
	if not _room.gate.open:
		obstacles.append(_gate_barrier_rect())
	_session.set_room_obstacles(ROOM_ID, obstacles)


func _gate_barrier_rect() -> Rect2:
	var gate := _room.gate
	var side := Vector3(-gate.direction.z, 0.0, gate.direction.x)
	var ends := [gate.position + side * gate.half_width, gate.position - side * gate.half_width]
	var low := Vector2(minf(ends[0].x, ends[1].x), minf(ends[0].z, ends[1].z))
	var high := Vector2(maxf(ends[0].x, ends[1].x), maxf(ends[0].z, ends[1].z))
	var pad := Vector2.ONE * GameConst.GATE_BARRIER_THICKNESS * 0.5
	return Rect2(low - pad, high - low + pad * 2.0)


func _dispatch(events: Array[Dictionary], only_to: String = "") -> void:
	for event in events:
		var kind: String = event.get("type", "")
		var data := {}
		match kind:
			"plate_contact_changed":
				data = {"plate_id": event["plate_id"], "active": event["active"]}
			"gate_state_changed":
				data = {"gate_id": event["gate_id"], "open": event["open"], "locked": event["locked"]}
			_:
				continue
		if only_to == "":
			_session.broadcast_event(kind, data)
		else:
			_session.send_event(only_to, kind, data)


func _broadcast_echo_removed(event: Dictionary) -> void:
	_session.broadcast_event("echo_removed", {"echo_id": event["echo_id"]})


func _send_echo_state(player_id: String, force: bool) -> void:
	var state := _echo.get_state(player_id, Callable(self, "is_free_position"))
	var key := {
		"charges": state["charges"],
		"history_seconds": snappedf(float(state["history_seconds"]), GameConst.ECHO_STATE_SNAP),
		"safe_point": state["safe_point"],
		"active": state["active"],
	}
	if not force and key == _last_echo_state.get(player_id, {}):
		return
	_last_echo_state[player_id] = key
	_session.send_event(player_id, "echo_state", key)


static func _sorted_keys(dict: Dictionary) -> Array:
	var keys := dict.keys()
	keys.sort()
	return keys


## Jogador voltou depois de cair (reconnect): reenvia o estado da sala, o do eco e o trecho restante do eco ativo.
func on_player_resumed(player_id: String) -> void:
	_dispatch(_objectives.describe(), player_id)
	_send_echo_state(player_id, true)
	var snap := _echo.get_snapshot(player_id)
	if snap.is_empty() or float(snap.get("duration", 0.0)) <= 0.0:
		return
	_session.send_event(player_id, "echo_spawned", {
		"echo_id": snap["echo_id"],
		"owner_id": snap["owner_id"],
		"path": snap["path"],
		"start_time": snap["start_time"],
	})
