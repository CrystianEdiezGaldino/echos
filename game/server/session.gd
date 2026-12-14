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
##   ctx["players"]: Dictionary       id -> SessionPlayer (sim, room_id, last_processed_seq)
##   ctx["positions"]: Dictionary     id -> Vector3, pés no piso
##   ctx["intents"]: Array            {player_id, intent, aim} das intenções deste passo
##                                    (dodge, attack, echo, ability_q/r/f/c, awaken; E é resolvido aqui)
##   ctx["session"]: NetSession       use send_event / broadcast_event / move_player_to_room
## Sistemas leem o contexto; mudanças de estado passam pelas funções desta classe.

signal player_joined(player_id: String)
signal player_left(player_id: String)

const MAP_ID := "proof_room"
const HELLO_NAME_MAX := 24
const SPAWN_ROW_Z := 0.0
const ROOM_KEY_BOUNDS := "bounds"
const ROOM_KEY_OBSTACLES := "obstacles"
const INTERACT_INTENT := "interact"
const GUARD_INTENT := "guard"

var match_seed: int
var match_id: String
var map_id := MAP_ID
var tick := 0
var clock := 0.0
var players: Dictionary = {}          # id -> SessionPlayer
var interactions := SessionInteract.new()

var _systems: Array = []
var _outbox: Array[Dictionary] = []
var _joined_count := 0
var _rooms: Dictionary = {}           # room_id -> {bounds: Rect2, obstacles: Array[Rect2]}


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
func hello(client_version: String, display_name: String) -> Dictionary:
	if client_version != GameConst.PROTOCOL_VERSION:
		return {"ok": false, "reason": "version_mismatch", "expected": GameConst.PROTOCOL_VERSION}
	if players.size() >= GameConst.MAX_PLAYERS:
		return {"ok": false, "reason": "room_full"}
	_joined_count += 1
	var player := SessionPlayer.new()
	player.id = "p%d" % _joined_count
	player.display_name = display_name.substr(0, HELLO_NAME_MAX)
	player.room_id = MAP_ID
	player.sim.position = spawn_point(_joined_count - 1)
	players[player.id] = player
	_apply_room_geometry(player)
	player_joined.emit(player.id)
	return {"ok": true, "player_id": player.id, "welcome": _welcome_for(player)}


func leave(player_id: String) -> void:
	if not players.has(player_id):
		return
	players.erase(player_id)
	player_left.emit(player_id)


## Ponto de entrada para o n-ésimo jogador: fileira no eixo X, de pé no piso.
func spawn_point(index: int) -> Vector3:
	var slot := index % GameConst.MAX_PLAYERS
	var offset := (slot - (GameConst.MAX_PLAYERS - 1) * 0.5) * GameConst.SPAWN_SPACING
	return Vector3(offset, 0.0, SPAWN_ROW_Z)


## Recebe comandos do cliente. Sequências já aceitas são ignoradas.
func submit_commands(player_id: String, commands: Array) -> int:
	if not players.has(player_id):
		return 0
	return (players[player_id] as SessionPlayer).enqueue(commands)


## Um passo fixo (SIM_DT). Cada comando da fila consome um passo do jogador; sem comando, nada anda.
func step(dt: float = GameConst.SIM_DT) -> void:
	tick += 1
	clock = tick * GameConst.SIM_DT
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
		"room_id": player.room_id,
		"channel": _channel_view(player),
		"target": current_target(player_id),
		"tick": tick,
	}


## Posições de outros jogadores na mesma sala, para interpolação no cliente.
func others_for(player_id: String) -> Array[Dictionary]:
	var me: SessionPlayer = players[player_id]
	var out: Array[Dictionary] = []
	for other_id in _sorted_player_ids():
		if other_id == player_id:
			continue
		var other: SessionPlayer = players[other_id]
		if other.room_id != me.room_id:
			continue
		out.append({"id": other_id, "pos": other.sim.position, "yaw": other.sim.yaw})
	return out


func current_target(player_id: String) -> Dictionary:
	var player: SessionPlayer = players[player_id]
	var target := interactions.best_for(player.room_id, player.sim.position)
	if target.is_empty():
		return {"id": "", "label": "", "name": ""}
	return {"id": target["id"], "label": target["label"], "name": target["name"]}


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
	}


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
	for player_id in _sorted_player_ids():
		positions[player_id] = (players[player_id] as SessionPlayer).sim.position
	return {
		"tick": tick,
		"clock": clock,
		"dt": dt,
		"players": players,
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


func _sorted_player_ids() -> Array:
	var ids := players.keys()
	ids.sort()
	return ids
