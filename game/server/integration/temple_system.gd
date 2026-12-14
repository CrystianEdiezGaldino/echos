class_name TempleSystem
extends RefCounted
## Templo das Marés na sessão (Integração). Sala ao norte da sala de prova, ligada por porta.
##   - três altares acendem com E; a regra (cada altar acende uma vez, em qualquer ordem) vem de
##     ObjectiveState, que só aceita altares depois de "Iniciar expedição";
##   - cada altar aceito vai ao MissionSystem como altar_lit(altar_id): M03 conta os distintos;
##   - o sino fica trancado até M04 (bell_unlocked). Tocar trancado só avisa; liberado, pede M05.
## O cliente só apresenta: altar_state_changed e bell_state_changed saem do servidor.

var _session: NetSession
var _missions: MissionSystem
var _objectives: ObjectiveState
var _pending_altars: Array[Dictionary] = []
var _bell_sent: Array = [false, false]     # [enabled (Cervo libertado), rung]
var _bell_warned: Dictionary = {}          # player_id -> true (aviso de sino trancado já dado nesta batida)


func _init(session: NetSession, missions: MissionSystem) -> void:
	_session = session
	_missions = missions
	_objectives = ObjectiveState.new({"altar_ids": GameConst.TEMPLE_ALTAR_IDS, "channel_ids": [],
		"bell_id": GameConst.TEMPLE_BELL_ID})
	var no_obstacles: Array[Rect2] = []
	session.define_room(GameConst.TEMPLE_ROOM_ID, GameConst.TEMPLE_BOUNDS, no_obstacles)
	_register_doors()
	_register_altars()
	_session.register_interactable({"id": GameConst.TEMPLE_BELL_ID, "type": "objective",
		"room": GameConst.TEMPLE_ROOM_ID, "position": GameConst.TEMPLE_BELL_POS, "name": "Sino",
		"label": "Tocar o sino", "duration": GameConst.BELL_INTERACT_TIME,
		"on_complete": Callable(self, "_on_bell_held")})
	missions.expedition_begun.connect(_on_expedition_started)


## Passo da sessão: aplica os altares pedidos neste passo, avisa sino trancado e envia o que mudou.
func step(dt: float, ctx: Dictionary) -> void:
	_warn_locked_bell(ctx.get("players", {}))
	var commands := {"altar_activations": _take_pending_altars()}
	_dispatch(_objectives.step(dt, {}, [], commands))
	_sync_bell()


## Cervo libertado: o sino passa a responder (chamado pelo CervoSystem).
func free_guardian() -> void:
	_objectives.free_guardian()


func altar_lit(altar_id: String) -> bool:
	return _objectives.altars.lit.has(altar_id)


func bell_enabled() -> bool:
	return _missions.run_flag("bell_unlocked")


func on_player_joined(player_id: String) -> void:
	_send_state(player_id)


func on_player_resumed(player_id: String) -> void:
	_send_state(player_id)


func _register_doors() -> void:
	_session.register_interactable({"id": GameConst.TEMPLE_DOOR_IN_ID, "type": "npc",
		"room": GameConst.PROOF_ROOM_ID, "position": GameConst.TEMPLE_DOOR_IN, "name": "Porta",
		"label": "Entrar no templo", "on_complete": Callable(self, "_enter_temple")})
	_session.register_interactable({"id": GameConst.TEMPLE_DOOR_OUT_ID, "type": "npc",
		"room": GameConst.TEMPLE_ROOM_ID, "position": GameConst.TEMPLE_DOOR_OUT, "name": "Porta",
		"label": "Voltar à sala de prova", "on_complete": Callable(self, "_leave_temple")})


func _register_altars() -> void:
	var ids: Array = GameConst.TEMPLE_ALTAR_IDS
	var spots: Array = GameConst.TEMPLE_ALTAR_POS
	for i in ids.size():
		_session.register_interactable({"id": str(ids[i]), "type": "objective",
			"room": GameConst.TEMPLE_ROOM_ID, "position": spots[i], "name": "Altar",
			"label": "Acender altar", "on_complete": Callable(self, "_on_altar_pressed")})


