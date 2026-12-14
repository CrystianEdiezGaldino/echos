class_name NetSession
extends RefCounted
## Sessão da partida no servidor: entrada com checagem de versão, jogadores, fila de comandos,
## passo fixo de simulação, interação e saída de eventos. Não abre sockets: a camada de rede
## (server/net/net_server.gd) chama esta classe e envia o que sair de drain_outbox().
##
## Sistemas (Ecos, Expedições, Combate, IA) entram por register_system(system), onde
## system.step(dt: float, ctx: Dictionary) roda uma vez por passo fixo. Contexto:
##   ctx["tick"]: int                 passo atual (SIM_RATE por segundo)
##   ctx["clock"]: float              segundos de partida (tick × SIM_DT)
##   ctx["players"]: Dictionary       id -> SessionPlayer presentes (ausentes ficam de fora)
##   ctx["positions"]: Dictionary     id -> Vector3, pés no piso (só presentes)
##   ctx["intents"]: Array            {player_id, intent, aim} das intenções deste passo
##                                    (dodge, attack, echo, ability_q/r/f/c, awaken; E é resolvido aqui)
##   ctx["session"]: NetSession       use send_event / broadcast_event / move_player_to_room
## Sistemas leem o contexto; mudanças de estado passam pelas funções desta classe.
##
## Grupo (server/party/party_roster.gd): depois de start_party(), quem cai da conexão fica
## reservado por RESERVE_SECONDS de tempo de simulação, sem agir, e pode voltar com o token
## entregue no welcome (hello com "resume"). Ausente não aparece para os sistemas.

signal player_joined(player_id: String)
signal player_left(player_id: String)
signal player_resumed(player_id: String)

const MAP_ID := "proof_room"
const HELLO_NAME_MAX := 24
const SPAWN_ROW_Z := 0.0
const ROOM_KEY_BOUNDS := "bounds"
const ROOM_KEY_OBSTACLES := "obstacles"
const INTERACT_INTENT := "interact"
const GUARD_INTENT := "guard"
const EVENT_PARTY_STATE := "party_state"
const ACTION_VOTE_RESTART := "vote_restart"
const ACTION_EXPEL := "expel"
const REJECT_UNKNOWN_SESSION := "unknown_session"
const REJECT_RESERVE_ENDED := "reserve_ended"
const REJECT_PARTY_FROZEN := "party_frozen"
const ACTION_SILENCE := "silence"
const ACTION_BLOCK := "block"
const KIND_CHAT := "chat"
const KIND_PING := "ping"
const EVENT_CHAT := "chat_message"
const PORTRAIT_IDS := ["aria", "bram", "iris"]   # retratos em art/ui/retratos, por ordem de entrada (até escolha de personagem)
const EVENT_PING := "ping"

var match_seed: int
var match_id: String
var map_id := MAP_ID
var tick := 0
var clock := 0.0
var players: Dictionary = {}          # id -> SessionPlayer
var interactions := SessionInteract.new()
var party := PartyRoster.new()
var chat := ChatRules.new()

var _systems: Array = []
var _outbox: Array[Dictionary] = []
var _joined_count := 0
var _rooms: Dictionary = {}           # room_id -> {bounds: Rect2, obstacles: Array[Rect2]}
var _portraits: Dictionary = {}        # id -> id do retrato (ordem de entrada)
var _tokens: Dictionary = {}          # id -> token de retomada (persiste após a saída, para responder "reserve_ended")


func _init(seed_value: int = 1) -> void:
	match_seed = seed_value
	var rng := RandomNumberGenerator.new()
	rng.seed = match_seed
	match_id = "%08x" % rng.randi()
	define_room(MAP_ID, Rect2(-GameConst.PROOF_ROOM_SIZE * 0.5, GameConst.PROOF_ROOM_SIZE), [])


## Geometria de uma sala: limites xz e caixas que a cápsula não atravessa.
func define_room(room_id: String, bounds: Rect2, obstacles: Array[Rect2]) -> void:
	_rooms[room_id] = {ROOM_KEY_BOUNDS: bounds, ROOM_KEY_OBSTACLES: obstacles}


func register_system(system: Object) -> void:
	if not system.has_method("step"):
		push_error("NetSession: sistema sem método step(dt, ctx)")
		return
	_systems.append(system)


