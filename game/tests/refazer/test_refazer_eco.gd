extends TestCase
## Refazer com o eco (mudança 23): só depois dos créditos e de sala resolvida; conta V e E; meta por sala vinda de dados.


func test_nao_comeca_sem_sala_resolvida_ou_sem_creditos() -> void:
	var r := RefazerEco.new("treino", 2)
	check(not r.start(false, true), "sala não resolvida")
	check(not r.start(true, false), "créditos não vistos")
	check(not r.is_running(), "nada começou")


func test_conta_so_eco_e_interacao() -> void:
	var r := RefazerEco.new("treino", 3)
	r.start(true, true)
	r.register(RefazerEco.KIND_ECHO)
	r.register(RefazerEco.KIND_INTERACT)
	check_eq(r.register("movimento"), 2, "movimento não conta")
	check_eq(r.steps(), 2, "dois passos")


func test_fora_de_tentativa_nada_conta() -> void:
	var r := RefazerEco.new("treino", 3)
	check_eq(r.register(RefazerEco.KIND_ECHO), 0, "antes de começar")
	r.start(true, true)
	r.register(RefazerEco.KIND_ECHO)
	r.finish()
	check_eq(r.register(RefazerEco.KIND_ECHO), 1, "depois de terminar não conta")


func test_meta_inclusiva_e_resultado() -> void:
	var r := RefazerEco.new("treino", 2)
	r.start(true, true)
	r.register(RefazerEco.KIND_ECHO)
	r.register(RefazerEco.KIND_INTERACT)
	check(r.within_goal(), "igual à meta conta como dentro")
	var res := r.finish()
	check(bool(res["within_goal"]), "resultado dentro da meta")
	check_eq(int(res["steps"]), 2, "passos no resultado")


func test_acima_da_meta_fica_fora() -> void:
	var r := RefazerEco.new("treino", 1)
	r.start(true, true)
	r.register(RefazerEco.KIND_ECHO)
	r.register(RefazerEco.KIND_ECHO)
	check(not r.within_goal(), "dois passos com meta um")
	check(not bool(r.finish()["within_goal"]), "resultado fora da meta")


func test_meta_da_sala_treino_vem_do_arquivo() -> void:
	check_eq(RefazerEco.load_goal("treino"), 2, "treino com meta dois")


func test_sala_sem_meta_devolve_ausente() -> void:
	check_eq(RefazerEco.load_goal("nao_existe"), RefazerEco.GOAL_MISSING, "sala desconhecida")


func test_meta_do_arquivo_invalida_devolve_ausente() -> void:
	check_eq(RefazerEco.load_goal("treino", "res://shared/data/refazer/inexistente.json"), RefazerEco.GOAL_MISSING,
		"arquivo ausente")
