class_name ObjectiveRoom
extends RefCounted
## Sala de prova: placa de 2 m, grade a 12 m e trava. A primeira travessia válida (grade aberta no
## início do passo) trava a grade aberta para todos. Em sala de treino, ao fechar a grade sem trava
## sai o evento de repor cargas do eco e a falha de treino (devolver à borda).

var room_id: String
var training: bool
var plate: ObjectivePlate
var gate: ObjectiveGate
var start_position: Vector3
var _previous: Dictionary = {}  # person_id -> Vector3 do passo anterior


## Layout padrão (24 × 16 m): placa a 6 m do centro, grade a GATE_DISTANCE dela, borda de entrada a 11 m.
static func create_proof_room(p_room_id: String, p_training: bool, origin: Vector3 = Vector3.ZERO,
		direction: Vector3 = Vector3.RIGHT, plate_accepts_echo: bool = true) -> ObjectiveRoom:
	var dir := Vector3(direction.x, 0.0, direction.z).normalized()
	var plate_center := origin - dir * (GameConst.PROOF_ROOM_SIZE.x * 0.25)
	var room := ObjectiveRoom.new()
	room.room_id = p_room_id
	room.training = p_training
	room.plate = ObjectivePlate.new(p_room_id + "/plate", plate_center, plate_accepts_echo)
	room.gate = ObjectiveGate.new(p_room_id + "/gate", plate_center + dir * GameConst.GATE_DISTANCE, dir)
	room.start_position = origin - dir * (GameConst.PROOF_ROOM_SIZE.x * 0.5 - 1.0)
	return room


## Distância placa–grade dentro do limite de geração (14 m)?
func is_valid() -> bool:
	return plate.center.distance_to(gate.position) <= GameConst.MAX_PLATE_TO_LOCK


func step(people: Dictionary, echoes: Array) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	_check_crossings(people, events)
	events.append_array(plate.update(people, echoes))
	_update_gate(people, events)
	_remember(people)
	return events


func _check_crossings(people: Dictionary, events: Array[Dictionary]) -> void:
	if gate.locked or not gate.open:
		return
	var ids: Array = people.keys()
	ids.sort()
	for pid in ids:
		if not _previous.has(pid):
			continue
		if gate.crossed(_previous[pid], people[pid]):
			gate.locked = true
			events.append(_gate_event(str(pid)))
			return


func _update_gate(people: Dictionary, events: Array[Dictionary]) -> void:
	var want_open := plate.active or gate.locked
	if want_open == gate.open:
		return
	gate.open = want_open
	events.append(_gate_event(""))
	if want_open or not training:
		return
	var ids: Array[String] = []
	for pid in people:
		ids.append(str(pid))
	ids.sort()
	events.append({"type": "echo_charges_restore", "room_id": room_id, "person_ids": ids})
	events.append({"type": "training_failed", "room_id": room_id, "reason": "gate_closed",
		"person_ids": ids, "return_position": start_position})


func _remember(people: Dictionary) -> void:
	_previous.clear()
	for pid in people:
		_previous[pid] = people[pid]


func _gate_event(person_id: String) -> Dictionary:
	return {"type": "gate_state_changed", "gate_id": gate.gate_id, "open": gate.open,
		"locked": gate.locked, "person_id": person_id}


func to_dict() -> Dictionary:
	return {"plate_active": plate.active, "plate_sources": plate.sources.duplicate(),
		"gate_open": gate.open, "gate_locked": gate.locked}


func from_dict(d: Dictionary) -> void:
	plate.active = bool(d.get("plate_active", false))
	plate.sources.clear()
	for s in d.get("plate_sources", []):
		plate.sources.append(str(s))
	gate.locked = bool(d.get("gate_locked", false))
	gate.open = bool(d.get("gate_open", false)) or gate.locked
	_previous.clear()


## Eventos que descrevem o estado atual (para quem reconecta).
func describe() -> Array[Dictionary]:
	return [{"type": "plate_contact_changed", "plate_id": plate.plate_id, "active": plate.active}, _gate_event("")]
