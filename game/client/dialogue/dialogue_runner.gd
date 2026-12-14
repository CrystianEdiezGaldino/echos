class_name DialogueRunner
extends RefCounted
## Conduz uma conversa com um NPC. Escolhe a fala pelo estado de missão da conta
## certa (contexto vindo do servidor), emite EventBus.dialogue_* e subtitle e
## devolve o controle ao jogador ao terminar ou cancelar.
##
## Ao concluir, `finished` traz as "intents" do tópico (ex.: talk_npc): são PEDIDOS
## enviados ao servidor, que confirma e conclui a missão. O cliente não conclui nada.
##
## Escolhas (opcionais): uma fala pode ter
##   "choices": [{"text": "...", "next": "<id de fala ou de tópico>", "check": {"skill": "Furtividade", "chance": 0.5},
##                "conditions": [...]}]
## Enquanto há escolha pendente, advance() não anda; a escolha chega por choose(i) ou por
## EventBus.dialogue_choice_picked. `next` vazio segue para a fala seguinte; NEXT_END encerra.
## `check` é só apresentação (a etiqueta de chance); o cliente não sorteia nada.
##
## Campos opcionais por fala para o retrato: speaker_id, speaker_kind ("npc" | "mob"),
## expression, portrait. Saem em EventBus.dialogue_line_meta, logo antes de dialogue_line.

signal finished(npc_id: String, completed: bool, intents: Array)
signal control_returned(npc_id: String)
signal choice_made(npc_id: String, index: int, choice: Dictionary)

const MAX_RANGE := 4.0  # m; além disso a conversa é interrompida
const NEXT_END := "_fim"
const KIND_NPC := "npc"

var active: bool = false
var npc_id: String = ""
var topic_id: String = ""
var display_name: String = ""
var portrait_path: String = ""
var offers: Array = []
var awaiting_choice: bool = false
var _lines: Array = []
var _index: int = -1
var _intents: Array = []
var _choices: Array = []
var _data: Dictionary = {}
var _ctx: Dictionary = {}


## Escolhe o tópico de maior prioridade cujas condições valem. forced_topic_id
## escolhe um tópico específico (gatilhos do mundo, ex.: assobio), ainda sujeito às condições.
static func select_topic(data: Dictionary, ctx: Dictionary, forced_topic_id: String = "") -> Dictionary:
	var best: Dictionary = {}
	var best_priority := -2147483648
	for t in data.get("topics", []):
		var topic := t as Dictionary
		if not bool(topic.get("enabled", true)):
			continue
		if forced_topic_id == "":
			if bool(topic.get("manual", false)):
				continue
		elif topic.get("id", "") != forced_topic_id:
			continue
		if not DialogueConditions.all_met(topic.get("conditions", []), ctx):
			continue
		var pr := int(topic.get("priority", 0))
		if pr > best_priority:
			best = topic
			best_priority = pr
	return best


func start(p_npc_id: String, ctx: Dictionary, forced_topic_id: String = "") -> bool:
	if active:
		push_error("DialogueRunner.start: já há conversa ativa com %s" % npc_id)
		return false
	var data := DialogueLibrary.load_npc(p_npc_id)
	var topic := select_topic(data, ctx, forced_topic_id)
	if data.is_empty() or topic.is_empty() or (topic.get("lines", []) as Array).is_empty():
		return false
	npc_id = p_npc_id
	_data = data
	_ctx = ctx
	display_name = String(data.get("display_name", p_npc_id))
	portrait_path = String(data.get("portrait", ""))
	offers = []
	_intents = []
	_enter_topic(topic)
	active = true
	_listen_choices(true)
	EventBus.dialogue_started.emit(npc_id)
	advance()
	return true


func current_line() -> Dictionary:
	if not active or _index < 0 or _index >= _lines.size():
		return {}
	return _lines[_index]


## Escolhas visíveis da fala atual (vazio se não há escolha pendente).
func current_choices() -> Array:
	return _choices.duplicate(true) if awaiting_choice else []


## Avança uma fala. Devolve false quando a conversa termina. Com escolha pendente não anda.
func advance() -> bool:
	if not active:
		return false
	if awaiting_choice:
		return true
	_index += 1
	if _index >= _lines.size():
		_end(true)
		return false
	_emit_line(_lines[_index] as Dictionary)
	return true


