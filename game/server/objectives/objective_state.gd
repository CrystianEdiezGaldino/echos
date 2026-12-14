class_name ObjectiveState
extends RefCounted
## Estado agregado dos objetivos de uma expedição (servidor, puro e determinístico).
##
## Entradas por passo: step(dt, people, echoes, commands)
##   people   {person_id: Vector3}
##   echoes   [{id: String, position: Vector3, authorized: bool}]   (eco autorizado a pressionar placas)
##   commands {"altar_activations": [{person_id, altar_id}],
##             "channel_holds":     [{person_id, channel_id, school}],
##             "bell_holds":        [person_id, ...]}
## Saída: Array[Dictionary] de eventos, cada um com "type". Os de mesmo nome do EventBus levam os
## mesmos campos do sinal: plate_contact_changed, gate_state_changed, expedition_timer_changed,
## expedition_timer_warning, altar_state_changed, channel_state_changed, bell_state_changed,
## interact_progress. Extras do servidor: echo_charges_restore, training_failed, expedition_fall,
## expedition_started, expedition_expired, expedition_completed, altars_complete, bell_result.
## Chamadas fora do passo (start_expedition, free_guardian, handle_fall) enfileiram eventos que
## saem no próximo step()/drain_events().

enum Phase { LOBBY, RUNNING, COMPLETED, FAILED }

const PHASE_NAMES: Array[String] = ["lobby", "running", "completed", "failed"]
const DEFAULT_ALTARS: Array[String] = ["altar_1", "altar_2", "altar_3"]
const DEFAULT_CHANNELS: Array[String] = ["channel_1", "channel_2", "channel_3"]

var phase: Phase = Phase.LOBBY
var rooms: Dictionary = {}  # room_id -> ObjectiveRoom
var clock: ObjectiveClock
var altars: ObjectiveAltars
var channels: ObjectiveChannels
var bell: ObjectiveBell
var spawn_position := Vector3.ZERO
var safe_platforms: Dictionary = {}  # person_id -> Vector3
var _events: Array[Dictionary] = []


## config opcional: expedition_time, altar_ids, channel_ids, bell_id, spawn_position.
func _init(config: Dictionary = {}) -> void:
	clock = ObjectiveClock.new(float(config.get("expedition_time", GameConst.EXPEDITION_TIME)))
	var altar_ids: Array[String] = []
	altar_ids.assign(config.get("altar_ids", DEFAULT_ALTARS))
	var channel_ids: Array[String] = []
	channel_ids.assign(config.get("channel_ids", DEFAULT_CHANNELS))
	altars = ObjectiveAltars.new(altar_ids)
	channels = ObjectiveChannels.new(channel_ids)
	bell = ObjectiveBell.new(str(config.get("bell_id", "bell")))
	spawn_position = config.get("spawn_position", Vector3.ZERO)


func add_room(room: ObjectiveRoom) -> void:
	if not room.is_valid():
		push_error("Sala %s inválida: placa–grade acima de %.0f m" % [room.room_id, GameConst.MAX_PLATE_TO_LOCK])
		return
	rooms[room.room_id] = room


func phase_name() -> String:
	return PHASE_NAMES[phase]


func time_left() -> float:
	return clock.time_left()


func is_gate_open(gate_id: String) -> bool:
	for room: ObjectiveRoom in rooms.values():
		if room.gate.gate_id == gate_id:
			return room.gate.open
	return false


func is_gate_locked(gate_id: String) -> bool:
	for room: ObjectiveRoom in rooms.values():
		if room.gate.gate_id == gate_id:
			return room.gate.locked
	return false


## Depois que todos confirmarem presença. Só vale uma vez.
func start_expedition() -> void:
	if phase != Phase.LOBBY:
		return
	phase = Phase.RUNNING
	_events.append({"type": "expedition_started", "seconds_left": clock.time_left()})
	_events.append_array(clock.start())


## Entrada externa: Cervo da Maré libertado (IA/Missões). Habilita o sino.
func free_guardian() -> void:
	_events.append_array(bell.enable())


func set_safe_platform(person_id: String, position: Vector3) -> void:
	safe_platforms[person_id] = position


