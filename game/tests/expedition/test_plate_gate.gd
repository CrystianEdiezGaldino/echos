extends TestCase
## T02 (trava), eco autorizado x não autorizado, falha de treino.

const H := preload("res://tests/expedition/exp_helpers.gd")


func _room(training: bool = false, accepts_echo: bool = true) -> ObjectiveRoom:
	return ObjectiveRoom.create_proof_room("sala", training, Vector3.ZERO, Vector3.RIGHT, accepts_echo)


func test_layout_respeita_distancias() -> void:
	var r := _room()
	check_near(r.plate.center.distance_to(r.gate.position), GameConst.GATE_DISTANCE, 0.001, "placa-grade 12 m")
	check(r.is_valid(), "sala válida (<= 14 m)")
	check_eq(r.plate.size, 2.0, "placa de 2 m")


func test_pessoa_na_placa_abre_a_grade() -> void:
	var r := _room()
	var ev := r.step({"p1": r.plate.center}, [])
	check(r.gate.open, "grade abre com contato de pessoa")
	check_eq(H.count_type(ev, "plate_contact_changed"), 1, "um evento de contato")
	check_eq(H.count_type(ev, "gate_state_changed"), 1, "um evento de grade")
	ev = r.step({"p1": r.plate.center}, [])
	check(ev.is_empty(), "sem mudança, sem eventos")


func test_t02_eco_sustenta_e_travessia_trava_para_todos() -> void:
	var r := _room()
	var runner := r.plate.center
	var steps_to_gate := int(ceil(GameConst.GATE_DISTANCE / GameConst.MOVE_SPEED / H.DT)) + 2
	var locked_at := -1
	var all_events: Array[Dictionary] = []
	# 4 s na placa (a pessoa sustenta e grava o eco)
	for i in GameConst.ECHO_BUFFER_STEPS:
		all_events.append_array(r.step({"p1": r.plate.center}, []))
	check(r.gate.open and not r.gate.locked, "aberta mas sem trava antes da travessia")
	# V: eco repete 4 s sobre a placa enquanto a pessoa corre até a grade
	for i in GameConst.ECHO_BUFFER_STEPS:
		runner += Vector3.RIGHT * GameConst.MOVE_SPEED * H.DT
		var ev := r.step({"p1": runner}, H.echo_on(r.plate.center))
		all_events.append_array(ev)
		if locked_at < 0 and r.gate.locked:
			locked_at = i
	check(locked_at >= 0 and locked_at <= steps_to_gate, "travou na travessia (passo %d)" % locked_at)
	# eco acaba: a grade segue aberta e travada para todos
	for i in 10:
		all_events.append_array(r.step({"p1": runner, "p2": r.start_position}, []))
	check(r.gate.open and r.gate.locked, "trava mantém aberta após o eco acabar")
	var locks := H.of_type(all_events, "gate_state_changed").filter(func(e: Dictionary) -> bool: return e["locked"])
	check_eq(locks.size(), 1, "uma única trava")
	check_eq(H.count_type(all_events, "training_failed"), 0, "sem falha de treino")


func test_eco_autorizado_abre_placa_com_espiral() -> void:
	var r := _room()
	r.step({}, H.echo_on(r.plate.center, true))
	check(r.gate.open, "eco autorizado abre")


func test_eco_nao_autorizado_nao_abre() -> void:
	var r := _room()
	r.step({}, H.echo_on(r.plate.center, false))
	check(not r.gate.open, "eco sem autorização não abre")


func test_placa_sem_espiral_ignora_eco_mas_aceita_pessoa() -> void:
	var r := _room(false, false)
	r.step({}, H.echo_on(r.plate.center, true))
	check(not r.gate.open, "placa sem espiral não aceita eco")
	r.step({"p1": r.plate.center}, [])
	check(r.gate.open, "pessoa abre mesmo sem espiral")


func test_grade_fechada_nao_trava_nem_conta_travessia() -> void:
	var r := _room()
	r.step({"p1": r.gate.position - Vector3.RIGHT * 1.0}, [])
	var ev := r.step({"p1": r.gate.position + Vector3.RIGHT * 1.0}, [])
	check(not r.gate.locked, "fechada não trava")
	check_eq(H.count_type(ev, "gate_state_changed"), 0, "sem evento")


func test_travessia_fora_da_largura_nao_conta() -> void:
	var r := _room()
	r.step({"p1": r.plate.center}, [])
	var wide := GameConst.GATE_HALF_WIDTH + 1.0
	r.step({"p1": r.gate.position + Vector3(-0.5, 0, wide)}, [])
	r.step({"p1": r.gate.position + Vector3(0.5, 0, wide)}, [])
	check(not r.gate.locked, "fora da largura não trava")


func test_treino_falha_devolve_a_borda_e_repoe_cargas() -> void:
	var r := _room(true)
	r.step({"p1": r.plate.center}, [])
	var ev := r.step({"p1": r.plate.center + Vector3(0, 0, 4)}, [])
	check(not r.gate.open, "grade fecha")
	check_eq(H.count_type(ev, "echo_charges_restore"), 1, "repor cargas ao fechar")
	var failed := H.of_type(ev, "training_failed")
	check_eq(failed.size(), 1, "falha de treino")
	if failed.size() == 1:
		check_eq(failed[0]["return_position"], r.start_position, "volta à borda")
		check_eq(failed[0]["reason"], "gate_closed", "motivo")


func test_treino_sucesso_nao_repoe_cargas() -> void:
	var r := _room(true)
	r.step({"p1": r.plate.center}, [])
	r.step({"p1": r.gate.position - Vector3.RIGHT * 0.5}, H.echo_on(r.plate.center))
	var ev := r.step({"p1": r.gate.position + Vector3.RIGHT * 0.5}, H.echo_on(r.plate.center))
	check(r.gate.locked, "travou")
	ev.append_array(r.step({"p1": r.gate.position + Vector3.RIGHT * 3.0}, []))
	check_eq(H.count_type(ev, "training_failed"), 0, "sem falha")
	check_eq(H.count_type(ev, "echo_charges_restore"), 0, "sem repor")


func test_sala_normal_fechando_nao_dispara_regras_de_treino() -> void:
	var r := _room(false)
	r.step({"p1": r.plate.center}, [])
	var ev := r.step({}, [])
	check(not r.gate.open, "fecha")
	check_eq(H.count_type(ev, "training_failed"), 0, "nada de treino")
	check_eq(H.count_type(ev, "echo_charges_restore"), 0, "nada de recarga")


func test_blocks_da_grade() -> void:
	var r := _room()
	var a := r.gate.position - Vector3.RIGHT
	var b := r.gate.position + Vector3.RIGHT
	check(r.gate.blocks(a, b), "fechada bloqueia")
	r.step({"p1": r.plate.center}, [])
	check(not r.gate.blocks(a, b), "aberta não bloqueia")