func register_interactable(definition: Dictionary) -> bool:
	return interactions.register(definition)


func unregister_interactable(target_id: String) -> void:
	interactions.unregister(target_id)


## Entrada de um cliente. Recusa versão diferente antes de criar o jogador.
## Com resume = {player_id, token}, devolve a retomada de uma vaga reservada (ver _resume).
func hello(client_version: String, display_name: String, resume: Dictionary = {}) -> Dictionary:
	if client_version != GameConst.PROTOCOL_VERSION:
		return {"ok": false, "reason": "version_mismatch", "expected": GameConst.PROTOCOL_VERSION}
	if not resume.is_empty():
		return _resume(resume)
	if party.is_frozen():
		return {"ok": false, "reason": REJECT_PARTY_FROZEN}
	if players.size() >= GameConst.MAX_PLAYERS:
		return {"ok": false, "reason": "room_full"}
	_joined_count += 1
	var player := SessionPlayer.new()
	player.id = "p%d" % _joined_count
	player.display_name = display_name.substr(0, HELLO_NAME_MAX)
	player.room_id = MAP_ID
	player.sim.position = spawn_point(_joined_count - 1)
	players[player.id] = player
	_portraits[player.id] = PORTRAIT_IDS[(_joined_count - 1) % PORTRAIT_IDS.size()]
	_tokens[player.id] = _new_token()
	party.admit(player.id, player.display_name)
	_apply_room_geometry(player)
	player_joined.emit(player.id)
	return {"ok": true, "player_id": player.id, "welcome": _welcome_for(player), "resumed": false}


## Saída definitiva (antes de congelar, ou reserva encerrada). Depois de congelar, quem cai
## usa on_peer_lost e fica reservado, não sai.
func leave(player_id: String) -> void:
	if not players.has(player_id):
		return
	if not party.is_frozen():
		party.forget(player_id)
	_remove_player(player_id)


## Queda da conexão de um jogador. Antes de congelar, a vaga é liberada. Depois, fica reservada:
## o jogador perde canal de interação e para de agir até voltar ou a reserva acabar.
func on_peer_lost(player_id: String) -> void:
	if not players.has(player_id) or party.is_absent(player_id):
		return
	if party.on_disconnect(player_id) == "leave":
		leave(player_id)
		return
	(players[player_id] as SessionPlayer).channel = {}
	_broadcast_party()


## Congela a lista inicial do grupo (início da expedição). Depois disso não há entrada nem reposição.
func start_party() -> void:
	party.freeze()
	_broadcast_party()


## Token de retomada de um jogador (o mesmo entregue no welcome). "" se nunca entrou.
func resume_token_of(player_id: String) -> String:
	return str(_tokens.get(player_id, ""))


## Ações de grupo vindas dos clientes: voto de reinício e expulsão pelo líder.
## Devolve {ok, reason} para quem pediu; o estado do grupo vai a todos em party_state.
func party_action(player_id: String, action: String, data: Dictionary = {}) -> Dictionary:
	if not players.has(player_id) or party.is_absent(player_id):
		return {"ok": false, "reason": "not_present"}
	var result := {"ok": false, "reason": "invalid_action"}
	if action == ACTION_VOTE_RESTART:
		if not party.is_frozen():
			result = {"ok": false, "reason": "not_started"}
		elif not party.is_online(player_id) or not party.initial_members().has(player_id):
			result = {"ok": false, "reason": "not_voter"}
		else:
			var approved := party.vote_restart(player_id)
			result = {"ok": true, "reason": "majority" if approved else "recorded"}
	elif action == ACTION_SILENCE:
		var silenced := str(data.get("target", ""))
		var allowed := party.leader_id() == player_id and silenced != player_id and party.has_member(silenced)
		if allowed:
			chat.silence(silenced)
		result = {"ok": allowed, "reason": "silenced" if allowed else "refused"}
	elif action == ACTION_BLOCK:
		var blocked := str(data.get("target", ""))
		chat.block(player_id, blocked)
		result = {"ok": party.has_member(blocked) and blocked != player_id, "reason": "blocked"}
	elif action == ACTION_EXPEL:
		var target := str(data.get("target", ""))
		var expelled := party.expel(player_id, target)
		if expelled:
			_remove_player(target)
		result = {"ok": expelled, "reason": "expelled" if expelled else "refused"}
	_broadcast_party()
	return result


