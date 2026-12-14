class_name PuzzleTalkingShell
extends RefCounted
## Concha que fala (14-Roteiro, capítulo 6): E perto de uma concha toca a lembrança curta (line_id) e
## registra no diário. Cada concha conta uma vez. Um grupo ("sino", "costa") fica completo quando todas
## as suas conchas foram ouvidas; o evento sai uma vez. Concha com grupo "" é opcional e não fecha grupo.
## Eventos: shell_heard {shell_id, line_id, person_id}; shell_group_complete {group}.

const REACH := GameConst.INTERACT_DEFAULT_RADIUS + GameConst.INTERACT_REACH_TOLERANCE

var shells: Dictionary = {}  # shell_id -> {position, line_id, group}
var heard: Dictionary = {}   # shell_id -> person_id
var _done_groups: Dictionary = {}


## Devolve false se o id já existe (não sobrescreve).
func add_shell(shell_id: String, position: Vector3, line_id: String, group: String) -> bool:
	if shells.has(shell_id):
		return false
	shells[shell_id] = {"position": position, "line_id": line_id, "group": group}
	return true


func group_size(group: String) -> int:
	var n := 0
	for id in shells:
		if str(shells[id]["group"]) == group:
			n += 1
	return n


func heard_count(group: String) -> int:
	var n := 0
	for id in heard:
		if str(shells[id]["group"]) == group:
			n += 1
	return n


## E da pessoa em `position`: pega a concha ouvível mais perto dentro do alcance.
func interact(person_id: String, position: Vector3) -> Array[Dictionary]:
	var target := _nearest_unheard(position)
	if target == "":
		return []
	heard[target] = person_id
	var events: Array[Dictionary] = [{"type": "shell_heard", "shell_id": target,
		"line_id": shells[target]["line_id"], "person_id": person_id}]
	var group := str(shells[target]["group"])
	if group != "" and not _done_groups.has(group) and heard_count(group) == group_size(group):
		_done_groups[group] = true
		events.append({"type": "shell_group_complete", "group": group})
	return events


func _nearest_unheard(position: Vector3) -> String:
	var best := ""
	var best_distance := REACH
	var ids: Array = shells.keys()
	ids.sort()
	for id in ids:
		if heard.has(id):
			continue
		var d := position.distance_to(shells[id]["position"])
		if d <= best_distance and (best == "" or d < best_distance):
			best = str(id)
			best_distance = d
	return best
