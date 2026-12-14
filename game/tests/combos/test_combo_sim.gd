extends TestCase
## Combos na simulação (servidor e previsão usam o mesmo CharacterSim): corrente por afinidade,
## golpe no ar, golpe de dash, contra-golpe depois de rolamento que esquivou, e técnica dentro da janela.

const DT := GameConst.SIM_DT


func _sim(aff: String) -> CharacterSim:
	var sim := CharacterSim.new()
	sim.set_affinity(aff)
	return sim


func _cmd(sim: CharacterSim, intent: String = "", dir: Vector2 = Vector2.ZERO) -> void:
	sim.apply_command({"dir": dir, "aim": Vector3(0.0, 0.0, -5.0), "intent": intent})


## Espera a recuperação acabar e pede um golpe; devolve o tipo aceito ("" se recusou).
func _attack_when_ready(sim: CharacterSim) -> String:
	var guard := 0
	while sim.basic_lock > CombatantState.TIME_EPS and guard < 200:
		_cmd(sim)
		guard += 1
	_cmd(sim, "attack")
	return sim.attack_kind if sim.started == "attack" else ""


func _ticks(seconds: float) -> int:
	return int(round(seconds / DT))


func test_vendaval_chain_has_four_hits_with_its_own_recovery() -> void:
	var sim := _sim("vendaval")
	var indexes: Array[int] = []
	for i in 5:
		_cmd(sim)
		_cmd(sim, "attack")
		indexes.append(sim.swing_index)
		check_near(sim.basic_lock, sim.attack_move.time, DT * 0.5, "recuperação do golpe %d" % i)
		while sim.basic_lock > CombatantState.TIME_EPS:
			_cmd(sim)
	check_eq(indexes, [0, 1, 2, 3, 0], "quatro golpes e volta ao primeiro")


func test_mare_chain_cycles_three_hits() -> void:
	var sim := _sim("mare")
	var indexes: Array[int] = []
	for i in 4:
		_attack_when_ready(sim)
		indexes.append(sim.swing_index)
	check_eq(indexes, [0, 1, 2, 0], "três golpes pesados em ciclo")
	check_eq(sim.attack_move.clip, "mare_golpe_1", "o ciclo recomeça no golpe 1")


func test_attack_during_recovery_is_denied_with_reason() -> void:
	var sim := _sim("brasa")
	_cmd(sim, "attack")
	_cmd(sim, "attack")
	check_eq(sim.started, "", "segundo golpe em recuperação não sai")
	check_eq(sim.denied, "attack:recuperacao", "motivo da recusa")


func test_attack_in_the_air_uses_the_air_move_and_keeps_the_chain() -> void:
	var sim := _sim("vendaval")
	_cmd(sim, "jump")
	_cmd(sim, "attack")
	check_eq(sim.attack_kind, "air", "golpe no ar")
	check_eq(sim.attack_move.clip, "vendaval_aereo", "clipe do ar")
	check_eq(sim.swing_index, 0, "o ar não usa a corrente")
	check_eq(_attack_when_ready_after_landing(sim), "basic", "depois de pousar, a corrente começa do 1º")
	check_eq(sim.swing_index, 0, "primeiro golpe da corrente")


func _attack_when_ready_after_landing(sim: CharacterSim) -> String:
	var guard := 0
	while (sim.is_airborne() or sim.basic_lock > CombatantState.TIME_EPS) and guard < 200:
		_cmd(sim)
		guard += 1
	return _attack_when_ready(sim)


func test_attack_right_after_dash_uses_the_dash_move() -> void:
	var sim := _sim("brasa")
	_cmd(sim, "dash", Vector2(1.0, 0.0))
	var guard := 0
	while sim.dash_time_left > 0.0 and guard < 60:
		_cmd(sim, "", Vector2(1.0, 0.0))
		guard += 1
	_cmd(sim, "attack")
	check_eq(sim.attack_kind, "dash", "logo depois do dash")
	check_eq(sim.attack_move.clip, "brasa_dash_golpe", "clipe do golpe de dash")


func test_dash_follow_expires_after_its_window() -> void:
	var sim := _sim("brasa")
	_cmd(sim, "dash", Vector2(1.0, 0.0))
	var window: float = sim.combo.dash_follow_window
	var waited := 0
	while sim.dash_time_left > 0.0:
		_cmd(sim, "", Vector2(1.0, 0.0))
		waited += 1
	for i in _ticks(window + 0.1):
		_cmd(sim)
	_cmd(sim, "attack")
	check_eq(sim.attack_kind, "basic", "passada a janela, volta à corrente")


