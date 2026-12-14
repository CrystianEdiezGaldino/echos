class_name AiEcoPerdido
extends AiEnemyBase
## Eco Perdido: não anda. Cada golpe repete a direção da mira anterior (a última
## direção de avanço), e a nova mira só vale depois do golpe. Quem mudou de lugar
## escapa da linha avisada.

const DEF_ID := "eco_perdido"

var _last_dir := Vector3.ZERO
var _seen_pos := Vector3.ZERO


func _init(start_position: Vector3, seed_value: int) -> void:
	super._init(DEF_ID, start_position, seed_value)


func _decide(_dt: float, player: Dictionary, _targets: Array) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	_seen_pos = player["pos"]
	_face(player["pos"])
	if _last_dir == Vector3.ZERO:
		_last_dir = AiGeometry.direction_to(position, player["pos"], facing)
	var dist := AiGeometry.flat(player["pos"] - position).length()
	if dist <= float(_def["alcance_gatilho"]) and _cooldown <= 0.0:
		events.append(_start_strike("repeticao", position, _last_dir))
	return events


func _finish_strike() -> void:
	super._finish_strike()
	_last_dir = AiGeometry.direction_to(position, _seen_pos, _last_dir)
