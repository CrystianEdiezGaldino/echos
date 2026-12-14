extends TestCase
## Queda na expedição x falha de treino, snapshot de reconexão, eventos do estado agregado.

const H := preload("res://tests/expedition/exp_helpers.gd")


func _state() -> ObjectiveState:
	var s := ObjectiveState.new({"spawn_position": Vector3(0, 0, 9)})
	s.add_room(ObjectiveRoom.create_proof_room("treino", true, Vector3(100, 0, 0)))
	s.add_room(ObjectiveRoom.create_proof_room("ponte", false, Vector3(200, 0, 0)))
	return s


func test_queda_na_expedicao_custa_10_por_cento() -> void:
	var s := _state()
	s.start_expedition()
	s.set_safe_platform("p1", Vector3(5, 1, 5))
	var e := s.handle_fall("p1", 300, 300)
	check_eq(e["type"], "expedition_fall", "tipo")
	check_eq(e["hp_loss"], 30, "10% de 300")
	check_eq(e["hp_after"], 270, "PV restante")
	check_eq(e["return_position"], Vector3(5, 1, 5), "volta à plataforma segura")
	var ev := s.step(H.DT, {}, [])
	check_eq(H.count_type(ev, "expedition_fall"), 1, "evento sai uma vez pelo passo")


func test_queda_sem_plataforma_registrada_volta_ao_inicio() -> void:
	var s := _state()
	s.start_expedition()
	check_eq(s.handle_fall("p9", 300, 300)["return_position"], Vector3(0, 0, 9), "spawn")


func test_perda_minima_de_1_pv() -> void:
	check_eq(ObjectiveFall.expedition_hp_loss(5, 5), 1, "10% de 5 = 0,5 -> mínimo 1")
	check_eq(ObjectiveFall.expedition_hp_loss(100, 40), 4, "10% de 40")


func test_queda_nunca_mata() -> void:
	check_eq(ObjectiveFall.expedition_hp_loss(1, 300), 0, "com 1 PV fica com 1")
	check_eq(ObjectiveFall.expedition_hp_loss(10, 300), 9, "fica com 1 PV")


func test_queda_no_treino_nao_custa_pv_e_volta_a_borda() -> void:
	var s := _state()  # expedição não iniciada = treino
	var e := s.handle_fall("p1", 300, 300)
	check_eq(e["type"], "training_failed", "falha de treino")
	check_eq(e["hp_loss"], 0, "sem custo")
	check_eq(e["reason"], "fall", "motivo")
	check_eq(e["return_position"], (s.rooms["treino"] as ObjectiveRoom).start_position, "borda do treino")
	check(not e.has("hp_after"), "não é queda de expedição")


func test_contexto_explicito_prevalece() -> void:
	var s := _state()
	s.start_expedition()
	check_eq(s.handle_fall("p1", 300, 300, "training")["type"], "training_failed", "forçado treino")


func test_sala_invalida_e_rejeitada() -> void:
	var s := ObjectiveState.new()
	var r := ObjectiveRoom.create_proof_room("x", false)
	r.gate.position += Vector3.RIGHT * 5.0
	check(not r.is_valid(), "17 m é inválida")


func test_snapshot_json_restaura_estado_sem_repetir_avisos() -> void:
	var s := _state()
	var treino := s.rooms["treino"] as ObjectiveRoom
	s.start_expedition()
	s.step(H.DT, {"p1": treino.plate.center}, [])
	s.step(H.DT, {"p1": treino.gate.position - Vector3.RIGHT * 0.3}, H.echo_on(treino.plate.center))
	s.step(H.DT, {"p1": treino.gate.position + Vector3.RIGHT * 0.3}, H.echo_on(treino.plate.center), {
		"altar_activations": [{"person_id": "p1", "altar_id": "altar_2"}]})
	s.free_guardian()
	s.set_safe_platform("p1", Vector3(1, 2, 3))
	s.step(430.0, {}, [])  # passa pelo aviso de 300 s
	var json := JSON.stringify(s.snapshot())

	var r := _state()
	r.restore(JSON.parse_string(json))
	check_eq(r.phase_name(), "running", "fase")
	check(r.is_gate_locked((r.rooms["treino"] as ObjectiveRoom).gate.gate_id), "trava restaurada")
	check(r.is_gate_open((r.rooms["treino"] as ObjectiveRoom).gate.gate_id), "grade aberta")
	check_eq(r.altars.lit_count(), 1, "altar aceso")
	check(r.bell.enabled, "sino habilitado")
	check_near(r.time_left(), s.time_left(), 0.001, "tempo")
	check_eq(r.safe_platforms["p1"], Vector3(1, 2, 3), "plataforma segura")
	var ev := r.step(1.0, {}, [])
	check_eq(H.count_type(ev, "expedition_timer_warning"), 0, "aviso de 300 s não repete")
	ev = r.step(170.0, {}, [])
	check_eq(H.count_type(ev, "expedition_timer_warning"), 1, "avisa 120 s")


func test_describe_cobre_todos_os_objetivos() -> void:
	var s := _state()
	var ev := s.describe()
	check_eq(H.count_type(ev, "gate_state_changed"), 2, "uma grade por sala")
	check_eq(H.count_type(ev, "altar_state_changed"), 3, "três altares")
	check_eq(H.count_type(ev, "channel_state_changed"), 3, "três canais")
	check_eq(H.count_type(ev, "bell_state_changed"), 1, "sino")


func test_step_e_deterministico() -> void:
	var a := _state()
	var b := _state()
	var out_a: Array = []
	var out_b: Array = []
	for i in 200:
		var pos := Vector3(100 - 6 + i * 0.1, 0, 0)
		out_a.append_array(a.step(H.DT, {"p1": pos}, []))
		out_b.append_array(b.step(H.DT, {"p1": pos}, []))
	check_eq(out_a, out_b, "mesma entrada, mesma saída")
