extends TestCase
## Testes da frente Ecos: histórico circular, ativação, reprodução, salas e rede.

const DT := GameConst.SIM_DT
const PLATE := Vector3(0, 0, 0)
const OWNER := "p1"


func _fill(sys: EchoSystem, player: String, steps: int, pos_fn: Callable, first_tick: int = 0) -> void:
	for i in steps:
		var p: Vector3 = pos_fn.call(i)
		var on_plate := p.distance_to(PLATE) < 1.0
		sys.record(player, first_tick + i, p, 0.0, "plate_a" if on_plate else "")


func _free(_pos: Vector3) -> bool:
	return true


func _blocked(_pos: Vector3) -> bool:
	return false


func _new_system() -> EchoSystem:
	var sys := EchoSystem.new()
	sys.add_player(OWNER)
	return sys


func test_history_wraps_at_120_samples() -> void:
	var h := EchoHistory.new()
	for i in 200:
		h.record(i, Vector3(i, 0, 0), 0.0, "")
	check_eq(h.sample_count(), 120, "capacidade")
	check_eq(h.tick_at(0), 80, "mais antiga")
	check_eq(h.tick_at(119), 199, "mais recente")
	check_near(h.seconds_available(), 4.0, 0.05, "segundos")


func test_history_seconds_and_empty() -> void:
	var h := EchoHistory.new()
	check_near(h.seconds_available(), 0.0, 0.001, "vazio")
	for i in 31:
		h.record(i, Vector3.ZERO, 0.0, "")
	check_near(h.seconds_available(), 1.0, 0.04, "1 s")


func test_safe_point_requires_one_second_remaining() -> void:
	var h := EchoHistory.new()
	for i in 60:
		h.record(i, Vector3(i, 0, 0), 0.0, "")
	check(h.has_safe_point(_free), "livre")
	check(not h.has_safe_point(_blocked), "bloqueado")
	# só os últimos 10 passos livres: não restam 1 s
	var only_tail := func(p: Vector3) -> bool: return p.x >= 50.0
	check(not h.has_safe_point(only_tail), "cauda curta")


func test_t01_no_history_keeps_charges() -> void:
	var sys := _new_system()
	var r := sys.activate(OWNER, 10, _free)
	check_eq(r["result"], "no_history", "vazio")
	_fill(sys, OWNER, 20, func(i: int) -> Vector3: return Vector3(i, 0, 0))
	r = sys.activate(OWNER, 30, _free)
	check_eq(r["result"], "no_history", "menos de 1 s")
	check_eq(sys.get_charges(OWNER), 2, "cargas")


func test_t01_all_blocked_keeps_charges() -> void:
	var sys := _new_system()
	_fill(sys, OWNER, 120, func(i: int) -> Vector3: return Vector3(i * 0.1, 0, 0))
	var r := sys.activate(OWNER, 120, _blocked)
	check_eq(r["result"], "blocked", "bloqueado")
	check_eq(sys.get_charges(OWNER), 2, "cargas")
	check(not sys.has_active_echo(OWNER), "sem eco")
	check_eq(sys.get_state(OWNER, _free)["history_seconds"] > 3.9, true, "histórico mantido")


func test_confirm_spends_one_charge_and_repositions_owner() -> void:
	var sys := _new_system()
	_fill(sys, OWNER, 120, func(i: int) -> Vector3: return Vector3(i * 0.1, 0, 2.0))
	var r := sys.activate(OWNER, 120, _free)
	check_eq(r["result"], "confirmed", "resultado")
	check_eq(sys.get_charges(OWNER), 1, "carga gasta")
	check_near((r["reposition"] as Vector3).x, 0.0, 0.01, "início")
	check_eq(r["owner_id"], OWNER, "dono")
	check(str(r["echo_id"]) != "", "id")
	check_eq(r["start_tick"], 120, "tick inicial")
	check(r.has("path"), "trajetória")


