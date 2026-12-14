extends PuzzleCenario
## Cenário "puzzle_tabuas_ponte" (Ponte, puzzle B1): as tábuas só existem enquanto o eco pisa a placa de
## gatilho (de 0,2 s a 6 s). O jogador atravessa enquanto elas estão lá (PuzzleEchoPlatform, regra "any").

const TRIGGER := Vector3(-3.0, 0.0, 0.0)
const BODY := Vector3(0.0, 0.0, 0.0)
const BODY_SIZE := Vector2(8.0, 2.0)
const TRIGGER_SIZE := Vector2(2.0, 2.0)
const ECHO_START := 0.2
const ECHO_END := 6.0
const CROSS_TO := Vector3(3.5, 0.0, 0.0)
const SUPPORTED_TEXT := "As tábuas se recompõem enquanto o eco segura a placa."

var _platform: PuzzleEchoPlatform
var _was_on_planks := false


func _setup_view(view: PuzzleView) -> void:
	view.add_plate("ponte/gatilho", TRIGGER, TRIGGER_SIZE)
	view.add_platform("ponte/tabuas", BODY, BODY_SIZE)
	_platform = PuzzleEchoPlatform.new("ponte/tabuas", TRIGGER, BODY, BODY_SIZE, PuzzleRules.SOURCE_ANY, TRIGGER_SIZE)


func _script() -> Array:
	return [
		{"log": "ponte: o eco segura a placa; o jogador atravessa enquanto as tábuas estão lá"},
		{"walk": Vector3(-5.5, 0.0, -2.0)},
		{"walk": CROSS_TO},
		{"wait": 4.0},
	]


func _on_tick(_dt: float) -> void:
	var t := sim_time()
	var echoes: Array = []
	if t >= ECHO_START and t < ECHO_END:
		echoes = [{"id": "eco", "position": TRIGGER, "authorized": true}]
	_view.set_echo(TRIGGER, not echoes.is_empty())
	emit_events(_platform.step({PLAYER_ID: player_pos()}, echoes))
	var on_planks := _platform.can_stand(player_pos())
	if on_planks and not _was_on_planks:
		subtitle(SUPPORTED_TEXT)
	_was_on_planks = on_planks
