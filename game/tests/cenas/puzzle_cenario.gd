class_name PuzzleCenario
extends CenaCenario
## Base dos cenários de quebra-cabeça (tests/cenas/cenarios/puzzle_*.gd): monta a PuzzleView e um SimTicker
## que chama _on_tick(dt) a cada passo de simulação. O jogador é o alvo (posição da predição). Eventos do
## servidor passam pela PuzzleView e viram legenda quando o puzzle resolve. Nada de regra aqui.

const SUBTITLE_SECONDS := 3.5
const DEFAULT_STAND := Vector3(-9.0, 0.0, -3.0)
const PLAYER_ID := "jogador"

var _cena: CenaTeste
var _view: PuzzleView
var _ticker: SimTicker


func build(cena: CenaTeste) -> void:
	_cena = cena
	_view = PuzzleView.new()
	_view.name = "Puzzle"
	cena.add_child(_view)
	_ticker = SimTicker.new()
	_ticker.step_fn = Callable(self, "_on_tick")
	cena.add_child(_ticker)
	_setup_view(_view)
	cena.run_script(_script())


## Peças do cenário (placas, tábuas, conchas...). Sobrescreva.
func _setup_view(_view_ref: PuzzleView) -> void:
	pass


## Roteiro do jogador. Sobrescreva.
func _script() -> Array:
	return [{"walk": DEFAULT_STAND}]


## Um passo de simulação. Sobrescreva.
func _on_tick(_dt: float) -> void:
	pass


func sim_time() -> float:
	return _ticker.sim_time


func player_pos() -> Vector3:
	if _cena != null and _cena._local != null:
		return _cena._local.prediction.sim.position
	return DEFAULT_STAND


## Passa os eventos à apresentação, imprime a trilha e fala quando o puzzle resolve.
func emit_events(events: Array, solved_text: String = "") -> void:
	for ev in events:
		_view.apply_event(ev)
		print("[puzzle] t=%.2f %s" % [sim_time(), str(ev.get("type", ""))])
		if str(ev.get("type", "")) == "puzzle_solved" and solved_text != "":
			subtitle(solved_text)


func subtitle(text: String) -> void:
	EventBus.subtitle.emit(text, Vector3.ZERO, SUBTITLE_SECONDS)
	print("[puzzle] legenda: %s" % text)