## Chat e pings. kind "chat" (data: channel local|group, text) ou "ping" (data: type objective|help|danger).
## Quem recebe: canal local = mesma sala; grupo e pings = membros conectados. Bloqueio é aplicado por destinatário.
func chat_action(player_id: String, kind: String, data: Dictionary) -> Dictionary:
	if not players.has(player_id) or party.is_absent(player_id):
		return {"ok": false, "reason": "not_present"}
	if kind == KIND_CHAT:
		return _send_chat(player_id, data)
	if kind == KIND_PING:
		return _send_ping(player_id, data)
	return {"ok": false, "reason": "bad_kind"}


func _send_chat(player_id: String, data: Dictionary) -> Dictionary:
	var channel := str(data.get("channel", ""))
	var text := str(data.get("text", "")).strip_edges()
	var verdict := chat.check_chat(player_id, channel, text)
	if verdict != ChatRules.VERDICT_OK:
		return {"ok": false, "reason": verdict}
	var msg := {"channel": channel, "from": player_id, "name": players[player_id].display_name, "text": text}
	var recipients := _room_mates(player_id) if channel == ChatRules.CHANNEL_LOCAL else party.connected_members()
	_deliver(recipients, player_id, EVENT_CHAT, msg)
	return {"ok": true, "reason": ChatRules.VERDICT_OK}


func _send_ping(player_id: String, data: Dictionary) -> Dictionary:
	var ping_type := str(data.get("type", ""))
	var verdict := chat.check_ping(player_id, ping_type)
	if verdict != ChatRules.VERDICT_OK:
		return {"ok": false, "reason": verdict}
	var sender: SessionPlayer = players[player_id]
	var msg := {"type": ping_type, "from": player_id, "name": sender.display_name, "position": sender.sim.position}
	_deliver(party.connected_members(), player_id, EVENT_PING, msg)
	return {"ok": true, "reason": ChatRules.VERDICT_OK}


func _deliver(recipients: Array, sender_id: String, kind: String, msg: Dictionary) -> void:
	for recipient_id in recipients:
		if chat.can_receive(recipient_id, sender_id):
			send_event(recipient_id, kind, msg)


func _room_mates(player_id: String) -> Array:
	var room: String = players[player_id].room_id
	var out: Array = []
	for other_id in _sorted_player_ids():
		if (players[other_id] as SessionPlayer).room_id == room:
			out.append(other_id)
	return out


## Chefe em andamento: bloqueia reposição e expulsão até terminar.
func set_boss_active(active: bool) -> void:
	party.set_boss_active(active)
	_broadcast_party()


## Ponto de entrada para o n-ésimo jogador: fileira no eixo X, de pé no piso.
func spawn_point(index: int) -> Vector3:
	var slot := index % GameConst.MAX_PLAYERS
	var offset := (slot - (GameConst.MAX_PLAYERS - 1) * 0.5) * GameConst.SPAWN_SPACING
	return Vector3(offset, 0.0, SPAWN_ROW_Z)


## Recebe comandos do cliente. Sequências já aceitas são ignoradas.
func submit_commands(player_id: String, commands: Array) -> int:
	if not players.has(player_id) or party.is_absent(player_id):
		return 0
	return (players[player_id] as SessionPlayer).enqueue(commands)


## Um passo fixo (SIM_DT). Cada comando da fila consome um passo do jogador; sem comando, nada anda.
## Antes dos sistemas: vagas com reserva encerrada saem da partida, sem substituto.
func step(dt: float = GameConst.SIM_DT) -> void:
	tick += 1
	clock = tick * GameConst.SIM_DT
	chat.step(dt)
	var expired := party.step(dt)
	for player_id in expired:
		_remove_player(player_id)
	if not expired.is_empty():
		_broadcast_party()
	var intents: Array[Dictionary] = []
	for player_id in _sorted_player_ids():
		var player: SessionPlayer = players[player_id]
		var cmd := player.pop_command()
		if cmd.is_empty():
			continue
		_apply_room_geometry(player)
		player.sim.apply_command(cmd)
		_collect_intent(player, cmd, intents)
	_update_channels()
	var ctx := _build_context(dt, intents)
	for system in _systems:
		system.step(dt, ctx)


