class_name PuzzleDoublePlate
extends RefCounted
## Placa dupla (14-Roteiro, capítulo 7): as duas placas precisam estar ocupadas no mesmo passo.
## Cada placa tem uma regra (PuzzleRules): "echo" para o eco que grava a posição, "person" ou "any".
## Resolvida, fica resolvida (sem punição; nada volta a fechar).
## Eventos: double_plate_changed {puzzle_id, a, b} só na mudança; puzzle_solved {puzzle_id} uma vez.

const DEFAULT_SIZE := Vector2(GameConst.PLATE_SIZE, GameConst.PLATE_SIZE)

var puzzle_id: String
var center_a: Vector3
var center_b: Vector3
var rule_a: String
var rule_b: String
var size: Vector2
var holds_a := false
var holds_b := false
var solved := false


func _init(p_id: String, p_center_a: Vector3, p_center_b: Vector3, p_rule_a: String = PuzzleRules.SOURCE_ECHO,
		p_rule_b: String = PuzzleRules.SOURCE_PERSON, p_size: Vector2 = DEFAULT_SIZE) -> void:
	puzzle_id = p_id
	center_a = p_center_a
	center_b = p_center_b
	rule_a = p_rule_a
	rule_b = p_rule_b
	size = p_size
	if not PuzzleRules.is_rule(rule_a) or not PuzzleRules.is_rule(rule_b):
		push_error("PuzzleDoublePlate '%s': regra inválida" % p_id)


## people: {id: Vector3}. echoes: [{id, position, authorized}]. Devolve os eventos deste passo.
func step(people: Dictionary, echoes: Array) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	if solved:
		return events
	var a := PuzzleRules.occupied(rule_a, center_a, size, people, echoes)
	var b := PuzzleRules.occupied(rule_b, center_b, size, people, echoes)
	if a != holds_a or b != holds_b:
		holds_a = a
		holds_b = b
		events.append({"type": "double_plate_changed", "puzzle_id": puzzle_id, "a": a, "b": b})
	if a and b:
		solved = true
		events.append({"type": "puzzle_solved", "puzzle_id": puzzle_id})
	return events
