extends PuzzleCenario
## Cenário "puzzle_viga_forja" (Forja Baixa, puzzle G2): a viga sobre o vão do corredor que desaba só fica de pé
## enquanto o eco segura a pedra de apoio (regra "echo": pessoa na pedra não conta). O jogador grava o eco na
## pedra, cruza a viga durante os 4 s e o corredor segue de pé. Sem eco na pedra, a viga some.

const SUPPORT := Vector3(-2.0, 0.0, -4.0)
const BEAM := Vector3(0.0, 0.0, -4.0)
const BEAM_SIZE := Vector2(4.0, 2.0)
const SUPPORT_SIZE := Vector2(2.0, 2.0)
const ECHO_SECONDS := 4.0
const CROSS_TO := Vector3(3.0, 0.0, -4.0)
const SOLVED_TEXT := "A viga ficou de pé enquanto o eco segurou a pedra. O corredor segue."

var _beam: PuzzleEchoPlatform
var _echo_end := -1.0
var _crossed := false


func _setup_view(view: PuzzleView) -> void:
	view.add_plate("viga/apoio", SUPPORT, SUPPORT_SIZE)
	view.add_platform("viga/corpo", BEAM, BEAM_SIZE)
	_beam = PuzzleEchoPlatform.new("viga/corpo", SUPPORT, BEAM, BEAM_SIZE, PuzzleRules.SOURCE_ECHO, SUPPORT_SIZE)


func _script() -> Array:
	return [
		{"log": "forja: a viga só fica de pé com o eco na pedra de apoio"},
		{"walk": SUPPORT},
		{"do": Callable(self, "_record")},
		{"walk": CROSS_TO},
		{"wait": 2.0},
	]


func _record() -> void:
	_echo_end = sim_time() + ECHO_SECONDS
	print("[puzzle] t=%.2f eco gravado na pedra de apoio" % sim_time())


func _on_tick(_dt: float) -> void:
	var echoing := _echo_end > sim_time()
	_view.set_echo(SUPPORT, echoing)
	var echoes: Array = []
	if echoing:
		echoes.append({"id": "eco", "position": SUPPORT, "authorized": true})
	emit_events(_beam.step({PLAYER_ID: player_pos()}, echoes))
	if _beam.can_stand(player_pos()) and not _crossed and player_pos().x > BEAM.x:
		_crossed = true
		subtitle(SOLVED_TEXT)
