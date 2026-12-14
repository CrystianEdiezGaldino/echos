class_name RoomRig
extends RefCounted
## Servidor real da sala de prova em localhost (porta livre escolhida pelo sistema) e clientes ENet
## de verdade, bombeados em tempo real. Cada passo de simulação chama o roteiro (drive) e depois
## envia o comando de cada cliente.

const STEP := GameConst.SIM_DT
const MAX_BACKLOG := 5.0   # passos acumulados sem enviar (evita rajada depois de um travamento)

var server: NetServer
var system: ProofRoomSystem
var chapter: Dictionary = {}   # training e missions, quando instalados (install_chapter)
var clients: Array[RoomClient] = []
## Congela o relógio de simulação do servidor (só a rede anda). Usado para testes que dependem de
## tempo de simulação (ex.: eco ativo) sem depender do relógio de parede.
var sim_frozen := false
var fixed_dt := 0.0        # >0: cada quadro vale este tempo (teste sem depender da velocidade da máquina)
var _tree: SceneTree


## Abre o servidor com a sala de prova instalada. Devolve OK ou erro do ENet.
func open(tree: SceneTree, match_seed: int, progression: ProgressionService = null) -> Error:
	_tree = tree
	server = NetServer.new()
	var err := server.start(0, "127.0.0.1", match_seed)
	if err == OK:
		system = MatchAssembler.install_proof_room(server.session)
		chapter = MatchAssembler.install_chapter(server.session, progression, system)
	return err


func add_client(display_name: String) -> RoomClient:
	var client := RoomClient.new()
	client.net.connect_to("127.0.0.1", server.bound_port, display_name)
	clients.append(client)
	return client


## Espera todos entrarem (welcome recebido). Devolve false se o tempo acabar.
func wait_all_ready(max_seconds: float) -> bool:
	var last := Time.get_ticks_usec()
	var elapsed := 0.0
	while elapsed < max_seconds:
		var dt := await _frame(last)
		last = Time.get_ticks_usec()
		elapsed += dt
		if _all_ready():
			return true
	return false


## Roda a partida em tempo real. drive(step) -> bool é chamado antes de cada passo de simulação
## (define dir e intenções dos clientes); devolve true para encerrar. Retorna os segundos decorridos.
func run(max_seconds: float, drive: Callable) -> float:
	var last := Time.get_ticks_usec()
	var elapsed := 0.0
	var acc := 0.0
	var step := 0
	while elapsed < max_seconds:
		var dt := await _frame(last)
		last = Time.get_ticks_usec()
		elapsed += dt
		acc = minf(acc + dt, STEP * MAX_BACKLOG)
		while acc >= STEP and _all_ready():
			acc -= STEP
			if bool(drive.call(step)):
				return elapsed
			for client in clients:
				client.step_once()
			step += 1
	return elapsed



## Só bombeia servidor e clientes por `seconds` (sem roteiro): usado para deixar um cliente caído um tempo.
func pump_for(seconds: float) -> void:
	var last := Time.get_ticks_usec()
	var elapsed := 0.0
	while elapsed < seconds:
		elapsed += await _frame(last)
		last = Time.get_ticks_usec()


## Bombeia rede (com a simulação como estiver) até a condição ser verdadeira ou o tempo acabar.
func pump_until(max_seconds: float, condition: Callable) -> bool:
	var last := Time.get_ticks_usec()
	var elapsed := 0.0
	while elapsed < max_seconds:
		if bool(condition.call()):
			return true
		elapsed += await _frame(last)
		last = Time.get_ticks_usec()
	return bool(condition.call())


func close() -> void:
	for client in clients:
		client.net.disconnect_from_server()
	if server != null:
		server.stop()


func _frame(last_usec: int) -> float:
	await _tree.process_frame
	var dt := fixed_dt if fixed_dt > 0.0 else float(Time.get_ticks_usec() - last_usec) / 1000000.0
	server.pump(0.0 if sim_frozen else dt)
	for client in clients:
		client.net.pump(dt)
	return dt


func _all_ready() -> bool:
	if clients.is_empty():
		return false
	for client in clients:
		if not client.is_ready():
			return false
	return true
