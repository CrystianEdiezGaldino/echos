extends TestCase
## Válvulas da Garça de Cinza. Abertura solo com eco a 6 m por 2 s.

const DT := 0.05


func _valve() -> AiValve:
	return AiValve.new("valvula_1", Vector3.ZERO, 6.0, 2.0)


func _press_steps(valve: AiValve, pressers: Array, steps: int) -> Array[Dictionary]:
	var all: Array[Dictionary] = []
	for i in steps:
		all.append_array(valve.step(DT, pressers, float(i + 1) * DT))
	return all


func test_echo_at_six_metres_for_two_seconds_opens_valve() -> void:
	var valve := _valve()
	var echo := [Vector3(6.0, 0.0, 0.0)]
	var early := _press_steps(valve, echo, 39)
	check(not valve.open, "ainda fechada em 1,95 s")
	check(early.is_empty(), "sem evento antes de 2 s")
	var late := _press_steps(valve, echo, 2)
	check(valve.open, "aberta depois de 2 s")
	check_eq(AiTestUtil.of_type(late, "valve_opened").size(), 1, "evento de abertura uma vez")


func test_echo_beyond_six_metres_never_opens_valve() -> void:
	var valve := _valve()
	var events := _press_steps(valve, [Vector3(6.5, 0.0, 0.0)], 200)
	check(not valve.open, "fora de 6 m não abre")
	check(events.is_empty(), "sem evento")


func test_leaving_range_resets_the_hold() -> void:
	var valve := _valve()
	_press_steps(valve, [Vector3(1.0, 0.0, 0.0)], 30)  # 1,5 s
	_press_steps(valve, [], 2)                          # sai da faixa
	_press_steps(valve, [Vector3(1.0, 0.0, 0.0)], 30)  # mais 1,5 s
	check(not valve.open, "a contagem recomeça ao sair da faixa")
	_press_steps(valve, [Vector3(1.0, 0.0, 0.0)], 12)
	check(valve.open, "abre ao completar 2 s seguidos")


func test_open_valve_stays_open() -> void:
	var valve := _valve()
	_press_steps(valve, [Vector3(0.0, 0.0, 0.0)], 40)
	check(valve.open, "aberta")
	_press_steps(valve, [], 100)
	check(valve.open, "continua aberta sem pressão")


func test_set_needs_both_valves_open() -> void:
	var set := AiValveSet.new([Vector3(-8, 0, 0), Vector3(8, 0, 0)], 6.0, 2.0)
	for i in 40:
		set.step(DT, [Vector3(-8, 0, -6)], float(i) * DT)
	check(not set.all_open(), "uma válvula não basta")
	for i in 40:
		set.step(DT, [Vector3(8, 0, -6)], float(i) * DT)
	check(set.all_open(), "duas válvulas abertas")
