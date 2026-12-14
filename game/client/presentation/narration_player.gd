class_name NarrationPlayer
extends Node
## Toca um tópico de anil.json como narração: uma fala por vez, na legenda de papel.
## Usa o DialogueRunner (mesmo formato das conversas), sem NPC na cena. Avanço igual ao diálogo:
## E completa a letra; com a fala completa, E segue. Sem escolhas (anil.json não tem).

signal finished(topic_id: String)

const NPC_ID := "anil"

var runner := DialogueRunner.new()
var topic_id: String = ""
var _legend: NarrationLegend


func _ready() -> void:
	runner.finished.connect(_on_runner_finished)


func setup(legend: NarrationLegend) -> void:
	_legend = legend


func is_playing() -> bool:
	return runner.active


## Começa um tópico de anil.json. Falso se já há narração ou o tópico não existe.
func play(id: String) -> bool:
	if runner.active or _legend == null:
		return false
	if not runner.start(NPC_ID, {}, id):
		push_error("NarrationPlayer: tópico '%s' não existe em anil.json" % id)
		return false
	topic_id = id
	_show_current()
	return true


## E: completa a letra se está escrevendo; senão avança a fala.
func advance() -> void:
	if not runner.active:
		return
	if _legend.is_typing():
		_legend.complete()
		return
	if runner.advance():
		_show_current()


func _unhandled_input(event: InputEvent) -> void:
	if not runner.active or event.is_echo() or not event.is_action_pressed("interact"):
		return
	get_viewport().set_input_as_handled()
	advance()


func _show_current() -> void:
	_legend.show_line(String((runner.current_line() as Dictionary).get("text", "")))


func _on_runner_finished(_npc_id: String, completed: bool, _intents: Array) -> void:
	_legend.hide_legend()
	var done := topic_id
	topic_id = ""
	if completed:
		finished.emit(done)


## Número do capítulo -> título do cartão, lido do campo "cartao" de anil.json. "" se não houver.
static func chapter_title(number: int) -> String:
	var data := DialogueLibrary.load_npc(NPC_ID)
	for t in data.get("topics", []):
		var card := (t as Dictionary).get("cartao", {}) as Dictionary
		if int(card.get("numero", 0)) == number:
			return String(card.get("titulo", ""))
	return ""
