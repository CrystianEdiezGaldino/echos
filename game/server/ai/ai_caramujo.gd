class_name AiCaramujo
extends AiEnemyBase
## Caramujo: anda devagar e deixa trilhas de lentidão (círculos com início e fim).
## Quem está dentro de uma trilha ativa anda mais devagar (slowed_at). A mordida em cone
## é o golpe de perto. Trilhas emitem trail_started e trail_ended.

const DEF_ID := "caramujo"

var _trail_timer := 0.0
var _trails: Array[Dictionary] = []
var _trail_seq := 0


func _init(start_position: Vector3, seed_value: int) -> void:
	super._init(DEF_ID, start_position, seed_value)
	_trail_timer = float(_def["trilha"]["intervalo"])


func step(dt: float, targets: Array) -> Array[Dictionary]:
	var events := super.step(dt, targets)
	events.append_array(_expire_trails())
	return events


func _decide(dt: float, player: Dictionary, _targets: Array) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	_face(player["pos"])
	_trail_timer -= dt
	if _trail_timer <= 0.0:
		_trail_timer = float(_def["trilha"]["intervalo"])
		events.append(_lay_trail())
	var dist := _approach(dt, player["pos"], float(_def["velocidade"]), float(_def["distancia_parada"]))
	if dist <= float(_def["alcance_gatilho"]) and _cooldown <= 0.0:
		events.append(_start_strike("mordida", position, facing))
	return events


## True se `point` está dentro de uma trilha ativa (lentidão).
func slowed_at(point: Vector3) -> bool:
	for trail in _trails:
		if float(trail["end_time"]) > _clock and AiGeometry.contains(trail["area"], point):
			return true
	return false


func _lay_trail() -> Dictionary:
	var trilha: Dictionary = _def["trilha"]
	_trail_seq += 1
	var trail := {"id": "%s:trilha%d" % [id, _trail_seq],
		"area": AiGeometry.ring(position, 0.0, float(trilha["raio"])),
		"start_time": _clock, "end_time": _clock + float(trilha["duracao"])}
	_trails.append(trail)
	return {"type": "trail_started", "id": trail["id"], "area": trail["area"],
		"start_time": trail["start_time"], "end_time": trail["end_time"],
		"slow_factor": float(trilha["lentidao"]), "time": _clock}


func _expire_trails() -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	var active: Array[Dictionary] = []
	for trail in _trails:
		if float(trail["end_time"]) <= _clock:
			events.append({"type": "trail_ended", "id": trail["id"], "time": _clock})
		else:
			active.append(trail)
	_trails = active
	return events
