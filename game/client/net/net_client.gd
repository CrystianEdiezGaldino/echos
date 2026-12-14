class_name NetClient
extends Node
## Cliente de rede (ENet bruto). Dono: Núcleo.
## Entrega ao jogo: welcomed, rejected, state_received, event_received, disconnected.
## Não decide regra: só transporta comandos para o servidor e confirmações de volta.
## Em modo solo o mesmo cliente conecta em 127.0.0.1 ao servidor do próprio processo.
## Queda: reconnect() volta à mesma vaga com o token recebido no welcome (dentro da reserva do servidor).

signal welcomed(welcome: Dictionary)
signal rejected(reason: String)
signal state_received(state: Dictionary)
signal event_received(kind: String, data: Dictionary)
signal disconnected

const CHANNEL_RELIABLE := 0
const CHANNEL_UNRELIABLE := 1
const PEER_CHANNELS := 2

var player_id := ""
var welcome: Dictionary = {}
var connected := false
var resume_token := ""                  # token de retomada (vazio até o primeiro welcome)
var outbound := NetImpairment.new(11)   # lag/perda do envio
var inbound := NetImpairment.new(23)    # lag/perda da recepção
var _host := ENetConnection.new()
var _peer: ENetPacketPeer
var _elapsed := 0.0
var _display_name := ""
var _version := GameConst.PROTOCOL_VERSION
var _address := ""
var _port := 0
var _open := false
var _host_created := false   # só destrói um host que já foi criado (destroy em host novo gera erro)


func configure_impairment(lag_ms: float, loss: float) -> void:
	outbound.configure(lag_ms, loss)
	inbound.configure(lag_ms, loss)


func connect_to(address: String, port: int, display_name: String, version: String = GameConst.PROTOCOL_VERSION) -> Error:
	_display_name = display_name
	_version = version
	_address = address
	_port = port
	resume_token = ""
	player_id = ""
	return _open_connection()


## Volta à mesma vaga depois de uma queda. Precisa de um welcome anterior (resume_token).
func reconnect() -> Error:
	if resume_token == "" or player_id == "":
		return ERR_UNAVAILABLE
	outbound.clear()
	inbound.clear()
	return _open_connection()


## Queda de rede (não é saída): mantém o token para reconnect().
func drop_connection() -> void:
	if _peer != null and connected:
		_peer.peer_disconnect()
	_host.flush()
	_open = false
	connected = false


## Saída definitiva: apaga o token, então o servidor não espera retorno.
func disconnect_from_server() -> void:
	drop_connection()
	resume_token = ""
	player_id = ""
	_release_host()


func _exit_tree() -> void:
	_release_host()


## Libera o host ENet (o aviso de saída já foi enviado pelo flush de drop_connection).
func _release_host() -> void:
	if _host_created:
		_host.destroy()
		_host_created = false
	_peer = null


## Ação de grupo (voto de reinício, expulsão). Confiável; a resposta chega como party_result.
func send_party_action(action: String, data: Dictionary = {}) -> void:
	if not connected:
		return
	_transmit(var_to_bytes({"t": "party", "action": action, "data": data}), true)


func _process(delta: float) -> void:
	pump(delta)


## Um quadro de rede: recebe, aplica atraso/perda de recepção e envia o que venceu.
func pump(delta: float) -> void:
	if not _open:
		return
	_elapsed += delta
	_service_events()
	for payload in inbound.take_due(_elapsed):
		_handle_packet(payload)
	for payload in outbound.take_due(_elapsed):
		_transmit(payload, false)
	_host.flush()


## Envia a janela de comandos não confirmados (o servidor ignora os já recebidos).
func send_commands(commands: Array) -> void:
	if not connected:
		return
	var msg := {"t": "cmds", "cmds": commands}
	outbound.submit(var_to_bytes(msg), false, _elapsed)


func is_ready() -> bool:
	return connected and player_id != ""


func _open_connection() -> Error:
	if _host_created:
		_host.destroy()
	_host = ENetConnection.new()
	_host_created = true
	var err := _host.create_host(1, PEER_CHANNELS)
	if err != OK:
		push_error("NetClient: não criou o host ENet (%d)" % err)
		return err
	_peer = _host.connect_to_host(_address, _port, PEER_CHANNELS)
	_open = true
	connected = false
	return OK


func _service_events() -> void:
	var event := _host.service(0)
	while event[0] != ENetConnection.EVENT_NONE:
		_handle_event(event)
		event = _host.service(0)


func _handle_event(event: Array) -> void:
	var kind: int = event[0]
	if kind == ENetConnection.EVENT_CONNECT:
		connected = true
		_send_hello()
	elif kind == ENetConnection.EVENT_DISCONNECT:
		connected = false
		disconnected.emit()
	elif kind == ENetConnection.EVENT_RECEIVE:
		inbound.submit(_peer.get_packet(), true, _elapsed)
	elif kind == ENetConnection.EVENT_ERROR:
		push_error("NetClient: erro de transporte")


func _send_hello() -> void:
	var msg := {"t": "hello", "v": _version, "name": _display_name}
	if resume_token != "" and player_id != "":
		msg["resume"] = {"player_id": player_id, "token": resume_token}
	_transmit(var_to_bytes(msg), true)


func _handle_packet(payload: PackedByteArray) -> void:
	var msg: Variant = bytes_to_var(payload)
	if not msg is Dictionary:
		push_error("NetClient: pacote malformado")
		return
	var data: Dictionary = msg
	match data.get("t", ""):
		"welcome":
			_on_welcome(data.get("data", {}))
		"reject":
			resume_token = ""   # recusa (inclusive retomada negada): não tenta de novo com o mesmo token
			rejected.emit(str(data.get("reason", "")))
		"state":
			state_received.emit(data)
		"event":
			event_received.emit(str(data.get("kind", "")), data.get("data", {}))
		"party_result":
			event_received.emit("party_result", data.get("result", {}))
		_:
			push_error("NetClient: tipo desconhecido %s" % str(data.get("t", "")))


func _on_welcome(data: Dictionary) -> void:
	welcome = data
	player_id = str(data.get("player_id", ""))
	resume_token = str(data.get("resume_token", resume_token))
	welcomed.emit(welcome)


## Envio direto (confiável) ou via fila de impedimento (não confiável).
func _transmit(payload: PackedByteArray, reliable: bool) -> void:
	if _peer == null:
		return
	if reliable:
		_peer.send(CHANNEL_RELIABLE, payload, ENetPacketPeer.FLAG_RELIABLE)
	else:
		_peer.send(CHANNEL_UNRELIABLE, payload, 0)
