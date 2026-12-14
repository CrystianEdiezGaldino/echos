extends TestCase
## Formação do grupo local (P1): 1 a 4 participantes, confirmação de 20 s, oferta aos 45 s.

const ONE_SECOND := 1.0


func _group_with_three() -> LocalGroup:
	var group := LocalGroup.new()
	check(group.add_member("a", "Ari", true, true), "entra Ari com M02 e M03")
	check(group.add_member("b", "Bia", true, false), "entra Bia sem M03")
	check(group.add_member("c", "Caio", false, false), "entra Caio sem M02 nem M03")
	return group


func _run_seconds(group: LocalGroup, seconds: float) -> Array[String]:
	var events: Array[String] = []
	for i in int(seconds):
		events.append_array(group.step(ONE_SECOND))
	return events


func test_group_accepts_up_to_four_and_refuses_the_fifth() -> void:
	var group := LocalGroup.new()
	for i in GameConst.LOCAL_GROUP_MAX:
		check(group.add_member("p%d" % i, "J%d" % i, true, true), "participante %d entra" % i)
	check(not group.add_member("extra", "Extra", true, true), "quinto participante recusado")
	check_eq(group.size(), GameConst.LOCAL_GROUP_MAX, "grupo com quatro")


func test_group_reports_who_still_needs_m02_or_m03() -> void:
	var group := _group_with_three()
	var missing := group.missing_requirements()
	check_eq(missing.size(), 2, "Bia e Caio precisam de algo; Ari não")
	check_eq(missing[0]["id"], "b", "Bia aparece")
	check_eq(missing[0]["missing"], ["M03"] as Array[String], "Bia falta M03")
	check_eq(missing[1]["missing"], ["M02", "M03"] as Array[String], "Caio falta os dois")


func test_group_requires_at_least_one_member_to_start() -> void:
	var group := LocalGroup.new()
	check(not group.request_start(), "sem participantes não inicia")


func test_group_cancel_returns_to_preparation_without_consuming_entry() -> void:
	var group := _group_with_three()
	check(group.request_start(), "pedido de início abre a confirmação")
	check_eq(group.state, LocalGroup.STATE_CONFIRMING, "estado: confirmando")
	check(group.cancel(), "cancelamento aceito")
	check_eq(group.state, LocalGroup.STATE_PREPARING, "volta à preparação")
	check_eq(group.size(), 3, "participantes mantidos")
	check(not group.confirm(), "sem confirmação ativa não consome entrada")


func test_group_confirmation_times_out_after_twenty_seconds_back_to_preparation() -> void:
	var group := _group_with_three()
	group.request_start()
	var events := _run_seconds(group, 19.0)
	check(not events.has("confirm_timeout"), "aos 19 s ainda confirmando")
	check_eq(group.state, LocalGroup.STATE_CONFIRMING, "ainda confirmando aos 19 s")
	events = _run_seconds(group, 1.0)
	check(events.has("confirm_timeout"), "aos 20 s a confirmação expira")
	check_eq(group.state, LocalGroup.STATE_PREPARING, "expirada: volta à preparação sem consumir entrada")


func test_group_confirm_starts_the_run() -> void:
	var group := _group_with_three()
	group.request_start()
	check(group.confirm(), "confirmado dentro do prazo")
	check_eq(group.state, LocalGroup.STATE_STARTED, "grupo iniciado")
	check(not group.add_member("d", "Dani", true, true), "iniciado: não aceita mais entrada")


func test_group_offers_start_once_at_forty_five_seconds() -> void:
	var group := _group_with_three()
	var events := _run_seconds(group, 44.0)
	check(not events.has("offer_start"), "aos 44 s ainda não oferece")
	events = _run_seconds(group, 1.0)
	check_eq(events, ["offer_start"] as Array[String], "aos 45 s oferece iniciar com os presentes")
	check(group.offer_started(), "oferta marcada")
	check(_run_seconds(group, 10.0).is_empty(), "a oferta não se repete")


func test_group_wait_more_restarts_the_forty_five_second_window() -> void:
	var group := _group_with_three()
	_run_seconds(group, 45.0)
	group.wait_more()
	check(not group.offer_started(), "aguardar mais zera a oferta")
	var events := _run_seconds(group, 45.0)
	check_eq(events, ["offer_start"] as Array[String], "nova oferta após outros 45 s")
