class_name RemoteInterpolator
extends RefCounted
## Interpolação dos aliados: guarda amostras (relógio do servidor, posição, orientação)
## e desenha cada aliado INTERP_DELAY atrás do último relógio recebido.
## Sem extrapolação: se faltar amostra, prende na última conhecida.

const MAX_SAMPLES := 32

var _samples: Dictionary = {}   # id -> Array[Dictionary{t, pos, yaw}]


func push(player_id: String, server_clock: float, pos: Vector3, yaw: float) -> void:
	var list: Array = _samples.get(player_id, [])
	if not list.is_empty() and float(list[-1]["t"]) >= server_clock:
		return
	list.append({"t": server_clock, "pos": pos, "yaw": yaw})
	while list.size() > MAX_SAMPLES:
		list.pop_front()
	_samples[player_id] = list


func has_player(player_id: String) -> bool:
	return _samples.has(player_id)


func forget(player_id: String) -> void:
	_samples.erase(player_id)


func player_ids() -> Array:
	return _samples.keys()


## Pose interpolada no instante render_clock. Devolve {} se não há amostras.
func sample(player_id: String, render_clock: float) -> Dictionary:
	var list: Array = _samples.get(player_id, [])
	if list.is_empty():
		return {}
	var first: Dictionary = list[0]
	var last: Dictionary = list[-1]
	if render_clock <= float(first["t"]):
		return first.duplicate()
	if render_clock >= float(last["t"]):
		return last.duplicate()
	for i in range(1, list.size()):
		var b: Dictionary = list[i]
		if float(b["t"]) >= render_clock:
			var a: Dictionary = list[i - 1]
			return _blend(a, b, render_clock)
	return last.duplicate()


func render_clock_for(latest_clock: float) -> float:
	return latest_clock - GameConst.INTERP_DELAY


static func _blend(a: Dictionary, b: Dictionary, t: float) -> Dictionary:
	var span := float(b["t"]) - float(a["t"])
	var k := 0.0 if span <= 0.0 else (t - float(a["t"])) / span
	return {
		"t": t,
		"pos": (a["pos"] as Vector3).lerp(b["pos"], k),
		"yaw": lerp_angle(float(a["yaw"]), float(b["yaw"]), k),
	}
