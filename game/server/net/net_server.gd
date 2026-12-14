class_name NetServer
extends Node
## Servidor de rede (ENet bruto, sem API de multiplayer do Godot). Dono: Núcleo.
## Laço fixo: acumula o tempo e roda session.step(SIM_DT) a SIM_RATE/s; estado sai a STATE_RATE/s.
## Rodar sem janela: godot --headless --path game -- --server
## Mensagens são dicionários com a chave "t" (tipo), serializados com var_to_bytes.

const CHANNEL_RELIABLE := 0
const CHANNEL_UNRELIABLE := 1
const STEPS_PER_STATE := GameConst.SIM_RATE / GameConst.STATE_RATE

var session: NetSession
var bound_port := 0
var _host := ENetConnection.new()
var _open := false
var _accumulator := 0.0
var _steps_since_state := 0
var _player_by_peer: Dictionary = {}   # ENetPacketPeer -> player_id
var _peer_by_player: Dictionary = {}   # player_id -> ENetPacketPeer


## Abre a escuta. bind_address "*" aceita de qualquer interface; "127.0.0.1" fica local (modo solo).
func start(port: int, bind_address: String = "*", match_seed: int = 1) -> Error:
	session = NetSession.new(match_seed)
	session.player_left.connect(_on_session_player_left)
	var err := _host.create_host_bound(bind_address, port, GameConst.MAX_PLAYERS * 2, 2)
	if err != OK:
		push_error("NetServer: não abriu a porta %d (erro %d)" % [port, err])
		return err
	bound_port = _host.get_local_port()   # port 0 = porta livre escolhida pelo sistema (testes)
	_open = true
	return OK


func stop() -> void:
	if not _open:
		return
	for peer in _player_by_peer.keys():
		(peer as ENetPacketPeer).peer_disconnect_now()
	_host.flush()
	_host.destroy()
	_open = false
	_player_by_peer.clear()
	_peer_by_player.clear()


func _process(delta: float) -> void:
	pump(delta)


## Um quadro de rede: recebe pacotes, avança a simulação no passo fixo e envia o que for preciso.
func pump(delta: float) -> void:
	if not _open:
		return
	_service_events()
	_accumulator += delta
	var steps := 0
	while _accumulator >= GameConst.SIM_DT and steps < GameConst.MAX_SIM_STEPS_PER_FRAME:
		_accumulator -= GameConst.SIM_DT
		session.step(GameConst.SIM_DT)
		steps += 1
		_steps_since_state += 1
		if _steps_since_state >= STEPS_PER_STATE:
			_steps_since_state = 0
			_send_states()
	if steps == GameConst.MAX_SIM_STEPS_PER_FRAME:
		_accumulator = 0.0
	_flush_session_events()
	_host.flush()


func player_count() -> int:
	return _peer_by_player.size()


func _service_events() -> void:
	var event := _host.service(0)
	while event[0] != ENetConnection.EVENT_NONE:
		_handle_event(event)
		event = _host.service(0)


func _handle_event(event: Array) -> void:
	var kind: int = event[0]
	var peer: ENetPacketPeer = event[1]
	if kind == ENetConnection.EVENT_ERROR:
		push_error("NetServer: erro de transporte")
	elif kind == ENetConnection.EVENT_DISCONNECT:
		_drop_peer(peer)
	elif kind == ENetConnection.EVENT_RECEIVE:
		_handle_packet(peer, peer.get_packet())


func _handle_packet(peer: ENetPacketPeer, packet: PackedByteArray) -> void:
	var msg: Variant = bytes_to_var(packet)
	if not msg is Dictionary:
		push_error("NetServer: pacote malformado")
		return
	var data: Dictionary = msg
	match data.get("t", ""):
		"hello":
			_on_hello(peer, data)
		"cmds":
			_on_commands(peer, data)
		"party":
			_on_party(peer, data)
		_:
			push_error("NetServer: tipo desconhecido %s" % str(data.get("t", "")))


func _on_hello(peer: ENetPacketPeer, data: Dictionary) -> void:
	if _player_by_peer.has(peer):
		return
	var resume: Dictionary = data.get("resume", {})
	var result := session.hello(str(data.get("v", "")), str(data.get("name", "")), resume)
	if not result["ok"]:
		_send(peer, {"t": "reject", "reason": result["reason"], "expected": result.get("expected", "")}, true)
		peer.peer_disconnect_later()
		return
	var player_id: String = result["player_id"]
	_retire_previous_peer(player_id, peer)
	_player_by_peer[peer] = player_id
	_peer_by_player[player_id] = peer
	_send(peer, {"t": "welcome", "data": result["welcome"]}, true)


## Retomada: a conexão nova assume a vaga; a antiga (se ainda aberta) é encerrada sem sair da partida.
func _retire_previous_peer(player_id: String, peer: ENetPacketPeer) -> void:
	var previous = _peer_by_player.get(player_id, null)
	if previous == null or previous == peer:
		return
	_player_by_peer.erase(previous)
	(previous as ENetPacketPeer).peer_disconnect_later()


func _on_party(peer: ENetPacketPeer, data: Dictionary) -> void:
	if not _player_by_peer.has(peer):
		return
	var action := str(data.get("action", ""))
	var payload: Dictionary = data.get("data", {})
	var result := session.party_action(_player_by_peer[peer], action, payload)
	_send(peer, {"t": "party_result", "action": action, "result": result}, true)


func _on_commands(peer: ENetPacketPeer, data: Dictionary) -> void:
	if not _player_by_peer.has(peer):
		return
	var cmds: Array = data.get("cmds", [])
	var window: Array = cmds.slice(0, GameConst.COMMAND_BATCH_MAX)
	session.submit_commands(_player_by_peer[peer], window)


func _drop_peer(peer: ENetPacketPeer) -> void:
	if not _player_by_peer.has(peer):
		return
	var player_id: String = _player_by_peer[peer]
	_player_by_peer.erase(peer)
	if _peer_by_player.get(player_id, null) != peer:
		return   # a vaga já foi retomada por outra conexão; esta queda não afeta a sessão
	_peer_by_player.erase(player_id)
	session.on_peer_lost(player_id)


func _on_session_player_left(player_id: String) -> void:
	_peer_by_player.erase(player_id)


func _send_states() -> void:
	for player_id in _peer_by_player.keys():
		var peer: ENetPacketPeer = _peer_by_player[player_id]
		var state := {
			"t": "state",
			"clock": session.clock,
			"ack": session.ack_for(player_id),
			"others": session.others_for(player_id),
		}
		_send(peer, state, false)


func _flush_session_events() -> void:
	for event in session.drain_outbox():
		var msg := {"t": "event", "kind": event["kind"], "data": event["data"]}
		var target: String = event["to"]
		if target == "":
			for player_id in _peer_by_player.keys():
				_send(_peer_by_player[player_id], msg, true)
		elif _peer_by_player.has(target):
			_send(_peer_by_player[target], msg, true)


func _send(peer: ENetPacketPeer, msg: Dictionary, reliable: bool) -> void:
	if reliable:
		peer.send(CHANNEL_RELIABLE, var_to_bytes(msg), ENetPacketPeer.FLAG_RELIABLE)
	else:
		peer.send(CHANNEL_UNRELIABLE, var_to_bytes(msg), 0)
