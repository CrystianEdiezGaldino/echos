class_name PuzzleSequence
extends RefCounted
## Ordem de pedras (14-Roteiro, capítulo 2 "faces" e capítulo 4 "degraus"): pisar as pedras na ordem do
## canto. Errar não castiga: o progresso volta a zero e a sequência canta de novo (sequence_reset). Ficar
## em cima de uma pedra conta uma vez (borda de contato). A pedra da primeira posição, se pisada no erro,
## já conta como o primeiro passo. Resolvida uma vez: puzzle_solved.
## Eventos: sequence_step {puzzle_id, stone, progress}; sequence_reset {puzzle_id, stone}; puzzle_solved.

var puzzle_id: String
var stones: Array[Vector3]
var order: Array[int]
var stone_size: Vector2
var rule: String
var progress := 0
var solved := false
var _touching: Dictionary = {}  # índice da pedra -> ocupada no passo anterior


func _init(p_id: String, p_stones: Array[Vector3], p_order: Array[int], p_stone_size: Vector2 = PuzzleDoublePlate.DEFAULT_SIZE,
		p_rule: String = PuzzleRules.SOURCE_ANY) -> void:
	puzzle_id = p_id
	stones = p_stones
	order = p_order
	stone_size = p_stone_size
	rule = p_rule


func step(people: Dictionary, echoes: Array) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	if solved:
		return events
	for i in stones.size():
		var now := PuzzleRules.occupied(rule, stones[i], stone_size, people, echoes)
		var was := bool(_touching.get(i, false))
		_touching[i] = now
		if now and not was:
			events.append_array(_press(i))
			if solved:
				break
	return events


func _press(stone: int) -> Array[Dictionary]:
	if stone == order[progress]:
		progress += 1
		var events: Array[Dictionary] = [{"type": "sequence_step", "puzzle_id": puzzle_id,
			"stone": stone, "progress": progress}]
		if progress == order.size():
			solved = true
			events.append({"type": "puzzle_solved", "puzzle_id": puzzle_id})
		return events
	progress = 1 if stone == order[0] else 0
	return [{"type": "sequence_reset", "puzzle_id": puzzle_id, "stone": stone}]
