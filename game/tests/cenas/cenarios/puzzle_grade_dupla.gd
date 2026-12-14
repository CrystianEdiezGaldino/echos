extends PuzzleCenario
## Cenário "puzzle_grade_dupla" (Cais, puzzle C2): placa dupla. O eco grava a placa A de 1 s a 5 s;
## o jogador leva a placa B dentro desse tempo. As duas juntas abrem a grade (PuzzleDoublePlate).

const PLATE_A := Vector3(-4.0, 0.0, 0.0)
const PLATE_B := Vector3(4.0, 0.0, 0.0)
const PLATE_SIZE := Vector2(2.0, 2.0)
const ECHO_START := 1.0
const ECHO_END := 5.0
const SOLVED_TEXT := "A grade do cais abriu. O eco e você, no mesmo instante."

var _puzzle: PuzzleDoublePlate


func _setup_view(view: PuzzleView) -> void:
	view.add_plate("grade/a", PLATE_A, PLATE_SIZE)
	view.add_plate("grade/b", PLATE_B, PLATE_SIZE)
	_puzzle = PuzzleDoublePlate.new("grade", PLATE_A, PLATE_B, PuzzleRules.SOURCE_ECHO, PuzzleRules.SOURCE_PERSON, PLATE_SIZE)


func _script() -> Array:
	return [
		{"log": "placa dupla: o eco grava a placa A; o jogador leva a B em 4 s"},
		{"walk": Vector3(-5.5, 0.0, -2.0)},
		{"walk": PLATE_B},
		{"wait": 3.0},
	]


func _on_tick(dt: float) -> void:
	var t := sim_time()
	var echoes: Array = []
	if t >= ECHO_START and t < ECHO_END:
		echoes = [{"id": "eco", "position": PLATE_A, "authorized": true}]
	_view.set_echo(PLATE_A, not echoes.is_empty())
	emit_events(_puzzle.step({PLAYER_ID: player_pos()}, echoes), SOLVED_TEXT)
