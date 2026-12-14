class_name ObjectiveGate
extends RefCounted
## Grade a GATE_DISTANCE da placa. A travessia é o cruzamento do plano da grade
## no sentido de `direction`. Fechada, bloqueia (o movimento do servidor consulta blocks()).

var gate_id: String
var position: Vector3
var direction: Vector3
var half_width: float
var open := false
var locked := false


func _init(p_id: String, p_position: Vector3, p_direction: Vector3 = Vector3.RIGHT, p_half_width: float = GameConst.GATE_HALF_WIDTH) -> void:
	gate_id = p_id
	position = p_position
	direction = Vector3(p_direction.x, 0.0, p_direction.z).normalized()
	half_width = p_half_width


func signed_distance(p: Vector3) -> float:
	return (p - position).dot(direction)


func lateral_offset(p: Vector3) -> float:
	var side := Vector3(-direction.z, 0.0, direction.x)
	return (p - position).dot(side)


## Cruzou o plano da grade, de trás para a frente, dentro da largura?
func crossed(prev: Vector3, cur: Vector3) -> bool:
	return signed_distance(prev) < 0.0 and signed_distance(cur) >= 0.0 and absf(lateral_offset(cur)) <= half_width


## Para o movimento do servidor: a grade fechada impede esta passagem?
func blocks(prev: Vector3, cur: Vector3) -> bool:
	return not open and crossed(prev, cur)