## Muda o jogador de sala. Cancela interação em andamento e avisa o cliente (confirmação confiável).
func move_player_to_room(player_id: String, room_id: String, spawn: Vector3) -> bool:
	if not players.has(player_id) or not _rooms.has(room_id):
		push_error("NetSession: sala ou jogador inexistente (%s / %s)" % [player_id, room_id])
		return false
	var player: SessionPlayer = players[player_id]
	player.room_id = room_id
	player.sim.position = spawn
	player.channel = {}
	_apply_room_geometry(player)
	send_event(player_id, "room_changed", {"room_id": room_id})
	return true


## Reposiciona um jogador dentro da sala atual (eco pessoal). Não troca de sala nem mexe em recursos.
func reposition_player(player_id: String, position: Vector3, yaw: float) -> bool:
	if not players.has(player_id):
		return false
	var player: SessionPlayer = players[player_id]
	player.sim.position = position
	player.sim.yaw = yaw
	player.channel = {}
	return true


## Troca os obstáculos de uma sala (ex.: grade fechada). Vale a partir do próximo passo.
func set_room_obstacles(room_id: String, obstacles: Array[Rect2]) -> void:
	if not _rooms.has(room_id):
		push_error("NetSession: obstáculos de sala inexistente (%s)" % room_id)
		return
	_rooms[room_id][ROOM_KEY_OBSTACLES] = obstacles.duplicate()


func room_bounds(room_id: String) -> Rect2:
	return _rooms[room_id][ROOM_KEY_BOUNDS] if _rooms.has(room_id) else Rect2()


func room_obstacles(room_id: String) -> Array[Rect2]:
	if not _rooms.has(room_id):
		return []
	return _rooms[room_id][ROOM_KEY_OBSTACLES]


func send_event(player_id: String, kind: String, data: Dictionary) -> void:
	_outbox.append({"to": player_id, "kind": kind, "data": data})


func broadcast_event(kind: String, data: Dictionary) -> void:
	_outbox.append({"to": "", "kind": kind, "data": data})


## Eventos pendentes para a camada de rede. Esvazia a fila.
func drain_outbox() -> Array[Dictionary]:
	var out := _outbox.duplicate()
	_outbox.clear()
	return out


## Confirmação enviada ao próprio jogador: último comando simulado e estado completo.
func ack_for(player_id: String) -> Dictionary:
	var player: SessionPlayer = players[player_id]
	return {
		"seq": player.last_processed_seq,
		"sim": player.sim.to_dict(),
		"name": player.display_name,
		"portrait": str(_portraits.get(player_id, "")),
		"room_id": player.room_id,
		"channel": _channel_view(player),
		"target": current_target(player_id),
		"tick": tick,
	}


## Posições de outros jogadores na mesma sala, para interpolação no cliente.
## Ausentes continuam na lista com a última posição (o cliente os mostra parados).
func others_for(player_id: String) -> Array[Dictionary]:
	var me: SessionPlayer = players[player_id]
	var out: Array[Dictionary] = []
	for other_id in _all_sorted_ids():
		if other_id == player_id:
			continue
		var other: SessionPlayer = players[other_id]
		if other.room_id != me.room_id:
			continue
		out.append({"id": other_id, "pos": other.sim.position, "yaw": other.sim.yaw, "away": party.is_absent(other_id)})
	return out


func current_target(player_id: String) -> Dictionary:
	var player: SessionPlayer = players[player_id]
	var target := interactions.best_for(player.room_id, player.sim.position)
	if target.is_empty():
		return {"id": "", "label": "", "name": ""}
	return {"id": target["id"], "label": target["label"], "name": target["name"]}


## Retomada dentro da reserva: mesma vaga, mesma posição na partida, sem restaurar estado do cliente.
## Os sistemas recebem player_resumed para reenviar objetivos, ecos e tempo.
func _resume(resume: Dictionary) -> Dictionary:
	var player_id := str(resume.get("player_id", ""))
	var token := str(resume.get("token", ""))
	if token == "" or not _tokens.has(player_id) or token != str(_tokens[player_id]):
		return {"ok": false, "reason": REJECT_UNKNOWN_SESSION}
	if party.is_ended(player_id):
		return {"ok": false, "reason": REJECT_RESERVE_ENDED}
	if not players.has(player_id):
		return {"ok": false, "reason": REJECT_UNKNOWN_SESSION}
	party.on_reconnect(player_id)
	var player: SessionPlayer = players[player_id]
	_apply_room_geometry(player)
	var welcome := _welcome_for(player)
	welcome["resumed"] = true
	_broadcast_party()
	player_resumed.emit(player_id)
	return {"ok": true, "player_id": player_id, "welcome": welcome, "resumed": true}