## Queda. context: "auto" (expedição em andamento = "expedition", senão "training"), "expedition" ou "training".
## Devolve o mesmo evento que enfileira. Expedição: hp_loss e return_position (última plataforma segura).
## Treino: sem perda de PV, devolve à borda (training_failed).
func handle_fall(person_id: String, hp_current: int, hp_max: int, context: String = "auto") -> Dictionary:
	var kind := context
	if kind == "auto":
		kind = "expedition" if phase == Phase.RUNNING else "training"
	var event: Dictionary
	if kind == "expedition":
		var loss := ObjectiveFall.expedition_hp_loss(hp_current, hp_max)
		event = {"type": "expedition_fall", "person_id": person_id, "hp_loss": loss,
			"hp_after": hp_current - loss, "return_position": safe_platforms.get(person_id, spawn_position)}
	else:
		event = {"type": "training_failed", "room_id": _training_room_id(), "reason": "fall",
			"person_ids": [person_id], "return_position": _training_return_position(), "hp_loss": 0}
	_events.append(event)
	return event


func step(dt: float, people: Dictionary, echoes: Array, commands: Dictionary = {}) -> Array[Dictionary]:
	var room_ids: Array = rooms.keys()
	room_ids.sort()
	for rid in room_ids:
		_events.append_array((rooms[rid] as ObjectiveRoom).step(people, echoes))
	if phase == Phase.RUNNING:
		_step_expedition(dt, commands)
	return drain_events()


func drain_events() -> Array[Dictionary]:
	var out := _events
	_events = []
	return out


func _step_expedition(dt: float, commands: Dictionary) -> void:
	_events.append_array(clock.step(dt))
	_events.append_array(altars.activate(commands.get("altar_activations", [])))
	_events.append_array(channels.step(dt, commands.get("channel_holds", [])))
	_events.append_array(bell.step(dt, commands.get("bell_holds", []), clock.expired, true))
	if bell.rung:
		phase = Phase.COMPLETED
		clock.stop()
		_events.append({"type": "expedition_completed", "seconds_left": clock.time_left()})
	elif clock.expired:
		phase = Phase.FAILED


func _training_room_id() -> String:
	for room: ObjectiveRoom in rooms.values():
		if room.training:
			return room.room_id
	return ""


func _training_return_position() -> Vector3:
	for room: ObjectiveRoom in rooms.values():
		if room.training:
			return room.start_position
	return spawn_position


## Estado serializável (JSON-seguro) para reconexão.
func snapshot() -> Dictionary:
	var room_data := {}
	for rid in rooms:
		room_data[rid] = (rooms[rid] as ObjectiveRoom).to_dict()
	var platforms := {}
	for pid in safe_platforms:
		var v: Vector3 = safe_platforms[pid]
		platforms[pid] = [v.x, v.y, v.z]
	return {"phase": phase_name(), "clock": clock.to_dict(), "rooms": room_data, "altars": altars.to_dict(),
		"channels": channels.to_dict(), "bell": bell.to_dict(), "safe_platforms": platforms}


## Restaura um snapshot (inclusive vindo de JSON). As salas devem já ter sido adicionadas.
func restore(d: Dictionary) -> void:
	phase = maxi(PHASE_NAMES.find(str(d.get("phase", "lobby"))), 0) as Phase
	clock.from_dict(d.get("clock", {}))
	altars.from_dict(d.get("altars", {}))
	channels.from_dict(d.get("channels", {}))
	bell.from_dict(d.get("bell", {}))
	var room_data: Dictionary = d.get("rooms", {})
	for rid in room_data:
		if rooms.has(rid):
			(rooms[rid] as ObjectiveRoom).from_dict(room_data[rid])
	safe_platforms.clear()
	var platforms: Dictionary = d.get("safe_platforms", {})
	for pid in platforms:
		var a: Array = platforms[pid]
		safe_platforms[str(pid)] = Vector3(float(a[0]), float(a[1]), float(a[2]))


## Eventos que descrevem o estado atual, para o cliente que reconecta (cliente só apresenta).
func describe() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for rid in rooms:
		out.append_array((rooms[rid] as ObjectiveRoom).describe())
	for id in altars.altar_ids:
		out.append({"type": "altar_state_changed", "altar_id": id, "lit": altars.lit.has(id)})
	for id in channels.channel_ids:
		out.append({"type": "channel_state_changed", "channel_id": id, "rotated": channels.rotated.has(id)})
	out.append({"type": "bell_state_changed", "bell_id": bell.bell_id, "enabled": bell.enabled, "rung": bell.rung})
	out.append({"type": "expedition_timer_changed", "seconds_left": clock.time_left()})
	return out
