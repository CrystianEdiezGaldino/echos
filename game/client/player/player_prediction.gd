class_name PlayerPrediction
extends RefCounted
## Previsão só do movimento local. Usa o mesmo CharacterSim do servidor.
## Cada tick gera um comando; ele fica em "pendentes" até o servidor confirmar a sequência.
## Ao chegar uma confirmação: descarta o confirmado, volta ao estado do servidor e reaplica
## os pendentes. Assim a posição mostrada converge para a do servidor sem saltos grandes.

var sim := CharacterSim.new()
var _pending: Array[Dictionary] = []
var _next_seq := 1


## Gera o comando deste passo, aplica localmente e devolve o comando.
func make_command(dir: Vector2, aim: Vector3, intent: String) -> Dictionary:
	var cmd := {"seq": _next_seq, "dir": dir, "aim": aim, "intent": intent}
	_next_seq += 1
	_pending.append(cmd)
	sim.apply_command(cmd)
	return cmd


## Janela de comandos não confirmados, do mais antigo para o mais novo, para reenviar.
func window() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in range(mini(_pending.size(), GameConst.COMMAND_BATCH_MAX)):
		out.append(_pending[i])
	return out


func pending_count() -> int:
	return _pending.size()


func last_seq() -> int:
	return _next_seq - 1


## Aplica uma confirmação do servidor: estado em "seq" e replay dos comandos ainda não confirmados.
func reconcile(ack: Dictionary) -> float:
	var acked_seq: int = int(ack.get("seq", 0))
	var before := sim.position
	var still_pending: Array[Dictionary] = []
	for cmd in _pending:
		if int(cmd["seq"]) > acked_seq:
			still_pending.append(cmd)
	_pending = still_pending
	sim.load_dict(ack.get("sim", {}))
	for cmd in _pending:
		sim.apply_command(cmd)
	return before.distance_to(sim.position)
