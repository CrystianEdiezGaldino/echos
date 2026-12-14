extends TestCase
## Sala de prova de ponta a ponta: servidor real e clientes ENet em localhost, porta livre.
## T01, T02 e T03 do plano de protótipo, a dupla (um segura a placa, outro cruza) e a barreira da grade.

const PLATE := Vector3(-6.0, 0.0, 0.0)      # centro da placa (marcador PlateMarker)
const GATE_X := 6.0                          # linha da grade (marcador GateMarker)
const RUN_TO := Vector3(6.5, 0.0, 0.0)      # além da grade: travessia completa
const CONNECT_SECONDS := 5.0
const TIMEOUT_SECONDS := 25.0
const SETTLE_SECONDS := 5.0                  # tempo depois da travessia (eco já acabou)
const STEP := GameConst.SIM_DT


func _open(seed_value: int) -> RoomRig:
	var rig := RoomRig.new()
	check_eq(rig.open(tree, seed_value), OK, "servidor de teste abre em porta livre")
	return rig


func _server_position(rig: RoomRig, client: RoomClient) -> Vector3:
	return rig.server.session.players[client.player_id()].sim.position


func test_t01_v_on_entry_has_no_echo_and_no_loss() -> void:
	var rig := _open(11)
	var ari := rig.add_client("Ari")
	check(await rig.wait_all_ready(CONNECT_SECONDS), "entrada na partida")
	var drive := func(step: int) -> bool:
		if step == 3:
			ari.queue_intent("echo")
		return step > 3 and ari.count("echo_result") >= 1
	await rig.run(TIMEOUT_SECONDS, drive)
	check_eq(ari.count("echo_result", "no_history"), 1, "V logo ao entrar: sem histórico, nada acontece")
	check_eq(ari.count("echo_spawned"), 0, "nenhum eco nasce")
	check_eq(rig.server.session.players[ari.player_id()].sim.hp, GameConst.BASE_HP, "nenhuma perda de vida")
	check_eq(rig.system.echo_charges(ari.player_id()), GameConst.ECHO_CHARGES, "cargas intactas")
	rig.close()


func test_t02_echo_holds_plate_and_gate_stays_locked_for_both() -> void:
	var rig := _open(21)
	var ari := rig.add_client("Ari")
	var bia := rig.add_client("Bia")
	check(await rig.wait_all_ready(CONNECT_SECONDS), "entrada dos dois clientes")
	var s := {"phase": 0, "time": 0.0}
	var drive := func(_step: int) -> bool:
		match s["phase"]:
			0:
				if ari.steer_to(PLATE):
					s["phase"] = 1
			1:
				s["time"] += STEP
				if s["time"] >= GameConst.DEMO_HOLD_SECONDS:
					ari.queue_intent("echo")
					s["phase"] = 2
			2:
				if ari.count("echo_result", "confirmed") >= 1:
					s["phase"] = 3
			3:
				if ari.steer_to(RUN_TO):
					s["phase"] = 4
					s["time"] = 0.0
			4:
				s["time"] += STEP
				if s["time"] >= SETTLE_SECONDS:
					return true
		return false
	await rig.run(TIMEOUT_SECONDS, drive)
	check_eq(ari.count("echo_result", "confirmed"), 1, "V confirmado pelo servidor")
	check_eq(ari.count("echo_spawned"), 1, "dono recebe o eco")
	check_eq(bia.count("echo_spawned"), 1, "outro jogador vê o mesmo eco")
	check_eq(ari.last("echo_state").get("charges", -1), GameConst.ECHO_CHARGES - 1, "V gasta uma carga")
	check(ari.count("gate_state_changed") >= 2, "dono recebe abertura e trava da grade")
	check(_has_gate_event(ari, true, false), "grade abriu segurada pelo eco (sem trava ainda)")
	check(rig.system.gate_locked(), "servidor trava a grade após a travessia")
	check(_server_position(rig, ari).x >= GATE_X, "Ari cruzou a grade")
	for c in [ari, bia]:
		var last_gate: Dictionary = c.last("gate_state_changed")
		check_eq(last_gate.get("open", false), true, "trava vista igual: aberta")
		check_eq(last_gate.get("locked", false), true, "trava vista igual: travada")
	check_eq(bia.last("gate_state_changed"), ari.last("gate_state_changed"), "os dois clientes veem o mesmo estado")
	rig.close()


