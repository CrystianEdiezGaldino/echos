class_name Ato1StoryDirector
extends Node
## Ordena a abertura de cada capítulo do Ato I quando o servidor manda chapter_started:
##   capítulo 1: espera o prólogo acabar (o cartão do capítulo 1 já vem dele) e toca "cap1_abertura";
##   capítulos 2 a 5: cartão do capítulo (chapter_card_requested), e depois "capN_abertura".
## Uma fila: um passo só começa quando o anterior saiu da tela (cartão ou narração). Não decide nada de jogo.

const PROLOGUE := "prologue"
const CARD := "card"
const NARRATION := "narration"
const GRACE_SECONDS := 0.2      # s para o cartão ou a narração aparecerem depois do pedido
const START_LIMIT := 1.0        # s sem sinal de entrada: passo dado como feito (evita travar)
const TOPIC_FORMAT := "cap%d_abertura"

var _steps: Array[Dictionary] = []
var _layer: NarrationLayer
var _clock := 0.0
var _started := false
var _seen := false


func _ready() -> void:
	EventBus.chapter_started.connect(_on_chapter_started)


func _exit_tree() -> void:
	if EventBus.chapter_started.is_connected(_on_chapter_started):
		EventBus.chapter_started.disconnect(_on_chapter_started)


## Passos pendentes (para testes).
func pending_steps() -> int:
	return _steps.size()


func _on_chapter_started(number: int, title: String) -> void:
	if number == NarrationTiming.PROLOGUE_CHAPTER:
		_steps.append({"kind": PROLOGUE})
	else:
		_steps.append({"kind": CARD, "number": number, "title": title})
	_steps.append({"kind": NARRATION, "topic": TOPIC_FORMAT % number})


func _process(delta: float) -> void:
	if _steps.is_empty():
		return
	if _layer == null:
		_layer = get_tree().get_first_node_in_group(NarrationLayer.GROUP) as NarrationLayer
		return
	_clock += delta
	var step := _steps[0]
	var done := false
	match str(step["kind"]):
		PROLOGUE:
			done = _prologue_done()
		CARD:
			done = _card_done(step)
		NARRATION:
			done = _narration_done(step)
	if done:
		_steps.pop_front()
		_started = false
		_seen = false
		_clock = 0.0


func _prologue_done() -> bool:
	if _layer.prologue_running():
		_started = true
		return false
	return _started or _clock >= START_LIMIT


func _card_done(step: Dictionary) -> bool:
	if not _started:
		EventBus.chapter_card_requested.emit(int(step["number"]), str(step["title"]))
		_started = true
		_clock = 0.0
		return false
	if _layer.card.is_showing():
		_seen = true
		return false
	return _seen or _clock >= START_LIMIT


func _narration_done(step: Dictionary) -> bool:
	if not _started:
		if _layer.prologue_running() or _layer.card.is_showing():
			return false
		EventBus.narration_requested.emit(str(step["topic"]))
		_started = true
		_clock = 0.0
		return false
	if _clock < GRACE_SECONDS:
		return false
	if _layer.player.is_playing():
		_seen = true
		return false
	return _seen or _clock >= START_LIMIT
