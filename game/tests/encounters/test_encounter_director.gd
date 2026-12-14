extends TestCase
## Diretor de encontros: gatilhos, dependência entre encontros, acalmar e concluir, aliados que curam.

const DT := GameConst.SIM_DT
const FAR := Vector3(0, 0, -40)


func _players_far() -> Array:
	return [{"id": "jogador", "pos": FAR, "alive": true}]


func _director(island: String) -> EncounterDirector:
	return EncounterDirector.new(EncounterData.load_island(island), Vector3.ZERO)


func _calm_all(d: EncounterDirector, encounter_id: String) -> void:
	for entry in d.entries():
		if entry["encounter_id"] == encounter_id:
			(entry["enemy"] as Variant).take_damage(100000)


func test_so_o_encontro_de_inicio_monta_no_comeco() -> void:
	var d := _director("templo")
	var ev := d.start()
	check_eq(ev.size(), 1, "um encontro de início")
	check_eq(ev[0]["encounter_id"], "agua_do_canal", "o do canal")
	check_eq(d.entries().size(), 1, "só um inimigo montado")
	check_eq(d.status_of("musgo_do_altar"), "espera", "musgo espera o altar")


func test_evento_monta_o_encontro_do_evento() -> void:
	var d := _director("templo")
	d.start()
	var ev := d.fire("altar_2")
	check_eq(ev[0]["encounter_id"], "musgo_do_altar", "o do altar 2")
	check_eq(d.status_of("musgo_do_altar"), "ativo", "ativo")


func test_encontro_depende_do_anterior_concluido() -> void:
	var d := _director("falesias")
	d.start()
	check_eq(d.status_of("topo_e_sineiro"), "espera", "topo espera as passarelas")
	_calm_all(d, "vigias_das_passarelas")
	var ev := d.step(DT, _players_far())
	check_eq(AiTestUtil.of_type(ev, "encounter_cleared").size(), 1, "passarelas concluídas")
	check_eq(d.status_of("topo_e_sineiro"), "ativo", "topo começa quando as passarelas acabam")


func test_acalmar_todos_conclui_o_encontro() -> void:
	var d := _director("cais")
	d.fire("cais_grade")
	check_eq(d.status_of("siris_da_grade"), "ativo", "siris em cena")
	var before := d.step(DT, _players_far())
	check_eq(AiTestUtil.of_type(before, "encounter_cleared").size(), 0, "ainda não")
	_calm_all(d, "siris_da_grade")
	var ev := d.step(DT, _players_far())
	check_eq(AiTestUtil.of_type(ev, "encounter_cleared").size(), 1, "concluído quando todos acalmam")
	check(d.is_complete(), "ilha completa depois do único encontro")


func test_inimigo_acalmado_nao_anda_mais() -> void:
	var d := _director("cais")
	d.fire("cais_grade")
	var first: Variant = d.entries()[0]["enemy"]
	first.take_damage(100000)
	var pos_before: Vector3 = first.position
	for i in 30:
		d.step(DT, [{"id": "jogador", "pos": Vector3(0, 0, 2), "alive": true}])
	check(first.position.distance_to(pos_before) < 0.0001, "acalmado fica parado")


func test_musgo_cura_o_aliado_ferido_do_canal() -> void:
	var d := _director("templo")
	d.start()
	d.fire("altar_2")
	var agua: Variant = d.entries()[0]["enemy"]
	agua.take_damage(20)
	var healed := 0
	for i in int(3.0 / DT):
		healed += AiTestUtil.of_type(d.step(DT, _players_far()), "heal").size()
	check(healed >= 1, "o Musgo Vivo cura a Água-viva ferida")
	check(agua.hp > agua.hp_max - 20, "a cura chegou ao aliado")


func test_mesma_semente_mesmo_resultado() -> void:
	var a := _director("costa")
	var b := _director("costa")
	a.start()
	b.start()
	a.fire("ultima_area")
	b.fire("ultima_area")
	var players := [{"id": "jogador", "pos": Vector3(0, 0, 1), "alive": true}]
	for i in 200:
		a.step(DT, players)
		b.step(DT, players)
	var ea := a.entries()
	var eb := b.entries()
	check_eq(ea.size(), eb.size(), "mesmo número de inimigos")
	for i in ea.size():
		check(ea[i]["enemy"].position.distance_to(eb[i]["enemy"].position) < 0.0001, "posição igual em %d" % i)
