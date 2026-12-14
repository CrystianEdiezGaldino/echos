extends TestCase
## A cena de teste (tests/cenas) acha e instancia cada cenário pelo nome, e um nome desconhecido não derruba
## o jogo: vira o cenário vazio. Sem abrir janela nem servidor.

const SCENARIOS := ["treino", "templo", "dialogo", "ponte", "sino", "ato1_campanha", "ato1_sequencia"]


func test_every_scenario_file_loads_as_a_cena_cenario() -> void:
	for name in SCENARIOS:
		var scenario := CenaCenario.named(name)
		check(scenario != null, "cenário %s carrega" % name)
		check(scenario is CenaCenario, "cenário %s estende CenaCenario" % name)


func test_unknown_scenario_name_gives_the_empty_base_scenario() -> void:
	var scenario := CenaCenario.named("nao_existe")
	check(scenario != null, "nome desconhecido devolve um cenário")
	check_eq(scenario.get_script(), CenaCenario, "nome desconhecido devolve a base vazia")
