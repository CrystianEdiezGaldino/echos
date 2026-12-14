extends PuzzleCenario
## Cenário "puzzle_concha_guardada" (Costa das Conchas, puzzle K2): a concha da piscina (marisqueira) fica atrás
## de uma grade de eco. O jogador grava o eco na placa, atravessa a grade nos 4 s e ouve a concha com E.
## Sem eco na placa, a grade não abre. A lembrança vem de shared/data/conchas/costa.json.

const ECHO_SECONDS := 4.0
const SOLVED_TEXT := "A grade abriu com o eco e a concha da piscina fala."

var _echo_end := -1.0
var _puzzle: PuzzleConchaGuardada
var _dados: ConchaDevolucao


func _setup_view(view: PuzzleView) -> void:
	_puzzle = PuzzleConchaGuardada.new()
	_dados = ConchaDevolucao.load_default()
	view.add_plate("concha_guardada/placa", PuzzleConchaGuardada.PLATE_CENTER, PuzzleConchaGuardada.PLATE_SIZE)
	view.add_platform(PuzzleConchaGuardada.GRADE_ID, PuzzleConchaGuardada.GRADE_CENTER, PuzzleConchaGuardada.GRADE_SIZE)
	view.add_shell(PuzzleConchaGuardada.SHELL_ID, PuzzleConchaGuardada.SHELL_POSITION)


func _script() -> Array:
	return [
		{"log": "costa: a concha da piscina fica atrás da grade; grava o eco na placa e atravessa"},
		{"walk": PuzzleConchaGuardada.PLATE_CENTER},
		{"do": Callable(self, "_record")},
		{"walk": PuzzleConchaGuardada.GRADE_CENTER},
		{"walk": PuzzleConchaGuardada.SHELL_POSITION},
		{"do": Callable(self, "_hear")},
		{"wait": 2.0},
	]


func _record() -> void:
	_echo_end = sim_time() + ECHO_SECONDS
	print("[puzzle] t=%.2f eco gravado na placa" % sim_time())


func _on_tick(_dt: float) -> void:
	var echoing := _echo_end > sim_time()
	_view.set_echo(PuzzleConchaGuardada.PLATE_CENTER, echoing)
	var echoes: Array = []
	if echoing:
		echoes.append({"id": "eco", "position": PuzzleConchaGuardada.PLATE_CENTER, "authorized": true})
	emit_events(_puzzle.step({PLAYER_ID: player_pos()}, echoes))


func _hear() -> void:
	var events := _puzzle.interact(PLAYER_ID, player_pos())
	emit_events(events)
	for ev in events:
		if str(ev["type"]) == "shell_heard":
			subtitle(_dados.lembranca(str(ev["line_id"])))
		elif str(ev["type"]) == "puzzle_solved":
			subtitle(SOLVED_TEXT)
