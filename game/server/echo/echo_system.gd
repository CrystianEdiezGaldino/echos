class_name EchoSystem
extends RefCounted
## Ecos de uma sala no servidor. Lógica pura e determinística: sem nós, sem rede,
## sem acesso a PV, mana, vigor, recargas, saque, relógio, inimigos ou aliados.
## Uso: add_player() ao entrar; record() e step(dt, ctx) a cada passo; activate() ao receber V.

var _histories := {}   # player_id -> EchoHistory
var _charges := {}     # player_id -> int
var _echoes := {}      # player_id -> EchoInstance (um ativo por pessoa)
var _next_id := 1


func add_player(player_id: String) -> void:
	if _histories.has(player_id):
		return
	_histories[player_id] = EchoHistory.new()
	_charges[player_id] = GameConst.ECHO_CHARGES


func remove_player(player_id: String) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	if _echoes.has(player_id):
		events.append(_removed_event(_echoes[player_id]))
		_echoes.erase(player_id)
	_histories.erase(player_id)
	_charges.erase(player_id)
	return events


## Grava a amostra do passo. plate_id = placa sob os pés do jogador ("" se nenhuma).
func record(player_id: String, tick: int, position: Vector3, yaw: float, plate_id: String = "") -> void:
	if not _histories.has(player_id):
		add_player(player_id)
	(_histories[player_id] as EchoHistory).record(tick, position, yaw, plate_id)


func get_charges(player_id: String) -> int:
	return int(_charges.get(player_id, 0))


func has_active_echo(player_id: String) -> bool:
	return _echoes.has(player_id)


## Dados para EventBus.echo_state_changed: charges, history_seconds, safe_point, active.
func get_state(player_id: String, is_position_free: Callable) -> Dictionary:
	var h: EchoHistory = _histories.get(player_id)
	var seconds := 0.0 if h == null else h.seconds_available()
	var safe := false if h == null else h.has_safe_point(is_position_free)
	return {
		"charges": get_charges(player_id),
		"history_seconds": seconds,
		"safe_point": safe,
		"active": has_active_echo(player_id),
	}


## Processa V. is_position_free(pos: Vector3) -> bool. Resultado em "result":
## confirmed / no_history / blocked / no_charges / already_active.
## Só gasta carga em "confirmed". Em "confirmed" o dicionário traz também os dados do eco
## (EchoInstance.to_dict), "path", "start_time", "reposition", "reposition_yaw" e "charges".
func activate(player_id: String, tick: int, is_position_free: Callable) -> Dictionary:
	if _echoes.has(player_id):
		return {"result": "already_active"}
	var h: EchoHistory = _histories.get(player_id)
	if h == null:
		return {"result": "no_history"}
	if get_charges(player_id) <= 0:
		return {"result": "no_charges"}
	if h.last_valid_start() < 0:
		return {"result": "no_history"}
	var start := h.find_start(is_position_free)
	if start < 0:
		return {"result": "blocked"}
	return _confirm(player_id, tick, h, start)


func _confirm(player_id: String, tick: int, h: EchoHistory, start: int) -> Dictionary:
	var inst := EchoInstance.create("echo_%d" % _next_id, player_id, tick, h, start)
	_next_id += 1
	_echoes[player_id] = inst
	_charges[player_id] = get_charges(player_id) - 1
	var result := inst.to_dict()
	result["result"] = "confirmed"
	result["path"] = inst.path()
	result["start_time"] = float(tick) * GameConst.SIM_DT
	result["reposition"] = inst.position_at_step(0)   # só o dono é reposicionado
	result["reposition_yaw"] = inst.yaw_at_step(0)
	result["charges"] = get_charges(player_id)
	h.clear()   # o trecho foi consumido; novo histórico recomeça do ponto atual
	return result


## Avança ecos ativos. ctx reservado (ex.: {"tick": n}). Retorna eventos para repassar:
## {"type": "echo_removed", "echo_id", "owner_id"}.
func step(dt: float, _ctx: Dictionary = {}) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	for player_id in _echoes.keys():
		var inst: EchoInstance = _echoes[player_id]
		if inst.step(dt):
			events.append(_removed_event(inst))
			_echoes.erase(player_id)
	return events


## Para a lógica de placas: um item por eco ativo.
## echo_id, owner_id, position, yaw, on_plate (contato gravado) e as flags de proibição.
func get_active_echo_positions() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for player_id in _echoes:
		var inst: EchoInstance = _echoes[player_id]
		var i := inst.current_step()
		out.append({
			"echo_id": inst.echo_id,
			"owner_id": inst.owner_id,
			"position": inst.position_at_step(i),
			"yaw": inst.yaw_at_step(i),
			"on_plate": inst.on_plate_at_step(i),
			"can_attack": EchoInstance.CAN_ATTACK,
			"can_collect": EchoInstance.CAN_COLLECT,
			"can_revive": EchoInstance.CAN_REVIVE,
			"can_ring_bell": EchoInstance.CAN_RING_BELL,
			"can_spawn_echo": EchoInstance.CAN_SPAWN_ECHO,
			"can_press_plate": EchoInstance.CAN_PRESS_PLATE,
		})
	return out


## Reconexão: trecho restante do eco ativo do jogador ({} se não há).
func get_snapshot(player_id: String) -> Dictionary:
	if not _echoes.has(player_id):
		return {}
	var inst: EchoInstance = _echoes[player_id]
	var d := inst.to_dict(inst.current_step())
	d["start_time"] = float(inst.start_tick + inst.current_step()) * GameConst.SIM_DT
	d["path"] = EchoInstance.from_dict(d).path()
	return d


## Troca de sala: remove ecos, limpa históricos e repõe cargas.
func on_room_changed(_room_id: String) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	for player_id in _echoes:
		events.append(_removed_event(_echoes[player_id]))
	_echoes.clear()
	for player_id in _histories:
		(_histories[player_id] as EchoHistory).clear()
	reset_charges()
	return events


## Repõe cargas (placa de treino ao fechar a grade, reinício de desafio). "" = todos.
func reset_charges(player_id: String = "") -> void:
	for id in _charges.keys():
		if player_id == "" or id == player_id:
			_charges[id] = GameConst.ECHO_CHARGES


func _removed_event(inst: EchoInstance) -> Dictionary:
	return {"type": "echo_removed", "echo_id": inst.echo_id, "owner_id": inst.owner_id}