func _welcome_for(player: SessionPlayer) -> Dictionary:
	return {
		"version": GameConst.PROTOCOL_VERSION,
		"map": map_id,
		"seed": match_seed,
		"match_id": match_id,
		"clock": clock,
		"tick": tick,
		"sim_rate": GameConst.SIM_RATE,
		"state_rate": GameConst.STATE_RATE,
		"player_id": player.id,
		"room_id": player.room_id,
		"spawn": player.sim.position,
		"resume_token": str(_tokens.get(player.id, "")),
		"resumed": false,
		"party": party.describe(),
	}


func _new_token() -> String:
	return Crypto.new().generate_random_bytes(GameConst.RESUME_TOKEN_BYTES).hex_encode()


func _remove_player(player_id: String) -> void:
	if not players.has(player_id):
		return
	players.erase(player_id)
	player_left.emit(player_id)


func _broadcast_party() -> void:
	broadcast_event(EVENT_PARTY_STATE, party.describe())


func _collect_intent(player: SessionPlayer, cmd: Dictionary, intents: Array[Dictionary]) -> void:
	var intent: String = cmd.get("intent", "")
	if intent == "" or intent == GUARD_INTENT:
		return
	if intent == INTERACT_INTENT:
		_start_interact(player)
		return
	intents.append({"player_id": player.id, "intent": intent, "aim": cmd.get("aim", Vector3.ZERO)})


func _start_interact(player: SessionPlayer) -> void:
	if not player.channel.is_empty():
		return
	var target := interactions.best_for(player.room_id, player.sim.position)
	if target.is_empty():
		return
	if float(target["duration"]) <= 0.0:
		interactions.complete(target["id"], player.id)
		return
	player.channel = {"target_id": target["id"], "progress": 0.0, "duration": float(target["duration"])}


## Avança a interação segurada. Cancela ao sair do alcance ou se o alvo ficar indisponível.
func _update_channels() -> void:
	for player_id in _sorted_player_ids():
		var player: SessionPlayer = players[player_id]
		if player.channel.is_empty():
			continue
		var target_id: String = player.channel["target_id"]
		if not interactions.can_use(target_id, player.room_id, player.sim.position):
			player.channel = {}
			continue
		player.channel["progress"] = float(player.channel["progress"]) + GameConst.SIM_DT / float(player.channel["duration"])
		if float(player.channel["progress"]) >= 1.0:
			player.channel = {}
			interactions.complete(target_id, player_id)


func _channel_view(player: SessionPlayer) -> Dictionary:
	if player.channel.is_empty():
		return {}
	return {"target_id": player.channel["target_id"], "progress": player.channel["progress"]}


func _build_context(dt: float, intents: Array[Dictionary]) -> Dictionary:
	var positions := {}
	var present := {}
	for player_id in _sorted_player_ids():
		positions[player_id] = (players[player_id] as SessionPlayer).sim.position
		present[player_id] = players[player_id]
	return {
		"tick": tick,
		"clock": clock,
		"dt": dt,
		"players": present,
		"positions": positions,
		"intents": intents,
		"session": self,
	}


func _apply_room_geometry(player: SessionPlayer) -> void:
	if not _rooms.has(player.room_id):
		push_error("NetSession: sala sem geometria: %s" % player.room_id)
		return
	var room: Dictionary = _rooms[player.room_id]
	player.sim.bounds = room[ROOM_KEY_BOUNDS]
	player.sim.obstacles = room[ROOM_KEY_OBSTACLES]


## Ids dos jogadores que agem neste passo (ausentes ficam de fora).
func _sorted_player_ids() -> Array:
	var ids: Array = []
	for player_id in _all_sorted_ids():
		if not party.is_absent(player_id):
			ids.append(player_id)
	return ids


func _all_sorted_ids() -> Array:
	var ids := players.keys()
	ids.sort()
	return ids
