class_name SessionInteract
extends RefCounted
## Registro de interagíveis do servidor (tecla E). Cada frente cadastra os seus:
##   register({id, type, room, position: Vector3, radius, name, label, duration,
##             enabled: Callable() -> bool, on_complete: Callable(player_id, target_id)})
## type: "revive" > "objective" > "npc" > "collect" (prioridade fixa, empate → mais próximo).
## duration 0 = efeito imediato; senão o jogador segura E e o servidor cancela se sair do alcance.

const PRIORITY := {"revive": 4, "objective": 3, "npc": 2, "collect": 1}

var _targets: Dictionary = {}   # id -> definição normalizada


func register(definition: Dictionary) -> bool:
	var target_id: String = definition.get("id", "")
	if target_id == "":
		push_error("SessionInteract: interagível sem id")
		return false
	var kind: String = definition.get("type", "")
	if not PRIORITY.has(kind):
		push_error("SessionInteract: tipo desconhecido %s" % kind)
		return false
	_targets[target_id] = {
		"id": target_id,
		"type": kind,
		"room": definition.get("room", "proof_room"),
		"position": definition.get("position", Vector3.ZERO),
		"radius": definition.get("radius", GameConst.INTERACT_DEFAULT_RADIUS),
		"name": definition.get("name", target_id),
		"label": definition.get("label", "Usar"),
		"duration": definition.get("duration", 0.0),
		"enabled": definition.get("enabled", Callable()),
		"on_complete": definition.get("on_complete", Callable()),
	}
	return true


func unregister(target_id: String) -> void:
	_targets.erase(target_id)


func has_target(target_id: String) -> bool:
	return _targets.has(target_id)


func get_target(target_id: String) -> Dictionary:
	return _targets.get(target_id, {})


## Alvo que o E resolveria agora para esta posição e sala, ou {} se nenhum.
func best_for(room_id: String, from: Vector3) -> Dictionary:
	var best: Dictionary = {}
	var best_distance := INF
	for target in _targets.values():
		if target["room"] != room_id or not _is_enabled(target):
			continue
		var distance := _planar_distance(from, target["position"])
		if distance > float(target["radius"]) + GameConst.INTERACT_REACH_TOLERANCE:
			continue
		if best.is_empty() or _ranks_above(target, distance, best, best_distance):
			best = target
			best_distance = distance
	return best


## Confere distância e estado no servidor antes de aceitar o início.
func can_use(target_id: String, room_id: String, from: Vector3) -> bool:
	if not _targets.has(target_id):
		return false
	var target: Dictionary = _targets[target_id]
	if target["room"] != room_id or not _is_enabled(target):
		return false
	return _planar_distance(from, target["position"]) <= float(target["radius"]) + GameConst.INTERACT_REACH_TOLERANCE


## Só distância: usado para cancelar uma interação em andamento ao sair do alcance.
func in_reach(target_id: String, from: Vector3) -> bool:
	if not _targets.has(target_id):
		return false
	var target: Dictionary = _targets[target_id]
	return _planar_distance(from, target["position"]) <= float(target["radius"]) + GameConst.INTERACT_REACH_TOLERANCE


func complete(target_id: String, player_id: String) -> void:
	var target: Dictionary = _targets.get(target_id, {})
	var callback: Callable = target.get("on_complete", Callable())
	if callback.is_valid():
		callback.call(player_id, target_id)


func _is_enabled(target: Dictionary) -> bool:
	var check: Callable = target["enabled"]
	return not check.is_valid() or bool(check.call())


func _ranks_above(candidate: Dictionary, distance: float, current: Dictionary, current_distance: float) -> bool:
	var a: int = PRIORITY[candidate["type"]]
	var b: int = PRIORITY[current["type"]]
	if a != b:
		return a > b
	return distance < current_distance


static func _planar_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
