extends PuzzleCenario
## Cenário "puzzle_corda_sino" (Sino, puzzle S1): o eco segura a corda (A) de 1 s a 5 s e o jogador toca o
## sino (B). Mesmo componente da placa dupla, com outra ordem: o eco é a corda, a pessoa é o sino.

const ROPE := Vector3(-3.0, 0.0, -3.0)
const BELL := Vector3(3.0, 0.0, -3.0)
const PLATE_SIZE := Vector2(2.0, 2.0)
const ECHO_START := 1.0
const ECHO_END := 5.0
const SOLVED_TEXT := "O eco segura a corda e você toca o sino: o segundo toque sai."

var _puzzle: PuzzleDoublePlate


func _setup_view(view: PuzzleView) -> void:
	view.add_plate("corda/a", ROPE, PLATE_SIZE)
	view.add_plate("corda/b", BELL, PLATE_SIZE)
	_puzzle = PuzzleDoublePlate.new("corda", ROPE, BELL, PuzzleRules.SOURCE_ECHO, PuzzleRules.SOURCE_PERSON, PLATE_SIZE)


func _script() -> Array:
	return [
		{"log": "sino: o eco segura a corda; o jogador chega ao sino"},
		{"walk": Vector3(-1.0, 0.0, -1.0)},
		{"walk": BELL},
		{"wait": 3.0},
	]


func _on_tick(_dt: float) -> void:
	var t := sim_time()
	var echoes: Array = []
	if t >= ECHO_START and t < ECHO_END:
		echoes = [{"id": "eco", "position": ROPE, "authorized": true}]
	_view.set_echo(ROPE, not echoes.is_empty())
	emit_events(_puzzle.step({PLAYER_ID: player_pos()}, echoes), SOLVED_TEXT)
