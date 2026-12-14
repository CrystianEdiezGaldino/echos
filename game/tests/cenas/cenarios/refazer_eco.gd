extends CenaCenario
## Cenário "refazer_eco" (14-Roteiro, mudança 23): a sala do treino (já resolvida) é refeita com o eco. Cada V na
## placa e cada E conta um passo (RefazerEco). A etiqueta de objetivo mostra "Refazer com o eco · passos N/meta"
## a cada passo. No fim, o resultado (dentro da meta ou não) e a melhor marca em user:// (RefazerMarcas).
## O roteiro não decide nada: o contador e o resultado vêm de RefazerEco. Só a demonstração pressiona as teclas.

const ROOM_ID := "treino"
const ROOM_SOLVED := true      # o treino da placa é a sala de prova, já resolvida nesta demonstração
const CREDITS_SEEN := true     # o modo só abre depois dos créditos
const LABEL := "Refazer com o eco · passos %d/%d"
const RESULT_SECONDS := 4.0
const PRESS_WAIT := 1.0

var _cena: CenaTeste
var _refazer: RefazerEco
var _marcas := RefazerMarcas.new()


func build(cena: CenaTeste) -> void:
	_cena = cena
	var goal := RefazerEco.load_goal(ROOM_ID)
	_refazer = RefazerEco.new(ROOM_ID, goal)
	if goal == RefazerEco.GOAL_MISSING or not _refazer.start(ROOM_SOLVED, CREDITS_SEEN):
		push_error("refazer_eco: sala '%s' sem meta ou modo fechado" % ROOM_ID)
		return
	_show_goal()
	var plate: Vector3 = cena._presenter.plate_position()
	var gate: Vector3 = cena._presenter.gate_position()
	cena.run_script([
		{"log": "refazer: sala do treino, meta %d passos" % goal},
		{"walk": plate},
		{"do": Callable(self, "_count_echo")},
		{"press": "echo"},
		{"wait": PRESS_WAIT},
		{"walk": gate},
		{"do": Callable(self, "_count_interact")},
		{"press": "interact"},
		{"wait": PRESS_WAIT},
		{"do": Callable(self, "_finish")},
	])


func _count_echo() -> void:
	_count(RefazerEco.KIND_ECHO)


func _count_interact() -> void:
	_count(RefazerEco.KIND_INTERACT)


func _count(kind: String) -> void:
	_refazer.register(kind)
	_show_goal()
	print("[refazer] passo %s: %d/%d" % [kind, _refazer.steps(), _refazer.goal])


func _show_goal() -> void:
	EventBus.objective_changed.emit(LABEL % [_refazer.steps(), _refazer.goal])


func _finish() -> void:
	var result := _refazer.finish()
	var novo := _marcas.record(ROOM_ID, int(result["steps"]))
	var texto := "Dentro da meta: %d passos." if bool(result["within_goal"]) else "Fora da meta: %d passos."
	texto = texto % int(result["steps"])
	if novo:
		texto += " Nova melhor marca."
	EventBus.subtitle.emit(texto, Vector3.ZERO, RESULT_SECONDS)
	print("[refazer] resultado: %s · melhor marca=%d novo=%s" % [texto, _marcas.best(ROOM_ID), str(novo)])
