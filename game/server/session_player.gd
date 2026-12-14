class_name SessionPlayer
extends RefCounted
## Jogador dentro de uma NetSession. Perfil descartável: nada aqui é gravado em disco.

const MAX_QUEUED_COMMANDS := 60  # teto da fila: protege o servidor de um cliente que envie sem parar

var id := ""
var display_name := ""
var room_id := ""
var sim := CharacterSim.new()
var queue: Array[Dictionary] = []   # comandos aceitos, ainda não simulados (ordem de sequência)
var last_enqueued_seq := 0          # maior sequência já aceita (descarta repetidas)
var last_processed_seq := 0         # última sequência simulada: vai na confirmação
var channel: Dictionary = {}        # interação em andamento: {target_id, progress, duration}


## Enfileira comandos em ordem. Sequências já aceitas ou fora de ordem são ignoradas.
## Devolve quantos comandos novos entraram na fila.
func enqueue(commands: Array) -> int:
	var accepted := 0
	for raw in commands:
		if queue.size() >= MAX_QUEUED_COMMANDS:
			break
		if not raw is Dictionary:
			continue
		var cmd: Dictionary = raw
		var seq: int = int(cmd.get("seq", 0))
		if seq <= last_enqueued_seq:
			continue
		last_enqueued_seq = seq
		queue.append(cmd)
		accepted += 1
	return accepted


## Retira o próximo comando da fila. Vazio quando não há nada a simular neste passo.
func pop_command() -> Dictionary:
	if queue.is_empty():
		return {}
	var cmd: Dictionary = queue.pop_front()
	last_processed_seq = int(cmd.get("seq", last_processed_seq))
	return cmd