func test_blocked_start_finds_first_valid_point_with_one_second_left() -> void:
	var sys := _new_system()
	_fill(sys, OWNER, 120, func(i: int) -> Vector3: return Vector3(float(i), 0, 0))
	var free_from_40 := func(p: Vector3) -> bool: return p.x >= 40.0
	var r := sys.activate(OWNER, 120, free_from_40)
	check_eq(r["result"], "confirmed", "resultado")
	check_near((r["reposition"] as Vector3).x, 40.0, 0.01, "primeiro livre")
	var remaining: float = float(r["duration"])
	check(remaining >= 1.0, "ao menos 1 s")
	# livre só nos últimos 10 passos: recusa sem custo
	var sys2 := _new_system()
	_fill(sys2, OWNER, 120, func(i: int) -> Vector3: return Vector3(float(i), 0, 0))
	var only_tail := func(p: Vector3) -> bool: return p.x >= 110.0
	var r2 := sys2.activate(OWNER, 120, only_tail)
	check_eq(r2["result"], "blocked", "cauda curta")
	check_eq(sys2.get_charges(OWNER), 2, "sem custo")


func test_only_one_active_echo_per_person() -> void:
	var sys := _new_system()
	_fill(sys, OWNER, 120, func(i: int) -> Vector3: return Vector3(i * 0.1, 0, 0))
	check_eq(sys.activate(OWNER, 120, _free)["result"], "confirmed", "primeiro")
	_fill(sys, OWNER, 120, func(i: int) -> Vector3: return Vector3(i * 0.1, 0, 0), 121)
	var r := sys.activate(OWNER, 241, _free)
	check_eq(r["result"], "already_active", "segundo negado")
	check_eq(sys.get_charges(OWNER), 1, "sem custo extra")


func test_no_charges_after_two_uses() -> void:
	var sys := _new_system()
	for n in 2:
		_fill(sys, OWNER, 120, func(i: int) -> Vector3: return Vector3(i * 0.1, 0, 0), n * 1000)
		check_eq(sys.activate(OWNER, n * 1000 + 120, _free)["result"], "confirmed", "uso %d" % n)
		for s in 130:
			sys.step(DT, {})
	check(not sys.has_active_echo(OWNER), "terminou")
	_fill(sys, OWNER, 120, func(i: int) -> Vector3: return Vector3(i * 0.1, 0, 0), 5000)
	check_eq(sys.activate(OWNER, 5120, _free)["result"], "no_charges", "sem cargas")


func test_t02_echo_holds_plate_while_owner_crosses() -> void:
	var sys := _new_system()
	_fill(sys, OWNER, 120, func(_i: int) -> Vector3: return PLATE)  # 4 s na placa
	var r := sys.activate(OWNER, 120, _free)
	check_eq(r["result"], "confirmed", "confirmou")
	var crossing := 12.0 / GameConst.MOVE_SPEED
	check_near(crossing, 2.18, 0.05, "travessia")
	var elapsed := 0.0
	var always_on_plate := true
	while elapsed < crossing:
		sys.step(DT, {})
		elapsed += DT
		var echoes := sys.get_active_echo_positions()
		if echoes.size() != 1 or not bool(echoes[0]["on_plate"]) \
				or (echoes[0]["position"] as Vector3).distance_to(PLATE) > 0.05:
			always_on_plate = false
	check(always_on_plate, "eco segue na placa durante a travessia")


func test_t03_activation_result_carries_no_resources() -> void:
	var sys := _new_system()
	_fill(sys, OWNER, 120, func(i: int) -> Vector3: return Vector3(i * 0.1, 0, 0))
	var r := sys.activate(OWNER, 120, _free)
	for key in ["hp", "mana", "stamina", "cooldowns", "loot", "clock"]:
		check(not r.has(key), "não toca em %s" % key)
	var state := sys.get_state(OWNER, _free)
	for key in ["hp", "mana", "stamina"]:
		check(not state.has(key), "estado sem %s" % key)


func test_echo_copy_flags_forbid_actions() -> void:
	var sys := _new_system()
	_fill(sys, OWNER, 120, func(i: int) -> Vector3: return Vector3(i * 0.1, 0, 0))
	sys.activate(OWNER, 120, _free)
	var e := sys.get_active_echo_positions()[0]
	check_eq(e["can_attack"], false, "atacar")
	check_eq(e["can_collect"], false, "coletar")
	check_eq(e["can_revive"], false, "reanimar")
	check_eq(e["can_ring_bell"], false, "sino")
	check_eq(e["can_spawn_echo"], false, "novo eco")
	check_eq(e["can_press_plate"], true, "placa")


