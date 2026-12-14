class_name ObjectiveChannels
extends RefCounted
## Canais girados segurando E. O tempo é GameConst.CHANNEL_ROTATE_TIME para qualquer escola (T13);
## a Maré só ganha uma animação especial (special_animation), nunca tempo menor.

const SPECIAL_ANIMATION_SCHOOLS: Array[String] = ["mare", "maré"]

var channel_ids: Array[String] = []
var progress: Dictionary = {}  # channel_id -> segundos
var rotated: Dictionary = {}   # channel_id -> true


func _init(p_ids: Array[String]) -> void:
	channel_ids = p_ids
	for id in p_ids:
		progress[id] = 0.0


func rotated_count() -> int:
	return rotated.size()


## holds: [{person_id, channel_id, school}] — quem está segurando E neste passo.
func step(dt: float, holds: Array) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	var held: Dictionary = {}
	for h in holds:
		var cid := str(h.get("channel_id", ""))
		if not channel_ids.has(cid) or rotated.has(cid):
			continue
		if not held.has(cid) or str(h.get("person_id", "")) < str(held[cid].get("person_id", "")):
			held[cid] = h
	for cid in channel_ids:
		if rotated.has(cid):
			continue
		if not held.has(cid):
			progress[cid] = 0.0
			continue
		progress[cid] = float(progress[cid]) + dt
		if float(progress[cid]) >= GameConst.CHANNEL_ROTATE_TIME - GameConst.OBJECTIVE_EPSILON:
			rotated[cid] = true
			var school := str(held[cid].get("school", ""))
			events.append({"type": "channel_state_changed", "channel_id": cid, "rotated": true,
				"person_id": str(held[cid].get("person_id", "")), "school": school,
				"special_animation": SPECIAL_ANIMATION_SCHOOLS.has(school.to_lower())})
	return events


func to_dict() -> Dictionary:
	return {"rotated": rotated.keys(), "progress": progress.duplicate()}


func from_dict(d: Dictionary) -> void:
	rotated.clear()
	for id in d.get("rotated", []):
		rotated[str(id)] = true
	var saved: Dictionary = d.get("progress", {})
	for id in channel_ids:
		progress[id] = float(saved.get(id, 0.0))
