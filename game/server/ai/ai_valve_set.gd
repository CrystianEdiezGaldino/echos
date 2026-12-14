class_name AiValveSet
extends RefCounted
## Conjunto de válvulas de um encontro (Garça de Cinza usa duas).

var valves: Array[AiValve] = []


func _init(positions: Array, press_range: float, hold_time: float) -> void:
	for i in positions.size():
		valves.append(AiValve.new("valvula_%d" % (i + 1), positions[i], press_range, hold_time))


func step(dt: float, pressers: Array, clock: float) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	for valve in valves:
		events.append_array(valve.step(dt, pressers, clock))
	return events


func all_open() -> bool:
	for valve in valves:
		if not valve.open:
			return false
	return not valves.is_empty()
