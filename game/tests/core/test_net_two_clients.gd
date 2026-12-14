extends TestCase
## Servidor e dois clientes ENet em localhost, em tempo real. Um anda; o outro deve ver a mesma posição.
## Também confere a recusa de versão pela rede.

const PORT := 24691
const REJECT_PORT := 24692
const RUN_SECONDS := 4.0
const WALK_SECONDS := 2.0
const TIMEOUT_SECONDS := 3.0


func _pump_once(server: NetServer, clients: Array[NetClient], last_usec: int) -> float:
	await tree.process_frame
	var now := Time.get_ticks_usec()
	var dt := float(now - last_usec) / 1000000.0
	server.pump(dt)
	for client in clients:
		client.pump(dt)
	return dt


func test_two_clients_see_the_same_position() -> void:
	var server := NetServer.new()
	check_eq(server.start(PORT, "127.0.0.1", 3), OK, "servidor abre a porta de teste")
	var mover := NetClient.new()
	var watcher := NetClient.new()
	mover.connect_to("127.0.0.1", PORT, "Andarilho")
	watcher.connect_to("127.0.0.1", PORT, "Observador")
	var prediction := PlayerPrediction.new()
	var watcher_others: Array = []
	mover.state_received.connect(func(state: Dictionary) -> void: prediction.reconcile(state["ack"]))
	watcher.state_received.connect(func(state: Dictionary) -> void: watcher_others.append(state["others"]))
	var clients: Array[NetClient] = [mover, watcher]
	var last := Time.get_ticks_usec()
	var elapsed := 0.0
	var accumulator := 0.0
	while elapsed < RUN_SECONDS:
		var dt := await _pump_once(server, clients, last)
		last = Time.get_ticks_usec()
		elapsed += dt
		accumulator += dt
		while accumulator >= GameConst.SIM_DT and mover.is_ready():
			accumulator -= GameConst.SIM_DT
			var dir := Vector2(0.0, 1.0) if elapsed < WALK_SECONDS else Vector2.ZERO
			prediction.make_command(dir, Vector3.ZERO, "")
			mover.send_commands(prediction.window())
	check_eq(mover.player_id, "p1", "primeiro jogador recebe p1")
	check_eq(watcher.player_id, "p2", "segundo jogador recebe p2")
	var server_pos: Vector3 = server.session.players["p1"].sim.position
	check_eq(server_pos.z > 5.0, true, "servidor simulou a caminhada")
	check_near(prediction.sim.position.distance_to(server_pos), 0.0, 0.01, "previsão do andarilho concorda com o servidor")
	var seen := _last_position_of(watcher_others, "p1")
	check_near(seen.distance_to(server_pos), 0.0, 0.01, "observador vê a mesma posição")
	_close(server, [mover, watcher])


func test_wrong_version_is_rejected_over_the_network() -> void:
	var server := NetServer.new()
	check_eq(server.start(REJECT_PORT, "127.0.0.1", 3), OK, "servidor abre a porta de recusa")
	var stranger := NetClient.new()
	var reasons: Array = []
	stranger.rejected.connect(func(reason: String) -> void: reasons.append(reason))
	stranger.connect_to("127.0.0.1", REJECT_PORT, "Antigo", "0.0.1")
	var clients: Array[NetClient] = [stranger]
	var last := Time.get_ticks_usec()
	var elapsed := 0.0
	while reasons.is_empty() and elapsed < TIMEOUT_SECONDS:
		var dt := await _pump_once(server, clients, last)
		last = Time.get_ticks_usec()
		elapsed += dt
	check_eq(reasons, ["version_mismatch"], "servidor recusa versão diferente")
	check_eq(server.session.players.size(), 0, "nenhum jogador criado")
	_close(server, clients)


func _last_position_of(snapshots: Array, player_id: String) -> Vector3:
	var index := snapshots.size() - 1
	while index >= 0:
		for other in snapshots[index]:
			if other["id"] == player_id:
				return other["pos"]
		index -= 1
	return Vector3.INF


func _close(server: NetServer, clients: Array) -> void:
	for client in clients:
		(client as NetClient).disconnect_from_server()
		(client as NetClient).free()
	server.stop()
	server.free()