func test_counter_needs_a_dodged_hit_then_a_roll() -> void:
	var sim := _sim("mare")
	_cmd(sim, "dodge", Vector2(0.0, 1.0))
	sim.open_counter()
	var guard := 0
	while sim.dodge_time_left > 0.0 and guard < 60:
		_cmd(sim)
		guard += 1
	_cmd(sim, "attack")
	check_eq(sim.attack_kind, "counter", "contra-golpe depois do rolamento que esquivou")
	check_eq(sim.attack_move.clip, "mare_contra", "clipe do contra-golpe")


func test_counter_without_a_dodged_hit_is_a_plain_chain_hit() -> void:
	var sim := _sim("mare")
	_cmd(sim, "dodge", Vector2(0.0, 1.0))
	var guard := 0
	while sim.dodge_time_left > 0.0 and guard < 60:
		_cmd(sim)
		guard += 1
	_cmd(sim, "attack")
	check_eq(sim.attack_kind, "basic", "rolamento sem esquiva não dá contra-golpe")


func test_counter_window_expires_after_the_roll() -> void:
	var sim := _sim("vendaval")
	_cmd(sim, "dodge", Vector2(0.0, 1.0))
	sim.open_counter()
	var guard := 0
	while sim.dodge_time_left > 0.0 and guard < 60:
		_cmd(sim)
		guard += 1
	for i in _ticks(sim.combo.counter_window + 0.1):
		_cmd(sim)
	_cmd(sim, "attack")
	check_eq(sim.attack_kind, "basic", "janela do contra-golpe passou")


func test_technique_inside_the_window_cuts_recovery_and_gives_a_bonus() -> void:
	var sim := _sim("vendaval")
	_cmd(sim, "attack")
	var before := sim.basic_lock
	sim.note_technique()
	check_near(sim.basic_lock, before - sim.combo.technique_lock_cut, DT * 0.5, "recarga do básico encurtada")
	while sim.basic_lock > CombatantState.TIME_EPS:
		_cmd(sim)
	_cmd(sim, "attack")
	check(sim.attack_bonus, "próximo golpe leva o bônus")
	_cmd(sim)
	while sim.basic_lock > CombatantState.TIME_EPS:
		_cmd(sim)
	_cmd(sim, "attack")
	check(not sim.attack_bonus, "o bônus vale para um golpe só")


func test_technique_outside_the_window_changes_nothing() -> void:
	var sim := _sim("vendaval")
	sim.note_technique()
	check_eq(sim.basic_lock, 0.0, "sem corrente aberta, a recarga não muda")
	_cmd(sim, "attack")
	check(not sim.attack_bonus, "sem bônus fora da janela")


func test_state_round_trip_keeps_counter_and_dash_follow() -> void:
	var sim := _sim("brasa")
	sim.open_counter()
	sim.dash_follow_left = 0.2
	sim.technique_bonus = true
	var copy := _sim("brasa")
	copy.load_dict(sim.to_dict())
	check(copy.counter_pending == sim.counter_pending, "contra-golpe pendente vai e volta")
	check_near(copy.dash_follow_left, 0.2, 0.0001, "janela do dash vai e volta")
	check(copy.technique_bonus, "bônus de técnica vai e volta")


func test_room_restart_clears_combo_state() -> void:
	var sim := _sim("brasa")
	sim.open_counter()
	sim.dash_follow_left = 0.2
	sim.technique_bonus = true
	sim.reset_combat()
	check(not sim.counter_pending and sim.counter_left == 0.0, "reinício limpa o contra-golpe")
	check_eq(sim.dash_follow_left, 0.0, "reinício limpa a janela do dash")
	check(not sim.technique_bonus, "reinício limpa o bônus")


func test_without_affinity_the_legacy_chain_stays_in_force() -> void:
	var sim := CharacterSim.new()
	_cmd(sim, "attack")
	check_near(sim.basic_lock, GameConst.BASIC_INTERVAL, DT * 0.5, "sem afinidade, o básico antigo")
	check_eq(sim.attack_kind, "", "sem combo não há tipo de golpe")
