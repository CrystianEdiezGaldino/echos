extends PuzzleCenario
## Cenário "puzzle_portoes_falesias" (Falésias do Sal, puzzle L1): três portões de placa dupla, um após o outro.
## Em cada um, o jogador grava o eco na placa A (botão de gravação do script, 4 s) e corre até a placa B dentro
## desse tempo. Três PuzzleDoublePlate independentes; resolvido quando os três estão abertos.

const GATES := [Vector3(-3.0, 0.0, -5.0), Vector3(-3.0, 0.0, 0.0), Vector3(-3.0, 0.0, 5.0)]
const GATE_OFFSET := Vector3(6.0, 0.0, 0.0)
const PLATE_SIZE := Vector2(2.0, 2.0)
const ECHO_SECONDS := 4.0
const SOLVED_TEXT := "Os três portões das falésias abriram. A trilha sobe."

var _gates: Array[PuzzleDoublePlate] = []
var _open_count := 0
var _echo_pos := Vector3.ZERO
var _echo_end := -1.0


func _setup_view(view: PuzzleView) -> void:
	for i in GATES.size():
		var a: Vector3 = GATES[i]
		var b: Vector3 = a + GATE_OFFSET
		view.add_plate("portao_%d/a" % i, a, PLATE_SIZE)
		view.add_plate("portao_%d/b" % i, b, PLATE_SIZE)
		_gates.append(PuzzleDoublePlate.new("portao_%d" % i, a, b, PuzzleRules.SOURCE_ECHO, PuzzleRules.SOURCE_PERSON, PLATE_SIZE))


func _script() -> Array:
	var steps: Array = [{"log": "falésias: três portões de placa dupla; o eco grava a A, o jogador corre à B"}]
	for i in GATES.size():
		var a: Vector3 = GATES[i]
		steps.append({"walk": a})
		steps.append({"do": Callable(self, "_record").bind(a)})
		steps.append({"walk": a + GATE_OFFSET})
		steps.append({"wait": 1.0})
	return steps


func _record(a: Vector3) -> void:
	_echo_pos = a
	_echo_end = sim_time() + ECHO_SECONDS
	print("[puzzle] t=%.2f eco gravado na placa %s" % [sim_time(), str(a)])


func _on_tick(_dt: float) -> void:
	var echoing := _echo_end > sim_time()
	_view.set_echo(_echo_pos, echoing)
	var echoes: Array = []
	if echoing:
		echoes.append({"id": "eco", "position": _echo_pos, "authorized": true})
	for gate in _gates:
		emit_events(gate.step({PLAYER_ID: player_pos()}, echoes))
	var opened := 0
	for gate in _gates:
		if gate.solved:
			opened += 1
	if opened == GATES.size() and _open_count < GATES.size():
		_open_count = GATES.size()
		subtitle(SOLVED_TEXT)
