class_name DialogueRunner
extends RefCounted
## Conduz uma conversa com um NPC. Escolhe a fala pelo estado de missão da conta
## certa (contexto vindo do servidor), emite EventBus.dialogue_* e subtitle e
## devolve o controle ao jogador ao terminar ou cancelar.
##
## Ao concluir, `finished` traz as "intents" do tópico (ex.: talk_npc): são PEDIDOS
## enviados ao servidor, que confirma e conclui a missão. O cliente não conclui nada.

signal finished(npc_id: String, completed: bool, intents: Array)
signal control_returned(npc_id: String)

const MAX_RANGE := 4.0  # m; além disso a conversa é interrompida

var active: bool = false
var npc_id: String = ""
var topic_id: String = ""
var display_name: String = ""
var portrait_path: String = ""
var offers: Array = []
var _lines: Array = []
var _index: int = -1
var _intents: Array = []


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
	display_name = String(data.get("display_name", p_npc_id))
	portrait_path = String(data.get("portrait", ""))
	topic_id = String(topic["id"])
	offers = (topic.get("offers", []) as Array).duplicate()
	_lines = topic["lines"]
	_intents = (topic.get("intents", []) as Array).duplicate(true)
	_index = -1
	active = true
	EventBus.dialogue_started.emit(npc_id)
	advance()
	return true


func current_line() -> Dictionary:
	if not active or _index < 0 or _index >= _lines.size():
		return {}
	return _lines[_index]


## Avança uma fala. Devolve false quando a conversa termina.
func advance() -> bool:
	if not active:
		return false
	_index += 1
	if _index >= _lines.size():
		_end(true)
		return false
	_emit_line(_lines[_index] as Dictionary)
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


func _emit_line(line: Dictionary) -> void:
	var text := String(line.get("text", ""))
	var gesture := String(line.get("gesture", ""))
	if gesture != "":
		text = "[i]%s[/i]\n%s" % [gesture, text]
	EventBus.dialogue_line.emit(String(line.get("speaker", display_name)), text)
	var sub: Dictionary = line.get("subtitle", {})
	if not sub.is_empty():
		var d: Array = sub.get("direction", [0.0, 0.0, 0.0])
		var dir := Vector3(float(d[0]), float(d[1]), float(d[2])) if d.size() == 3 else Vector3.ZERO
		EventBus.subtitle.emit(String(sub.get("text", "")), dir, float(sub.get("duration", 3.0)))


func _end(completed: bool) -> void:
	var ended_npc := npc_id
	var intents: Array = _intents if completed else []
	active = false
	_lines = []
	_index = -1
	_intents = []
	EventBus.dialogue_ended.emit(ended_npc)
	finished.emit(ended_npc, completed, intents)
	control_returned.emit(ended_npc)
