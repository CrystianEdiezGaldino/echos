extends TestCase
## T07: sino de 2 s concluído antes do limite vence; no limite ou depois perde.

const H := preload("res://tests/expedition/exp_helpers.gd")


func _state(duration: float) -> ObjectiveState:
	var s := ObjectiveState.new({"expedition_time": duration})
	s.start_expedition()
	s.free_guardian()
	s.step(0.0, {}, [])
	return s


## Corre `idle` passos sem interagir e depois segura E por 2 s. Devolve os eventos bell_result.
func _ring(duration: float, dt: float, idle_steps: int) -> Array[Dictionary]:
	var s := _state(duration)
	var results: Array[Dictionary] = []
	for i in idle_steps:
		results.append_array(H.of_type(s.step(dt, {}, []), "bell_result"))
	var hold_steps := int(round(GameConst.BELL_INTERACT_TIME / dt))
	# segura além do necessário para provar que o resultado sai uma única vez
	for i in hold_steps + 20:
		results.append_array(H.of_type(s.step(dt, {}, [], {"bell_holds": ["p1"]}), "bell_result"))
	return results


func test_t07_um_passo_antes_vence() -> void:
	# limite 10 s, dt 0,25: ocioso 31 passos (7,75 s) + 8 passos = 9,75 s < 10
	var r := _ring(10.0, 0.25, 31)
	check_eq(r.size(), 1, "um resultado")
	check(r.size() == 1 and r[0]["won"], "venceu")


func test_t07_exatamente_no_limite_perde() -> void:
	var r := _ring(10.0, 0.25, 32)  # 8,0 + 2,0 = 10,0
	check_eq(r.size(), 1, "um resultado")
	check(r.size() == 1 and not r[0]["won"], "perdeu no limite")


func test_t07_um_passo_depois_perde() -> void:
	var r := _ring(10.0, 0.25, 33)  # 8,25 + 2,0 = 10,25
	check_eq(r.size(), 1, "um resultado")
	check(r.size() == 1 and not r[0]["won"], "perdeu depois")


func test_t07_a_30hz_fronteira_de_um_passo() -> void:
	# 5 s = 150 passos; conclusão em idle+60 passos: vence se < 150
	var win := _ring(5.0, H.DT, 89)
	var edge := _ring(5.0, H.DT, 90)
	var late := _ring(5.0, H.DT, 91)
	check(win.size() == 1 and win[0]["won"], "89+60=149 vence")
	check(edge.size() == 1 and not edge[0]["won"], "90+60=150 perde")
	check(late.size() == 1 and not late[0]["won"], "91+60 perde")


func test_vitoria_conclui_expedicao_e_para_relogio() -> void:
	var s := _state(10.0)
	var done := 0
	for i in 8:
		done += H.count_type(s.step(0.25, {}, [], {"bell_holds": ["p1"]}), "expedition_completed")
	check_eq(done, 1, "concluída")
	check_eq(s.phase_name(), "completed", "fase")
	var left := s.time_left()
	s.step(1.0, {}, [])
	check_eq(s.time_left(), left, "relógio parado")


func test_derrota_marca_expedicao_falha() -> void:
	var s := _state(2.0)
	for i in 8:
		s.step(0.25, {}, [])
	check_eq(s.phase_name(), "failed", "fase falhou")


func test_sino_desabilitado_ate_libertar_o_cervo() -> void:
	var s := ObjectiveState.new({"expedition_time": 60.0})
	s.start_expedition()
	var results := 0
	for i in 20:
		results += H.count_type(s.step(0.25, {}, [], {"bell_holds": ["p1"]}), "bell_result")
	check_eq(results, 0, "sem Cervo não toca")
	check(not s.bell.rung, "não tocou")
	s.free_guardian()
	var ev := s.step(0.25, {}, [])
	check_eq(H.count_type(ev, "bell_state_changed"), 1, "habilitado")
	for i in 8:
		results += H.count_type(s.step(0.25, {}, [], {"bell_holds": ["p1"]}), "bell_result")
	check_eq(results, 1, "agora toca")


func test_soltar_o_sino_cancela_e_zera() -> void:
	var s := _state(60.0)
	for i in 4:
		s.step(0.25, {}, [], {"bell_holds": ["p1"]})
	var ev := s.step(0.25, {}, [])
	var cancelled := H.of_type(ev, "interact_progress")
	check_eq(cancelled.size(), 1, "cancelamento")
	check(cancelled.size() == 1 and cancelled[0]["progress"] == -1.0, "progress -1")
	check_eq(s.bell.progress, 0.0, "zerado")
