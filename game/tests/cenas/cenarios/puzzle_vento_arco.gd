extends PuzzleCenario
## Cenário "puzzle_vento_arco" (Falésias, atalho L2): a corrente de vento sopra 6 s e pausa 6 s. Quem está
## na faixa é levado pelo vento. Aqui o "corpo" de teste (o jogador não entra na faixa) mostra o empurrão;
## a regra está em PuzzleWindCurrent. Quando o corpo sai da faixa, volta ao início do arco.

const WIND_CENTER := Vector3(0.0, 0.0, 0.0)
const WIND_SIZE := Vector2(6.0, 6.0)
const START := Vector3(-3.5, 0.0, 0.0)
const WIND_SPEED := 3.0
const BLOW_SECONDS := 6.0
const PAUSE_SECONDS := 6.0
const BODY_ID := "corpo"
const BODY_COLOR := Color("#E8745A")
const RESET_MARGIN := 1.0

var _wind: PuzzleWindCurrent
var _body: Vector3


func _setup_view(view: PuzzleView) -> void:
	view.add_wind("arco/vento", WIND_CENTER, WIND_SIZE)
	view.add_marker(BODY_ID, START, BODY_COLOR)
	_wind = PuzzleWindCurrent.new("arco/vento", WIND_CENTER, WIND_SIZE, Vector3.RIGHT, WIND_SPEED,
		BLOW_SECONDS, PAUSE_SECONDS)
	_body = START


func _script() -> Array:
	return [
		{"log": "arco: o vento sopra e pausa; o corpo de teste atravessa a faixa"},
		{"walk": Vector3(-8.0, 0.0, -6.0)},
		{"wait": 40.0},
	]


func _on_tick(dt: float) -> void:
	emit_events(_wind.step(dt))
	var moved := _wind.carry({BODY_ID: _body}, dt)
	if moved.has(BODY_ID):
		_body = moved[BODY_ID]
	if _body.x > WIND_CENTER.x + WIND_SIZE.x * 0.5 + RESET_MARGIN:
		_body = START
	_view.set_marker(BODY_ID, _body)
