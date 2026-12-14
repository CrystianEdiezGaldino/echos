class_name ExpHelpers
extends RefCounted
## Utilidades dos testes de expedição (sem lógica de jogo).

const DT := GameConst.SIM_DT


static func count_type(events: Array, type: String) -> int:
	var n := 0
	for e in events:
		if e.get("type", "") == type:
			n += 1
	return n


static func of_type(events: Array, type: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for e in events:
		if e.get("type", "") == type:
			out.append(e)
	return out


static func echo_on(pos: Vector3, authorized: bool = true) -> Array:
	return [{"id": "echo_1", "position": pos, "authorized": authorized}]
