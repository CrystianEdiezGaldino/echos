extends TestCase
## Grupo no servidor: lista inicial congelada, reserva de 90 s, líder, reinício por maioria e bloqueio do chefe.
## Tempo de simulação (step(1.0) por segundo), sem rede.

const ONE_SECOND := 1.0


func _roster_with(names: Array) -> PartyRoster:
	var party := PartyRoster.new()
	for player_id in names:
		party.admit(player_id, "Nome %s" % player_id)
	return party


func _advance(party: PartyRoster, seconds: float) -> Array[String]:
	var expired: Array[String] = []
	for i in int(seconds):
		expired.append_array(party.step(ONE_SECOND))
	return expired


func test_roster_drop_before_freeze_frees_the_seat() -> void:
	var party := _roster_with(["a", "b"])
	check_eq(party.on_disconnect("a"), "leave", "antes de congelar, queda libera a vaga")
	party.forget("a")
	check(not party.has_member("a"), "vaga liberada")


func test_roster_drop_after_freeze_reserves_the_seat() -> void:
	var party := _roster_with(["a", "b"])
	party.freeze()
	check_eq(party.on_disconnect("a"), "reserved", "depois de congelar, a vaga fica reservada")
	check(party.is_absent("a"), "ausente: não age nem conta")
	check(party.has_member("a"), "continua no grupo")
	check_eq(party.initial_count(), 2, "lista inicial preservada")


func test_roster_reserve_lasts_exactly_ninety_seconds() -> void:
	var party := _roster_with(["a", "b"])
	party.freeze()
	party.on_disconnect("a")
	check_eq(_advance(party, 89.0).size(), 0, "aos 89 s a vaga ainda está reservada")
	check(party.is_reserved("a"), "reservada em 89 s")
	var expired := _advance(party, 1.0)
	check_eq(expired, ["a"] as Array[String], "aos 90 s a reserva acaba")
	check(party.is_ended("a"), "reserva encerrada")


func test_roster_return_within_window_keeps_the_same_seat() -> void:
	var party := _roster_with(["a", "b"])
	party.freeze()
	party.on_disconnect("a")
	_advance(party, 60.0)
	check(party.on_reconnect("a"), "retorno aos 60 s é aceito")
	check(party.is_online("a"), "volta conectado")
	check_eq(party.initial_count(), 2, "sem substituto e sem nova vaga")


func test_roster_return_after_window_is_refused_and_no_substitute_joins() -> void:
	var party := _roster_with(["a", "b"])
	party.freeze()
	party.on_disconnect("a")
	_advance(party, 90.0)
	check(not party.on_reconnect("a"), "retorno após 90 s é recusado")
	check(not party.admit("c", "Substituto"), "nenhum substituto entra depois de congelar")
	check(not party.has_member("c"), "c não é membro")
	check_eq(party.describe()["members"][0]["state"], "ended", "a vaga aparece como encerrada")


func test_roster_leader_passes_to_oldest_connected_member() -> void:
	var party := _roster_with(["a", "b", "c"])
	party.freeze()
	check_eq(party.leader_id(), "a", "líder inicial: o primeiro a entrar")
	party.on_disconnect("a")
	check_eq(party.leader_id(), "b", "saída do líder promove o conectado mais antigo")
	party.on_disconnect("b")
	check_eq(party.leader_id(), "c", "nova saída do líder promove o próximo")


func test_roster_leader_does_not_flip_back_when_old_leader_returns() -> void:
	var party := _roster_with(["a", "b"])
	party.freeze()
	party.on_disconnect("a")
	_advance(party, 30.0)
	party.on_reconnect("a")
	check_eq(party.leader_id(), "b", "quem voltou não retoma a liderança sozinho")


func test_roster_majority_restart_is_absolute_over_the_initial_group() -> void:
	var party := _roster_with(["a", "b", "c", "d"])
	party.freeze()
	check(not party.vote_restart("a"), "um voto não basta")
	check(not party.vote_restart("b"), "dois de quatro não é maioria absoluta")
	check(party.vote_restart("c"), "três de quatro é maioria absoluta")
	check_eq(party.restart_votes(), 0, "votos zerados após aprovar")


func test_roster_absent_member_cannot_vote_restart() -> void:
	var party := _roster_with(["a", "b"])
	party.freeze()
	party.on_disconnect("b")
	check(not party.vote_restart("b"), "ausente não vota")
	check(party.vote_restart("a") == false, "um voto de dois não basta")


func test_roster_boss_blocks_replacement_and_expulsion() -> void:
	var party := _roster_with(["a", "b"])
	check(party.can_replace(), "antes do chefe, reposição possível (só fora do grupo congelado)")
	party.freeze()
	check(not party.can_replace(), "grupo congelado: sem reposição")
	party.set_boss_active(true)
	check(not party.expel("a", "b"), "chefe: expulsão recusada")
	check(party.has_member("b"), "b continua no grupo")


func test_roster_only_leader_expels_and_only_outside_boss() -> void:
	var party := _roster_with(["a", "b", "c"])
	party.freeze()
	check(not party.expel("b", "c"), "quem não é líder não expulsa")
	check(party.expel("a", "c"), "líder expulsa fora do chefe")
	check(not party.has_member("c"), "c saiu do grupo")
	check_eq(party.initial_count(), 3, "a lista inicial não muda com a expulsão")


func test_roster_describe_reports_leader_and_states() -> void:
	var party := _roster_with(["a", "b"])
	party.freeze()
	party.on_disconnect("b")
	var view := party.describe()
	check_eq(view["leader"], "a", "líder na visão")
	check_eq(view["initial_count"], 2, "contagem inicial na visão")
	check_eq(view["members"][1]["state"], "reserved", "estado reservado na visão")
	check_eq(view["members"][0]["state"], "connected", "estado conectado na visão")