## Faz a escolha `index` (entre as visíveis). Falso se não há escolha pendente ou índice inválido.
func choose(index: int) -> bool:
	if not active or not awaiting_choice:
		return false
	if index < 0 or index >= _choices.size():
		push_error("DialogueRunner.choose: escolha %d fora de 0..%d" % [index, _choices.size() - 1])
		return false
	var choice: Dictionary = (_choices[index] as Dictionary).duplicate(true)
	awaiting_choice = false
	_choices = []
	choice_made.emit(npc_id, index, choice)
	_follow(String(choice.get("next", "")))
	return true


## Interrompe sem enviar intents (sair do alcance, dano, Esc).
func cancel() -> void:
	if active:
		_end(false)


## Cancela se o jogador se afastou além de MAX_RANGE. Devolve true se segue ativa.
func check_range(player_pos: Vector3, npc_pos: Vector3) -> bool:
	if not active:
		return false
	if player_pos.distance_to(npc_pos) > MAX_RANGE:
		cancel()
		return false
	return true


func _enter_topic(topic: Dictionary) -> void:
	topic_id = String(topic.get("id", ""))
	for o in topic.get("offers", []):
		if not offers.has(o):
			offers.append(o)
	_intents.append_array((topic.get("intents", []) as Array).duplicate(true))
	_lines = topic.get("lines", [])
	_index = -1


## Segue o `next` de uma escolha: fala do tópico atual, outro tópico, fim ou a fala seguinte.
func _follow(next: String) -> void:
	if next == NEXT_END:
		_end(true)
		return
	if next != "":
		for i in _lines.size():
			if String((_lines[i] as Dictionary).get("id", "")) == next:
				_index = i - 1
				advance()
				return
		for t in _data.get("topics", []):
			if String((t as Dictionary).get("id", "")) == next:
				_enter_topic(t as Dictionary)
				advance()
				return
		push_error("DialogueRunner: next '%s' não é fala nem tópico de %s" % [next, npc_id])
	advance()


func _visible_choices(line: Dictionary) -> Array:
	var out: Array = []
	for c in line.get("choices", []):
		var choice := c as Dictionary
		if DialogueConditions.all_met(choice.get("conditions", []), _ctx):
			out.append(choice)
	return out


func _emit_line(line: Dictionary) -> void:
	var text := String(line.get("text", ""))
	var gesture := String(line.get("gesture", ""))
	if gesture != "":
		text = "[i]%s[/i]\n%s" % [gesture, text]
	_choices = _visible_choices(line)
	awaiting_choice = not _choices.is_empty()
	EventBus.dialogue_line_meta.emit(_line_meta(line))
	EventBus.dialogue_line.emit(String(line.get("speaker", display_name)), text)
	var sub: Dictionary = line.get("subtitle", {})
	if not sub.is_empty():
		var d: Array = sub.get("direction", [0.0, 0.0, 0.0])
		var dir := Vector3(float(d[0]), float(d[1]), float(d[2])) if d.size() == 3 else Vector3.ZERO
		EventBus.subtitle.emit(String(sub.get("text", "")), dir, float(sub.get("duration", 3.0)))


func _line_meta(line: Dictionary) -> Dictionary:
	return {
		"npc_id": npc_id,
		"line_id": String(line.get("id", "")),
		"speaker_id": String(line.get("speaker_id", _data.get("npc_id", npc_id))),
		"speaker_kind": String(line.get("speaker_kind", _data.get("speaker_kind", KIND_NPC))),
		"expression": String(line.get("expression", "")),
		"portrait": String(line.get("portrait", portrait_path)),
		"choices": _choices.duplicate(true),
	}


func _listen_choices(on: bool) -> void:
	var connected := EventBus.dialogue_choice_picked.is_connected(_on_choice_picked)
	if on and not connected:
		EventBus.dialogue_choice_picked.connect(_on_choice_picked)
	elif not on and connected:
		EventBus.dialogue_choice_picked.disconnect(_on_choice_picked)


func _on_choice_picked(index: int) -> void:
	choose(index)


func _end(completed: bool) -> void:
	var ended_npc := npc_id
	var intents: Array = _intents if completed else []
	active = false
	awaiting_choice = false
	_choices = []
	_lines = []
	_index = -1
	_intents = []
	_listen_choices(false)
	EventBus.dialogue_ended.emit(ended_npc)
	finished.emit(ended_npc, completed, intents)
	control_returned.emit(ended_npc)
