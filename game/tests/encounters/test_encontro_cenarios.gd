extends TestCase
## Cenários de encontro: carregam, usam uma ilha com dados válidos, e a linha do tempo só cita encontros e
## eventos que existem no JSON da ilha (um evento sem gatilho nunca dispararia).

const SCENARIOS := {"encontro_cais": "cais", "encontro_templo": "templo", "encontro_ponte": "ponte",
	"encontro_costa": "costa", "encontro_falesias": "falesias", "encontro_forja": "forja"}


func _triggers_of(data: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for enc: Dictionary in data.get("encontros", []):
		out.append(str(enc["gatilho"]))
	return out


func _encounter_ids(data: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for enc: Dictionary in data.get("encontros", []):
		out.append(str(enc["id"]))
	return out


func test_cada_cenario_de_encontro_carrega_e_aponta_uma_ilha_valida() -> void:
	for name in SCENARIOS:
		var scenario := CenaCenario.named(name)
		check(scenario is EncontroCenario, "%s estende EncontroCenario" % name)
		var island: String = SCENARIOS[name]
		check_eq(scenario.island(), island, "%s usa a ilha %s" % [name, island])
		var data := EncounterData.load_island(island)
		check_eq(EncounterData.validate(data).size(), 0, "%s: dados da ilha válidos" % name)


func test_linha_do_tempo_so_cita_o_que_existe() -> void:
	for name in SCENARIOS:
		var scenario := CenaCenario.named(name) as EncontroCenario
		var data := EncounterData.load_island(SCENARIOS[name])
		var triggers := _triggers_of(data)
		var ids := _encounter_ids(data)
		var timeline := scenario.timeline()
		for at in timeline:
			var action := str(timeline[at])
			if action.begins_with("evento:"):
				check(triggers.has(action), "%s: %s sem gatilho na ilha" % [name, action])
			elif action.begins_with("acalmar:"):
				check(ids.has(action.substr(8)), "%s: %s não é encontro da ilha" % [name, action])
			else:
				check(false, "%s: ação desconhecida '%s'" % [name, action])


func test_cada_encontro_com_gatilho_evento_e_disparado_por_algum_cenario() -> void:
	for name in SCENARIOS:
		var scenario := CenaCenario.named(name) as EncontroCenario
		var fired: Array[String] = []
		for at in scenario.timeline():
			var action := str(scenario.timeline()[at])
			if action.begins_with("evento:"):
				fired.append(action)
		var data := EncounterData.load_island(SCENARIOS[name])
		for trigger in _triggers_of(data):
			if trigger.begins_with("evento:"):
				check(fired.has(trigger), "%s: %s é disparado na demonstração" % [name, trigger])
