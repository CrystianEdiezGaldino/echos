extends PuzzleCenario
## Cenário "puzzle_sequencia_faces" (Templo, puzzle T2): três pedras, ordem 2-0-1 ("as faces cantam"). O jogador
## pisa a pedra 0 primeiro, que está errada: a sequência reinicia sem castigo. Depois faz a ordem certa.

const STONE_POS := [Vector3(-3.0, 0.0, 4.0), Vector3(0.0, 0.0, -4.0), Vector3(3.0, 0.0, 4.0)]
const ORDER := [2, 0, 1]
const STONE_SIZE := Vector2(2.0, 2.0)
const SOLVED_TEXT := "As faces cantam a mesma nota e a água sobe no templo."

var _puzzle: PuzzleSequence


func _setup_view(view: PuzzleView) -> void:
	var stones: Array[Vector3] = []
	stones.assign(STONE_POS)
	var order: Array[int] = []
	order.assign(ORDER)
	for i in stones.size():
		view.add_stone("faces/%d" % i, stones[i], STONE_SIZE)
	_puzzle = PuzzleSequence.new("faces", stones, order, STONE_SIZE)


func _script() -> Array:
	return [
		{"log": "templo: pisa a pedra 0 primeiro (errada): a sequência reinicia"},
		{"walk": STONE_POS[0]}, {"wait": 0.8},
		{"walk": STONE_POS[2]}, {"wait": 0.8},
		{"walk": STONE_POS[0]}, {"wait": 0.8},
		{"walk": STONE_POS[1]}, {"wait": 1.5},
	]


func _on_tick(_dt: float) -> void:
	emit_events(_puzzle.step({PLAYER_ID: player_pos()}, []), SOLVED_TEXT)