func test_echo_finishes_and_emits_removed_event() -> void:
	var sys := _new_system()
	_fill(sys, OWNER, 120, func(i: int) -> Vector3: return Vector3(i * 0.1, 0, 0))
	sys.activate(OWNER, 120, _free)
	var removed := 0
	for s in 150:
		for ev in sys.step(DT, {}):
			if ev["type"] == "echo_removed":
				removed += 1
	check_eq(removed, 1, "evento de remoção")
	check_eq(sys.get_active_echo_positions().size(), 0, "sem ecos")


func test_room_change_removes_echoes_and_restores_charges() -> void:
	var sys := _new_system()
	_fill(sys, OWNER, 120, func(i: int) -> Vector3: return Vector3(i * 0.1, 0, 0))
	sys.activate(OWNER, 120, _free)
	var events := sys.on_room_changed("sala_2")
	check_eq(sys.get_active_echo_positions().size(), 0, "ecos")
	check_eq(sys.get_charges(OWNER), GameConst.ECHO_CHARGES, "cargas")
	check_eq(events.size(), 1, "evento")
	check_eq(events[0]["type"], "echo_removed", "tipo")
	check_eq(sys.get_state(OWNER, _free)["history_seconds"], 0.0, "histórico limpo")


func test_reset_charges_for_training_plate() -> void:
	var sys := _new_system()
	_fill(sys, OWNER, 120, func(i: int) -> Vector3: return Vector3(i * 0.1, 0, 0))
	sys.activate(OWNER, 120, _free)
	sys.reset_charges()
	check_eq(sys.get_charges(OWNER), 2, "repostas")
	check(sys.has_active_echo(OWNER), "eco ativo mantido")


func test_path_is_quantized_and_roundtrips() -> void:
	var sys := _new_system()
	_fill(sys, OWNER, 120, func(i: int) -> Vector3: return Vector3(i * 0.123456, 0.5, 1.0))
	var r := sys.activate(OWNER, 120, _free)
	var inst := EchoInstance.from_dict(r)
	check_eq(inst.sample_count(), 120, "amostras")
	check_near(inst.position_at_step(10).x, 1.23, 0.006, "quantização de 1 cm")
	var again := EchoInstance.from_dict(inst.to_dict())
	check_eq(again.echo_id, inst.echo_id, "id")
	check_eq(again.sample_count(), 120, "ida e volta")


func test_reconnect_snapshot_has_only_remaining_part() -> void:
	var sys := _new_system()
	_fill(sys, OWNER, 120, func(i: int) -> Vector3: return Vector3(i * 0.1, 0, 0))
	sys.activate(OWNER, 120, _free)
	for s in 60:
		sys.step(DT, {})
	var snap := sys.get_snapshot(OWNER)
	check(not snap.is_empty(), "snapshot")
	var inst := EchoInstance.from_dict(snap)
	check_near(inst.sample_count() * DT, 2.0, 0.1, "trecho restante")
	check_near(inst.position_at_step(0).x, 6.0, 0.15, "retoma de onde parou")
	check(sys.get_snapshot("ninguem").is_empty(), "sem eco")


func test_state_reports_history_and_safe_point() -> void:
	var sys := _new_system()
	var s0 := sys.get_state(OWNER, _free)
	check_eq(s0["safe_point"], false, "sem histórico")
	_fill(sys, OWNER, 120, func(i: int) -> Vector3: return Vector3(i * 0.1, 0, 0))
	var s1 := sys.get_state(OWNER, _free)
	check_eq(s1["safe_point"], true, "com ponto")
	check_eq(s1["charges"], 2, "cargas")
	check_near(float(s1["history_seconds"]), 4.0, 0.05, "segundos")


func test_unknown_player_is_no_history() -> void:
	var sys := EchoSystem.new()
	check_eq(sys.activate("x", 1, _free)["result"], "no_history", "desconhecido")
