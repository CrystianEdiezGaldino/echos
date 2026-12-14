extends TestCase
## Relógio de 12 min no servidor e avisos únicos.

const H := preload("res://tests/expedition/exp_helpers.gd")


func _warnings(dt: float, total: float) -> Array:
	var clock := ObjectiveClock.new(GameConst.EXPEDITION_TIME)
	clock.start()
	var out: Array = []
	var t := 0.0
	while t < total:
		for e in clock.step(dt):
			if e["type"] == "expedition_timer_warning":
				out.append(e["seconds_left"])
		t += dt
	return out


func test_duracao_padrao_12_min() -> void:
	check_eq(ObjectiveClock.new().time_left(), 720.0, "12 minutos")


func test_avisos_uma_unica_vez_dt_inteiro() -> void:
	check_eq(_warnings(1.0, 800.0), [300.0, 120.0, 30.0], "avisos 300/120/30 sem repetir")


func test_avisos_uma_unica_vez_dt_de_simulacao() -> void:
	check_eq(_warnings(H.DT, 725.0), [300.0, 120.0, 30.0], "avisos a 30 Hz")


func test_aviso_pulado_por_dt_grande_sai_todos_no_mesmo_passo() -> void:
	var clock := ObjectiveClock.new(GameConst.EXPEDITION_TIME)
	clock.start()
	var ev := clock.step(700.0)
	check_eq(H.count_type(ev, "expedition_timer_warning"), 3, "três avisos")
	check_eq(H.count_type(clock.step(1.0), "expedition_timer_warning"), 0, "sem repetir")


func test_expira_uma_vez_e_para() -> void:
	var clock := ObjectiveClock.new(5.0)
	clock.start()
	var expired := 0
	for i in 40:
		expired += H.count_type(clock.step(0.5), "expedition_expired")
	check_eq(expired, 1, "expirou uma vez")
	check_eq(clock.time_left(), 0.0, "zero")
	check(not clock.running, "parado")


func test_nao_corre_antes_de_iniciar() -> void:
	var clock := ObjectiveClock.new(10.0)
	clock.step(5.0)
	check_eq(clock.time_left(), 10.0, "não avança sem start")


func test_relogio_so_inicia_pelo_estado() -> void:
	var s := ObjectiveState.new()
	s.step(10.0, {}, [])
	check_eq(s.time_left(), 720.0, "lobby não corre")
	s.start_expedition()
	var ev := s.step(1.0, {}, [])
	check_eq(H.count_type(ev, "expedition_started"), 1, "evento de início")
	check_near(s.time_left(), 719.0, 0.001, "correndo")
