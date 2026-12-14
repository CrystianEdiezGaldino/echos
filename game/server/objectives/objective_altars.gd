class_name ObjectiveAltars
extends RefCounted
## Altares da cisterna: acendem uma vez cada, em qualquer ordem. Idempotente por id:
## pedidos repetidos ou simultâneos do mesmo altar contam um único incremento (T04).

var altar_ids: Array[String] = []
var lit: Dictionary = {}  # altar_id -> true
var complete := false


func _init(p_ids: Array[String]) -> void:
	altar_ids = p_ids


func lit_count() -> int:
	return lit.size()


## requests: [{person_id, altar_id}]. A ordem é fixada por (person_id, altar_id) p/ determinismo.
func activate(requests: Array) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	var sorted_requests := requests.duplicate()
	sorted_requests.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return str(a.get("person_id", "")) < str(b.get("person_id", "")))
	for r in sorted_requests:
		var altar_id := str(r.get("altar_id", ""))
		if not altar_ids.has(altar_id):
			push_warning("Altar desconhecido: %s" % altar_id)
			continue
		if lit.has(altar_id):
			continue
		lit[altar_id] = true
		events.append({"type": "altar_state_changed", "altar_id": altar_id, "lit": true,
			"person_id": str(r.get("person_id", "")), "lit_count": lit.size(), "total": altar_ids.size()})
	if not complete and lit.size() == altar_ids.size() and not altar_ids.is_empty():
		complete = true
		events.append({"type": "altars_complete"})
	return events


func to_dict() -> Dictionary:
	return {"lit": lit.keys(), "complete": complete}


func from_dict(d: Dictionary) -> void:
	lit.clear()
	for id in d.get("lit", []):
		lit[str(id)] = true
	complete = bool(d.get("complete", false))
