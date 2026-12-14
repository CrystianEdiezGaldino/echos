extends TestCase
## Dedupe de eventos repetidos por id e por janela de tempo / tick.


func test_id_so_passa_uma_vez() -> void:
	var d := EventDedupe.new()
	check(d.accept_id("warn:1"), "primeira vez passa")
	check(not d.accept_id("warn:1"), "repetido é barrado")
	check(d.accept_id("warn:2"), "outro id passa")


func test_janela_de_tempo() -> void:
	var d := EventDedupe.new()
	check(d.accept("eco", 10.0, 0.5), "primeiro")
	check(not d.accept("eco", 10.3, 0.5), "dentro da janela")
	check(d.accept("eco", 10.6, 0.5), "depois da janela")
	check(not d.accept("eco", 10.8, 0.5), "a janela renova a partir do último aceito")


func test_chaves_independentes() -> void:
	var d := EventDedupe.new()
	check(d.accept("a", 1.0, 1.0), "a")
	check(d.accept("b", 1.0, 1.0), "b não é afetado por a")


func test_tick_so_avanca() -> void:
	var d := EventDedupe.new()
	check(d.accept_tick("echo", 100), "tick novo")
	check(not d.accept_tick("echo", 100), "mesmo tick")
	check(not d.accept_tick("echo", 99), "tick antigo")
	check(d.accept_tick("echo", 101), "tick maior")


func test_ids_tem_limite_de_memoria() -> void:
	var d := EventDedupe.new()
	for i in EventDedupe.MAX_IDS + 50:
		d.accept_id("id:%d" % i)
	check(d.id_count() <= EventDedupe.MAX_IDS, "não cresce sem limite")
	check(not d.accept_id("id:%d" % (EventDedupe.MAX_IDS + 49)), "os mais recentes continuam lembrados")


func test_esquecer_id_permite_novo_disparo() -> void:
	var d := EventDedupe.new()
	d.accept_id("x")
	d.forget_id("x")
	check(d.accept_id("x"), "depois de esquecer passa de novo")
