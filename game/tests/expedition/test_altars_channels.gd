extends TestCase
## T04 (altar simultâneo) e T13 (canais iguais para qualquer escola).

const H := preload("res://tests/expedition/exp_helpers.gd")


func _state() -> ObjectiveState:
	var s := ObjectiveState.new()
	s.start_expedition()
	s.step(0.0, {}, [])
	return s


func test_t04_mesmo_altar_simultaneo_um_incremento() -> void:
	var s := _state()
	var ev := s.step(H.DT, {}, [], {"altar_activations": [
		{"person_id": "p1", "altar_id": "altar_1"}, {"person_id": "p2", "altar_id": "altar_1"}]})
	check_eq(H.count_type(ev, "altar_state_changed"), 1, "um evento")
	check_eq(s.altars.lit_count(), 1, "um incremento")
	ev = s.step(H.DT, {}, [], {"altar_activations": [{"person_id": "p1", "altar_id": "altar_1"}]})
	check_eq(H.count_type(ev, "altar_state_changed"), 0, "idempotente em passos seguintes")
	check_eq(s.altars.lit_count(), 1, "continua 1")


func test_altares_em_qualquer_ordem_completam_uma_vez() -> void:
	var s := _state()
	var total := 0
	for id in ["altar_3", "altar_1", "altar_2", "altar_2"]:
		var ev := s.step(H.DT, {}, [], {"altar_activations": [{"person_id": "p1", "altar_id": id}]})
		total += H.count_type(ev, "altars_complete")
	check_eq(s.altars.lit_count(), 3, "três acesos")
	check_eq(total, 1, "completo uma vez")


func test_altar_desconhecido_e_ignorado() -> void:
	var a := ObjectiveAltars.new(["a"] as Array[String])
	check(a.activate([{"person_id": "p", "altar_id": "zzz"}]).is_empty(), "ignorado")


func _steps_to_rotate(school: String) -> int:
	var ch := ObjectiveChannels.new(["c1"] as Array[String])
	var n := 0
	while ch.rotated_count() == 0 and n < 1000:
		ch.step(H.DT, [{"person_id": "p1", "channel_id": "c1", "school": school}])
		n += 1
	return n


func test_t13_mesmo_tempo_para_qualquer_escola() -> void:
	var base := _steps_to_rotate("chama")
	check(base > 1 and base < 1000, "gira")
	check_eq(_steps_to_rotate("mare"), base, "maré = mesmo tempo")
	check_eq(_steps_to_rotate("vento"), base, "vento = mesmo tempo")
	check_eq(base, int(round(GameConst.CHANNEL_ROTATE_TIME / H.DT)), "= CHANNEL_ROTATE_TIME")


func test_mare_so_ganha_animacao_especial() -> void:
	var ch := ObjectiveChannels.new(["c1", "c2"] as Array[String])
	var ev: Array[Dictionary] = []
	for i in 60:
		ev.append_array(ch.step(H.DT, [{"person_id": "p1", "channel_id": "c1", "school": "mare"},
			{"person_id": "p2", "channel_id": "c2", "school": "chama"}]))
	var by_id := {}
	for e in H.of_type(ev, "channel_state_changed"):
		by_id[e["channel_id"]] = e["special_animation"]
	check_eq(by_id, {"c1": true, "c2": false}, "animação especial só da Maré")


func test_soltar_o_canal_zera_o_progresso() -> void:
	var ch := ObjectiveChannels.new(["c1"] as Array[String])
	for i in 20:
		ch.step(H.DT, [{"person_id": "p1", "channel_id": "c1", "school": "x"}])
	ch.step(H.DT, [])
	check_eq(ch.progress["c1"], 0.0, "zerou")
	check_eq(ch.rotated_count(), 0, "não girou")