func test_t03_rewind_keeps_hp_mana_and_charges() -> void:
	var rig := _open(31)
	var ari := rig.add_client("Ari")
	check(await rig.wait_all_ready(CONNECT_SECONDS), "entrada na partida")
	var s := {"phase": 0, "time": 0.0, "before": Vector3.ZERO}
	var drive := func(_step: int) -> bool:
		var sim: CharacterSim = rig.server.session.players[ari.player_id()].sim
		match s["phase"]:
			0:
				if ari.steer_to(PLATE):
					s["phase"] = 1
			1:
				s["time"] += STEP
				if s["time"] >= GameConst.DEMO_HOLD_SECONDS + 0.5:
					sim.hp = 200.0
					sim.mana = 40.0
					sim.stamina = 30.0
					s["phase"] = 2
					s["time"] = 0.0
			2:
				s["time"] += STEP
				ari.steer_to(Vector3(-2.0, 0.0, 3.0))
				if s["time"] >= 1.0:
					ari.dir = Vector2.ZERO
					s["before"] = sim.position
					ari.queue_intent("echo")
					s["phase"] = 3
			3:
				if ari.count("echo_result") >= 1:
					s["phase"] = 4
					s["time"] = 0.0
			4:
				s["time"] += STEP
				if s["time"] >= 1.0:
					return true
		return false
	await rig.run(TIMEOUT_SECONDS, drive)
	var sim: CharacterSim = rig.server.session.players[ari.player_id()].sim
	check_eq(ari.count("echo_result", "confirmed"), 1, "V confirmado depois de andar")
	var path: PackedVector3Array = ari.first_data("echo_spawned").get("path", PackedVector3Array())
	check(path.size() > 0, "eco tem trajetória")
	if path.size() > 0:
		check(sim.position.distance_to(path[0]) < 0.05, "posição volta ao início do trecho")
	check(sim.position.distance_to(s["before"]) > 1.0, "Ari estava longe do ponto de volta")
	check_near(sim.hp, 200.0, 0.001, "vida não volta")
	check(sim.mana < 60.0, "mana não volta ao valor de quatro segundos antes")
	check_eq(rig.system.echo_charges(ari.player_id()), GameConst.ECHO_CHARGES - 1, "carga não volta")
	rig.close()


func test_plate_holder_and_crosser_open_gate_without_spending_charges() -> void:
	var rig := _open(41)
	var ari := rig.add_client("Ari")
	var bia := rig.add_client("Bia")
	check(await rig.wait_all_ready(CONNECT_SECONDS), "entrada dos dois clientes")
	var s := {"phase": 0, "time": 0.0}
	var drive := func(_step: int) -> bool:
		match s["phase"]:
			0:
				if ari.steer_to(PLATE):
					ari.dir = Vector2.ZERO
					s["phase"] = 1
					s["time"] = 0.0
			1:
				s["time"] += STEP
				if s["time"] >= 2.0:
					s["phase"] = 2
			2:
				if bia.steer_to(RUN_TO):
					s["phase"] = 3
					s["time"] = 0.0
			3:
				s["time"] += STEP
				if s["time"] >= 1.0:
					return true
		return false
	await rig.run(TIMEOUT_SECONDS, drive)
	check(rig.system.gate_locked(), "quem segura a placa abre a grade e quem cruza a trava")
	check_eq(ari.count("echo_spawned"), 0, "ninguém usou V")
	check_eq(ari.last("echo_state").get("charges", -1), GameConst.ECHO_CHARGES, "Ari mantém as cargas")
	check_eq(bia.last("echo_state").get("charges", -1), GameConst.ECHO_CHARGES, "Bia mantém as cargas")
	check_eq(bia.last("gate_state_changed").get("locked", false), true, "Bia vê a grade travada")
	check_eq(ari.last("gate_state_changed").get("locked", false), true, "Ari vê a grade travada")
	rig.close()


func test_closed_gate_blocks_movement_without_plate() -> void:
	var rig := _open(51)
	var ari := rig.add_client("Ari")
	check(await rig.wait_all_ready(CONNECT_SECONDS), "entrada na partida")
	var drive := func(_step: int) -> bool:
		ari.steer_to(Vector3(GATE_X + 1.0, 0.0, 0.0))
		return false
	await rig.run(4.0, drive)
	var x := _server_position(rig, ari).x
	check(x < GATE_X, "grade fechada barra a passagem (x=%.2f)" % x)
	check(x > GATE_X - 1.0, "Ari chega à grade, não fica longe dela (x=%.2f)" % x)
	check(not rig.system.gate_open(), "grade continua fechada sem placa")
	check(not _has_gate_event(ari, true, false), "nenhuma abertura sem placa")
	check(not _has_gate_event(ari, true, true), "nenhuma trava sem placa")
	rig.close()


func _has_gate_event(client: RoomClient, open: bool, locked: bool) -> bool:
	for e in client.events:
		if e["kind"] == "gate_state_changed" and bool(e["data"].get("open", false)) == open \
				and bool(e["data"].get("locked", false)) == locked:
			return true
	return false
