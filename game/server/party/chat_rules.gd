class_name ChatRules
extends RefCounted
## Chat e pings do grupo, decididos no servidor: tamanho, repetição, cooldown de ping, silêncio e bloqueio.
## Só regra: quem entrega as mensagens é a sessão. Tempo entra por step(dt) (simulação).
## Canais: "local" (quem está na mesma sala) e "group" (membros da partida).

const CHANNEL_LOCAL := "local"
const CHANNEL_GROUP := "group"
const PING_OBJECTIVE := "objective"
const PING_HELP := "help"
const PING_DANGER := "danger"
const PING_TYPES := [PING_OBJECTIVE, PING_HELP, PING_DANGER]
const VERDICT_OK := "ok"
const VERDICT_EMPTY := "empty"
const VERDICT_TOO_LONG := "too_long"
const VERDICT_SILENCED := "silenced"
const VERDICT_REPEAT := "repeat"
const VERDICT_COOLDOWN := "cooldown"
const VERDICT_BAD_TYPE := "bad_type"
const VERDICT_BAD_CHANNEL := "bad_channel"

var _clock := 0.0
var _history: Dictionary = {}        # id -> Array[{text: String, at: float}] mensagens recentes
var _silenced_until: Dictionary = {} # id -> float (relógio de simulação)
var _last_ping: Dictionary = {}      # id -> {tipo: float}
var _blocks: Dictionary = {}         # quem bloqueou -> {alvo: true}


func step(dt: float) -> void:
	_clock += dt


func clock() -> float:
	return _clock


## Valida e registra uma mensagem de chat. Devolve VERDICT_OK ou o motivo da recusa.
func check_chat(player_id: String, channel: String, text: String) -> String:
	if channel != CHANNEL_LOCAL and channel != CHANNEL_GROUP:
		return VERDICT_BAD_CHANNEL
	var clean := text.strip_edges()
	if clean == "":
		return VERDICT_EMPTY
	if clean.length() > GameConst.CHAT_MAX_LENGTH:
		return VERDICT_TOO_LONG
	if is_silenced(player_id):
		return VERDICT_SILENCED
	var recent := _recent_messages(player_id)
	var same := 0
	for item in recent:
		if str(item["text"]) == clean.to_lower():
			same += 1
	if same >= GameConst.CHAT_REPEAT_LIMIT:
		return VERDICT_REPEAT
	recent.append({"text": clean.to_lower(), "at": _clock})
	_history[player_id] = recent
	return VERDICT_OK


## Valida um ping (objetivo, ajuda ou perigo) com cooldown por tipo.
func check_ping(player_id: String, ping_type: String) -> String:
	if not PING_TYPES.has(ping_type):
		return VERDICT_BAD_TYPE
	if is_silenced(player_id):
		return VERDICT_SILENCED
	var last: Dictionary = _last_ping.get(player_id, {})
	if last.has(ping_type) and _clock - float(last[ping_type]) < GameConst.PING_COOLDOWN:
		return VERDICT_COOLDOWN
	last[ping_type] = _clock
	_last_ping[player_id] = last
	return VERDICT_OK


func silence(target_id: String) -> void:
	_silenced_until[target_id] = _clock + GameConst.SILENCE_SECONDS


func is_silenced(player_id: String) -> bool:
	return _clock < float(_silenced_until.get(player_id, -1.0))


## Bloqueio pessoal: o bloqueador deixa de receber chat e pings do alvo.
func block(blocker_id: String, target_id: String) -> void:
	if blocker_id == target_id:
		return
	var set: Dictionary = _blocks.get(blocker_id, {})
	set[target_id] = true
	_blocks[blocker_id] = set


func unblock(blocker_id: String, target_id: String) -> void:
	var set: Dictionary = _blocks.get(blocker_id, {})
	set.erase(target_id)
	_blocks[blocker_id] = set


## Quem recebe a mensagem de sender: false se recipient bloqueou sender.
func can_receive(recipient_id: String, sender_id: String) -> bool:
	return not (_blocks.get(recipient_id, {}) as Dictionary).has(sender_id)


func _recent_messages(player_id: String) -> Array:
	var kept: Array = []
	for item in _history.get(player_id, []):
		if _clock - float(item["at"]) < GameConst.CHAT_REPEAT_WINDOW:
			kept.append(item)
	return kept
