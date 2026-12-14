extends TestCase
## Dados de encontro (shared/data/encounters): cada ilha com dados válidos, e a validação recusa erros.

const ISLANDS := ["cais", "templo", "ponte", "costa", "falesias", "forja"]


func _encounter(id: String, trigger: String, ficha: String) -> Dictionary:
	return {"id": id, "gatilho": trigger, "inimigos": [{"ficha": ficha, "pos": [0, 0, 0]}]}


func _island(encounters: Array) -> Dictionary:
	return {"ilha": "teste", "encontros": encounters}


func test_cada_ilha_com_encontros_tem_dados_validos() -> void:
	for island in ISLANDS:
		var data := EncounterData.load_island(island)
		check(not data.is_empty(), "%s carrega" % island)
		check_eq(EncounterData.validate(data).size(), 0, "%s válido" % island)
		var n := (data.get("encontros", []) as Array).size()
		check(n >= 1 and n <= EncounterData.MAX_ENCOUNTERS, "%s tem de 1 a 3 encontros (tem %d)" % [island, n])
		check_eq(str(data.get("ilha", "")), island, "%s: nome da ilha bate com o arquivo" % island)


func test_ficha_desconhecida_e_recusada() -> void:
	var errors := EncounterData.validate(_island([_encounter("a", "inicio", "dragao")]))
	check(errors.size() >= 1, "ficha inventada recusada")


func test_gatilho_invalido_e_recusado() -> void:
	check(EncounterData.validate(_island([_encounter("a", "agora", "enguia")])).size() >= 1, "gatilho sem prefixo")
	check(EncounterData.validate(_island([_encounter("a", "encontro:nao_existe", "enguia")])).size() >= 1,
		"encontro:<id> que não veio antes")


func test_id_repetido_e_recusado() -> void:
	var errors := EncounterData.validate(_island([_encounter("a", "inicio", "enguia"), _encounter("a", "inicio", "enguia")]))
	check(errors.size() >= 1, "id repetido")


func test_mais_de_tres_encontros_e_recusado() -> void:
	var many := []
	for i in 4:
		many.append(_encounter("e%d" % i, "inicio", "enguia"))
	check(EncounterData.validate(_island(many)).size() >= 1, "quatro encontros")


func test_encontro_sem_inimigos_ou_com_pos_errada_e_recusado() -> void:
	var sem := {"id": "x", "gatilho": "inicio", "inimigos": []}
	check(EncounterData.validate(_island([sem])).size() >= 1, "sem inimigos")
	var pos_ruim := {"id": "y", "gatilho": "inicio", "inimigos": [{"ficha": "enguia", "pos": [1, 2]}]}
	check(EncounterData.validate(_island([pos_ruim])).size() >= 1, "pos com dois números")


func test_siri_de_sal_e_ficha_aceita() -> void:
	check(EncounterData.known_fichas().has("siri_de_sal"), "siri de sal aceito")
	check(EncounterData.validate(_island([_encounter("a", "inicio", "siri_de_sal")])).is_empty(), "siri válido")
