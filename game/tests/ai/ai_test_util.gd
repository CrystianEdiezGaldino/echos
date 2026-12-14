class_name AiTestUtil
extends RefCounted
## Utilidades dos testes de IA (não é teste: não começa com test_).

const DT := 0.05


static func target(id: String, pos: Vector3, alive: bool = true) -> Dictionary:
	return {"id": id, "pos": pos, "alive": alive}


static func of_type(events: Array, type: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for e in events:
		if e["type"] == type:
			out.append(e)
	return out


static func of_kind(events: Array, type: String, kind: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for e in events:
		if e["type"] == type and e.get("kind", "") == kind:
			out.append(e)
	return out


## Avança o Cervo até surgir um aviso do tipo `kind` ou estourar `max_seconds`.
## Devolve {events, warning} (warning vazio se não surgiu).
static func run_until_warning(boss: AiCervoDaMare, kind: String, targets: Array,
		echoes: Array, max_seconds: float) -> Dictionary:
	var all: Array[Dictionary] = []
	var t := 0.0
	while t < max_seconds:
		var ev := boss.step(DT, targets, echoes)
		t += DT
		all.append_array(ev)
		var found := of_kind(ev, "warning", kind)
		if not found.is_empty():
			return {"events": all, "warning": found[0]}
	return {"events": all, "warning": {}}


static func run_for(boss: AiCervoDaMare, seconds: float, targets: Array, echoes: Array = []) -> Array[Dictionary]:
	var all: Array[Dictionary] = []
	var t := 0.0
	while t < seconds:
		all.append_array(boss.step(DT, targets, echoes))
		t += DT
	return all