func _enter_temple(player_id: String, _target_id: String) -> void:
	_session.move_player_to_room(player_id, GameConst.TEMPLE_ROOM_ID, GameConst.TEMPLE_SPAWN)


func _leave_temple(player_id: String, _target_id: String) -> void:
	_session.move_player_to_room(player_id, GameConst.PROOF_ROOM_ID, GameConst.TEMPLE_PROOF_RETURN)


func _on_expedition_started() -> void:
	_objectives.start_expedition()


func _on_altar_pressed(player_id: String, target_id: String) -> void:
	if _objectives.phase != ObjectiveState.Phase.RUNNING:
		_notice(player_id, GameConst.TEMPLE_ALTAR_WAIT_TEXT)
		return
	_pending_altars.append({"person_id": player_id, "altar_id": target_id})


## Dois segundos de E concluídos. Vence só se a expedição ainda corre; no limite exato perde.
func _on_bell_held(player_id: String, _target_id: String) -> void:
	if not bell_enabled():
		_notice(player_id, GameConst.TEMPLE_BELL_LOCKED_TEXT)
		return
	if _objectives.phase == ObjectiveState.Phase.LOBBY:
		_notice(player_id, GameConst.BELL_NOT_STARTED_TEXT)
		return
	var in_time := _objectives.phase == ObjectiveState.Phase.RUNNING and not _objectives.clock.expired
	if not in_time or _objectives.clock.time_left() <= GameConst.OBJECTIVE_EPSILON:
		_notice(player_id, GameConst.BELL_LATE_TEXT)
		return
	_objectives.phase = ObjectiveState.Phase.COMPLETED
	_objectives.clock.stop()
	_missions.push_event({"type": MissionIds.EV_BELL_RUNG, "actor": player_id})


## Quem segura E no sino antes de ele ser liberado recebe o aviso logo no início, não só ao fim de 2 s.
func _warn_locked_bell(players: Dictionary) -> void:
	for pid in players:
		var player: SessionPlayer = players[pid]
		var on_bell := str(player.channel.get("target_id", "")) == GameConst.TEMPLE_BELL_ID
		if not on_bell:
			_bell_warned.erase(pid)
			continue
		if bell_enabled() or _bell_warned.has(pid):
			continue
		_bell_warned[pid] = true
		_notice(pid, GameConst.TEMPLE_BELL_LOCKED_TEXT)


func _take_pending_altars() -> Array[Dictionary]:
	var out := _pending_altars.duplicate()
	_pending_altars.clear()
	return out


func _dispatch(events: Array[Dictionary]) -> void:
	for e in events:
		match str(e.get("type", "")):
			"altar_state_changed":
				var altar_id := str(e["altar_id"])
				_session.broadcast_event("altar_state_changed", {"altar_id": altar_id, "lit": bool(e["lit"])})
				_missions.push_event({"type": MissionIds.EV_ALTAR_LIT, "altar_id": altar_id,
					"person_id": str(e.get("person_id", ""))})
			"expedition_expired":
				_missions.push_event({"type": MissionIds.EV_TIME_EXPIRED})
				_session.broadcast_event("expedition_expired", {})


func _sync_bell() -> void:
	var state := [bell_enabled(), _missions.run_flag("bell_rung")]
	if state == _bell_sent:
		return
	_bell_sent = state
	_session.broadcast_event("bell_state_changed", _bell_data())


func _send_state(player_id: String) -> void:
	for altar_id in GameConst.TEMPLE_ALTAR_IDS:
		_session.send_event(player_id, "altar_state_changed",
			{"altar_id": str(altar_id), "lit": altar_lit(str(altar_id))})
	_session.send_event(player_id, "bell_state_changed", _bell_data())


func _bell_data() -> Dictionary:
	return {"bell_id": GameConst.TEMPLE_BELL_ID, "enabled": bell_enabled(),
		"rung": _missions.run_flag("bell_rung")}


func _notice(player_id: String, text: String) -> void:
	_session.send_event(player_id, "subtitle", {"text": text, "direction": Vector3.ZERO,
		"duration": GameConst.TEMPLE_NOTICE_SECONDS})
