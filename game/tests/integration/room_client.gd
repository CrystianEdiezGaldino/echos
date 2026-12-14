class_name RoomClient
extends RefCounted
## Cliente de teste para integração: NetClient + previsão + registro dos eventos recebidos.
## Não é a cena do jogo. Cada passo de simulação envia um comando (direção e, opcionalmente, uma intenção).

const ARRIVE_DISTANCE := 0.2   # mesma folga do roteiro de demonstração

var net := NetClient.new()
var prediction := PlayerPrediction.new()
var dir := Vector2.ZERO
var events: Array[Dictionary] = []   # {kind: String, data: Dictionary}, na ordem de chegada
var last_ack: Dictionary = {}        # confirmação do último estado recebido
var _intents: Array[String] = []


func _init() -> void:
	net.state_received.connect(_on_state)
	net.event_received.connect(_on_event)


func queue_intent(intent: String) -> void:
	_intents.append(intent)


func is_ready() -> bool:
	return net.is_ready()


func player_id() -> String:
	return net.player_id


func position() -> Vector3:
	return prediction.sim.position


## Anda na direção do alvo (xz). Devolve true ao chegar; para ao chegar.
func steer_to(target: Vector3) -> bool:
	var here := position()
	var flat := Vector2(target.x - here.x, target.z - here.z)
	if flat.length() <= ARRIVE_DISTANCE:
		dir = Vector2.ZERO
		return true
	dir = flat.normalized()
	return false


## Um passo de simulação: gera o comando e envia a janela.
func step_once() -> void:
	var intent: String = _intents.pop_front() if not _intents.is_empty() else ""
	prediction.make_command(dir, Vector3.ZERO, intent)
	net.send_commands(prediction.window())


func count(kind: String, result: String = "") -> int:
	var n := 0
	for e in events:
		if e["kind"] == kind and (result == "" or str(e["data"].get("result", "")) == result):
			n += 1
	return n


## Último dado recebido do tipo, ou {} se nenhum.
func last(kind: String) -> Dictionary:
	for i in range(events.size() - 1, -1, -1):
		if events[i]["kind"] == kind:
			return events[i]["data"]
	return {}


func first_data(kind: String) -> Dictionary:
	for e in events:
		if e["kind"] == kind:
			return e["data"]
	return {}


func _on_state(state: Dictionary) -> void:
	if state.has("ack"):
		last_ack = state["ack"]
		prediction.reconcile(state["ack"])


func _on_event(kind: String, data: Dictionary) -> void:
	events.append({"kind": kind, "data": data})
