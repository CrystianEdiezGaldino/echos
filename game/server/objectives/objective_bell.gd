class_name ObjectiveBell
extends RefCounted
## Sino do farol. Habilitado só após libertar o Cervo (entrada externa). A interação de 2 s
## vence apenas se concluída ANTES do limite: o relógio avança primeiro no passo, então
## concluir exatamente no limite (ou depois) perde (T07).

var bell_id: String
var enabled := false
var rung := false
var lost := false
var progress := 0.0
var holder := ""


func _init(p_id: String = "bell") -> void:
	bell_id = p_id


func enable() -> Array[Dictionary]:
	if enabled:
		return []
	enabled = true
	return [_state_event()]


## holders: ids segurando E junto do sino (alcance já validado pela rede).
## time_up: o relógio chegou a zero neste passo ou antes. active: expedição em andamento.
func step(dt: float, holders: Array, time_up: bool, active: bool) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	if rung or lost or not enabled or not active:
		return events
	if time_up:
		var attempted := progress > 0.0 or not holders.is_empty()
		lost = true
		_reset()
		if attempted:
			events.append({"type": "bell_result", "bell_id": bell_id, "won": false, "reason": "time"})
		return events
	if holders.is_empty():
		if progress > 0.0:
			_reset()
			events.append(_progress_event("", -1.0))
		return events
	var sorted_holders := holders.duplicate()
	sorted_holders.sort()
	var who := str(sorted_holders[0])
	if who != holder:
		progress = 0.0
		holder = who
	progress += dt
	if progress >= GameConst.BELL_INTERACT_TIME - GameConst.OBJECTIVE_EPSILON:
		rung = true
		events.append(_progress_event(who, 1.0))
		events.append(_state_event())
		events.append({"type": "bell_result", "bell_id": bell_id, "won": true, "person_id": who})
		_reset()
		return events
	events.append(_progress_event(who, progress / GameConst.BELL_INTERACT_TIME))
	return events


func _reset() -> void:
	progress = 0.0
	holder = ""


func _state_event() -> Dictionary:
	return {"type": "bell_state_changed", "bell_id": bell_id, "enabled": enabled, "rung": rung}


func _progress_event(person_id: String, value: float) -> Dictionary:
	return {"type": "interact_progress", "target_id": bell_id, "person_id": person_id, "progress": value}


func to_dict() -> Dictionary:
	return {"enabled": enabled, "rung": rung, "lost": lost}


func from_dict(d: Dictionary) -> void:
	enabled = bool(d.get("enabled", false))
	rung = bool(d.get("rung", false))
	lost = bool(d.get("lost", false))
	_reset()
