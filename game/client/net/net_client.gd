class_name NetClient
extends Node
## Cliente de rede (ENet bruto). Dono: Núcleo.
## Entrega ao jogo: welcomed, rejected, state_received, event_received, disconnected.
## Não decide regra: só transporta comandos para o servidor e confirmações de volta.
## Em modo solo o mesmo cliente conecta em 127.0.0.1 ao servidor do próprio processo.

signal welcomed(welcome: Dictionary)
signal rejected(reason: String)
signal state_received(state: Dictionary)
signal event_received(kind: String, data: Dictionary)
signal disconnected

const CHANNEL_RELIABLE := 0
const CHANNEL_UNRELIABLE := 1

var player_id := ""
var welcome: Dictionary = {}
var connected := false
var outbound := NetImpairment.new(11)   # lag/perda do envio
var inbound := NetImpairment.new(23)    # lag/perda da recepção
var _host := ENetConnection.new()
var _peer: ENetPacketPeer
var _elapsed := 0.0
var _display_name := ""
var _version := GameConst.PROTOCOL_VERSION
var _open := false


func configure_impairment(lag_ms: float, loss: float) -> void:
	outbound.configure(lag_ms, loss)
	inbound.configure(lag_ms, loss)


func connect_to(address: String, port: int, display_name: String, version: String = GameConst.PROTOCOL_VERSION) -> Error:
	var err := _host.create_host(1, 2)
	if err != OK:
		push_error("NetClient: não criou o host ENet (%d)" % err)
		return err
	_display_name = display_name
	_version = version
	_peer = _host.connect_to_host(address, port, 2)
	_open = true
	return OK


func disconnect_from_server() -> void:
	if _peer != null and connected:
		_peer.peer_disconnect()
	_host.flush()
	_open = false
	connected = false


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
			rejected.emit(str(data.get("reason", "")))
		"state":
			state_received.emit(data)
		"event":
			event_received.emit(str(data.get("kind", "")), data.get("data", {}))
		_:
			push_error("NetClient: tipo desconhecido %s" % str(data.get("t", "")))


func _on_welcome(data: Dictionary) -> void:
	welcome = data
	player_id = str(data.get("player_id", ""))
	welcomed.emit(welcome)


## Envio direto (confiável) ou via fila de impedimento (não confiável).
func _transmit(payload: PackedByteArray, reliable: bool) -> void:
	if _peer == null:
		return
	if reliable:
		_peer.send(CHANNEL_RELIABLE, payload, ENetPacketPeer.FLAG_RELIABLE)
	else:
		_peer.send(CHANNEL_UNRELIABLE, payload, 0)
