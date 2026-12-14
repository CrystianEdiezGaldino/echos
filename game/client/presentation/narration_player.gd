class_name NarrationPlayer
extends Node
## Toca um tópico de anil.json como narração: uma fala por vez, na legenda de papel.
## Usa o DialogueRunner (mesmo formato das conversas), sem NPC na cena. Avanço igual ao diálogo:
## Narração não depende de E: cada fala avança sozinha pelo tempo de leitura (base + por caractere). E só
## adianta (completa a letra ou pula a espera). Um combate ou aviso de perigo encerra a narração na hora.
## Sem escolhas (anil.json não tem).

signal finished(topic_id: String)

const NPC_ID := "anil"
const READ_BASE_SECONDS := 2.5          # tempo mínimo de cada fala na tela
const READ_SECONDS_PER_CHAR := 0.05     # tempo extra por caractere da fala

var runner := DialogueRunner.new()
var topic_id: String = ""
var _legend: NarrationLegend
var _shown_for := 0.0                   # s desde que a fala atual apareceu
var _read_limit := 0.0                  # s de leitura da fala atual


func _ready() -> void:
	runner.finished.connect(_on_runner_finished)
	EventBus.combat_alert.connect(_on_combat_alert)
	EventBus.danger_warning.connect(_on_danger_warning)


func _exit_tree() -> void:
	if EventBus.combat_alert.is_connected(_on_combat_alert):
		EventBus.combat_alert.disconnect(_on_combat_alert)
	if EventBus.danger_warning.is_connected(_on_danger_warning):
		EventBus.danger_warning.disconnect(_on_danger_warning)


func _process(delta: float) -> void:
	if not runner.active or _legend.is_typing():
		return
	_shown_for += delta
	if _shown_for >= _read_limit:
		advance()


## Interrompe a narração agora (combate ou perigo). Não mostra mais falas.
func interrupt() -> void:
	runner.cancel()


func _on_combat_alert(active: bool) -> void:
	if active:
		interrupt()


func _on_danger_warning(_warning_id: String, _kind: String, _area: Dictionary, _duration: float) -> void:
	interrupt()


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
	var text := String((runner.current_line() as Dictionary).get("text", ""))
	_legend.show_line(text)
	_shown_for = 0.0
	_read_limit = READ_BASE_SECONDS + READ_SECONDS_PER_CHAR * text.length()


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
