extends TestCase
## Reconexão em rede real (ENet em localhost, porta livre): retomada dentro da reserva, recusa após 90 s,
## e retomada sem queda prévia (a conexão antiga cai e a vaga continua uma só).

const CONNECT_SECONDS := 5.0
const WAIT_SECONDS := 5.0


func _open_pair(seed_value: int) -> RoomRig:
	var rig := RoomRig.new()
	check_eq(rig.open(tree, seed_value), OK, "servidor de teste abre em porta livre")
	rig.add_client("Ari")
	rig.add_client("Bia")
	check(await rig.wait_all_ready(CONNECT_SECONDS), "entrada dos dois clientes")
	rig.server.session.start_party()
	return rig


## Bombeia servidor e clientes em tempo real até a condição ou o prazo. Devolve true se a condição veio.
func _pump_until(rig: RoomRig, condition: Callable, seconds: float) -> bool:
	var last := Time.get_ticks_usec()
	var elapsed := 0.0
	while elapsed < seconds:
		await tree.process_frame
		var dt := float(Time.get_ticks_usec() - last) / 1000000.0
		last = Time.get_ticks_usec()
		elapsed += dt
		rig.server.pump(dt)
		for client in rig.clients:
			client.net.pump(dt)
		if bool(condition.call()):
			return true
	return false


func test_reconnect_within_window_keeps_the_same_seat() -> void:
	var rig := await _open_pair(41)
	var ari := rig.clients[0]
	var session := rig.server.session
	var ari_id := ari.player_id()
	ari.net.drop_connection()
	check(await _pump_until(rig, func() -> bool: return session.party.is_absent(ari_id), 2.0), "queda: a vaga fica reservada")
	check(session.players.has(ari_id), "reservado continua na partida")
	check_eq(ari.net.reconnect(), OK, "reconexão abre nova conexão")
	var resumed := func() -> bool: return bool(ari.net.welcome.get("resumed", false))
	check(await _pump_until(rig, resumed, WAIT_SECONDS), "welcome de retomada chega")
	check_eq(ari.net.player_id, ari_id, "mesma identidade após retomada")
	check(session.party.is_online(ari_id), "volta conectado")
	check_eq(rig.server.player_count(), 2, "dois jogadores conectados")
	rig.close()


func test_return_after_window_is_refused_over_network_and_no_substitute() -> void:
	var rig := await _open_pair(43)
	var session := rig.server.session
	var bia := rig.clients[1]
	var bia_id := bia.player_id()
	bia.net.drop_connection()
	await _pump_until(rig, func() -> bool: return session.party.is_absent(bia_id), 2.0)
	for i in int(round(GameConst.RESERVE_SECONDS / GameConst.SIM_DT)):
		session.step(GameConst.SIM_DT)
	check(not session.players.has(bia_id), "reserva de 90 s acabou: Bia sai da partida")
	var reasons: Array[String] = []
	bia.net.rejected.connect(func(reason: String) -> void: reasons.append(reason))
	check_eq(bia.net.reconnect(), OK, "tentativa de retorno abre conexão")
	check(await _pump_until(rig, func() -> bool: return not reasons.is_empty(), WAIT_SECONDS), "servidor responde à tentativa")
	check_eq(reasons.front() if not reasons.is_empty() else "", "reserve_ended", "retorno após 90 s é recusado")
	check_eq(session.party.initial_count(), 2, "lista inicial continua com dois")
	check_eq(session.players.size(), 1, "nenhum substituto entrou")
	rig.close()


func test_takeover_without_prior_drop_keeps_one_seat() -> void:
	var rig := await _open_pair(47)
	var ari := rig.clients[0]
	var ari_id := ari.player_id()
	check_eq(ari.net.reconnect(), OK, "nova conexão enquanto a antiga ainda está aberta")
	var resumed := func() -> bool: return bool(ari.net.welcome.get("resumed", false))
	check(await _pump_until(rig, resumed, WAIT_SECONDS), "a nova conexão retoma a vaga")
	await _pump_until(rig, func() -> bool: return false, 1.0)
	check_eq(rig.server.player_count(), 2, "a conexão antiga é encerrada: ainda dois jogadores")
	check_eq(rig.server.session.players.size(), 2, "nenhuma vaga duplicada")
	check_eq(ari.net.player_id, ari_id, "mesma identidade")
	rig.close()
