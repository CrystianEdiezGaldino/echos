extends TestCase
## Ato I da campanha (regras puras, sem rede): M00 e M06, marcas de história, marca do personagem
## e o relógio do eclipse que volta à ponte sem encerrar a instância.

const F = preload("res://tests/missions/mission_fixtures.gd")


func test_m00_is_a_one_time_mission_with_no_prerequisite() -> void:
	var m00 := MissionCatalog.load_all().get_def("M00")
	check(m00 != null, "M00 está no catálogo")
	check(m00.prerequisites.is_empty(), "M00 não tem pré-requisito")
	check(not m00.repeatable, "M00 não repete")


func test_ringing_the_muted_bell_completes_m00() -> void:
	var run := F.run_with({"a": MissionProfile.new()})
	run.apply_event(F.ev(MissionIds.EV_BELL_MUTE, {"actor": "a"}))
	check(run.tracker("a").profile.is_completed("M00"), "sino mudo conclui M00")


func test_m01_is_not_gated_by_m00_until_the_prologue_is_wired() -> void:
	var run := F.run_with({"a": MissionProfile.new()})
	check_eq(run.tracker("a").state_of("M01"), "available", "M01 segue disponível para conta nova")


func test_m06_waits_for_m05_then_needs_light_and_anil() -> void:
	var p := F.profile_with(["M01", "M02", "M03", "M04", "M05"])
	var run := F.run_with({"a": p})
	check_eq(run.tracker("a").state_of("M06"), "available", "M06 liberada depois de M05")
	run.apply_event(F.ev(MissionIds.EV_LIGHT_LIT, {"actor": "a"}))
	check(not p.is_completed("M06"), "só o farol não conclui M06")
	run.apply_event(F.ev(MissionIds.EV_TALK_NPC, {"actor": "a", "npc": "anil"}))
	check(p.is_completed("M06"), "farol e Anil concluem M06")


func test_m06_is_not_available_before_m05() -> void:
	var run := F.run_with({"a": F.profile_with(["M01", "M02", "M03", "M04"])})
	check_eq(run.tracker("a").state_of("M06"), "locked", "M06 trancada sem M05")


func test_m06_unlocks_bancada_diario_and_viagem() -> void:
	var p := F.profile_with(["M01", "M02", "M03", "M04", "M05"])
	var run := F.run_with({"a": p})
	run.apply_event(F.ev(MissionIds.EV_LIGHT_LIT, {"actor": "a"}))
	var r := run.apply_event(F.ev(MissionIds.EV_TALK_NPC, {"actor": "a", "npc": "anil"}))
	var unlocks: Array = r["participants"]["a"]["unlocks"]
	check(unlocks.has(MissionIds.UNLOCK_BANCADA), "abre a bancada")
	check(unlocks.has(MissionIds.UNLOCK_DIARIO), "abre o diário")
	check(unlocks.has(MissionIds.UNLOCK_VIAGEM), "abre a viagem pelo mapa do farol")


func test_after_the_bell_only_campaign_events_still_count() -> void:
	var p := F.profile_with(["M01", "M02", "M03", "M04"])
	var run := F.run_with({"a": p})
	F.finish_bridge(run)
	run.apply_event(F.ev(MissionIds.EV_BELL_RUNG, {"actor": "a"}))
	check(p.is_completed("M05"), "o sino conclui M05")
	check(not run.apply_event(F.ev(MissionIds.EV_DODGE, {"actor": "a"}))["accepted"],
		"treino depois do sino é recusado")
	check(run.apply_event(F.ev(MissionIds.EV_LIGHT_LIT, {"actor": "a"}))["accepted"],
		"farol aceito depois do sino")
	run.apply_event(F.ev(MissionIds.EV_TALK_NPC, {"actor": "a", "npc": "anil"}))
	check(p.is_completed("M06"), "M06 concluída depois do sino")


func test_story_choice_records_an_allowed_mark_and_offers_it_to_dialogue() -> void:
	var p := MissionProfile.new()
	var run := F.run_with({"a": p})
	var r := run.story_choice("a", "contou_iara")
	check(bool(r["ok"]), "marca permitida é aceita")
	check(p.has_flag("contou_iara"), "a conta guarda a marca")
	var ctx := run.tracker("a").dialogue_context(run.flags)
	check(bool((ctx["flags"] as Dictionary).get("contou_iara", false)), "condição {flag} lê a marca")


func test_story_choice_refuses_marks_outside_the_allowed_list() -> void:
	var p := MissionProfile.new()
	var run := F.run_with({"a": p})
	var r := run.story_choice("a", "marca_inventada")
	check(not bool(r["ok"]), "marca fora da lista é recusada")
	check_eq(r["reason"], MissionRun.REJECT_STORY_FLAG, "motivo da recusa")
	check(not p.has_flag("marca_inventada"), "nada gravado")


func test_story_choice_refuses_unknown_character() -> void:
	var run := F.run_with({"a": MissionProfile.new()})
	var r := run.story_choice("fantasma", "contou_iara")
	check_eq(r["reason"], MissionRun.REJECT_ACTOR, "personagem fora da sessão é recusado")


func test_story_marks_are_insert_only() -> void:
	var p := MissionProfile.new()
	var run := F.run_with({"a": p})
	run.story_choice("a", "contou_iara")
	run.story_choice("a", "ouviu_salvia_1")
	run.story_choice("a", "contou_iara")
	check(p.has_flag("contou_iara") and p.has_flag("ouviu_salvia_1"), "marcas se acumulam sem apagar")
	check_eq(p.story_flags.size(), 2, "repetir a mesma marca não duplica nem remove")


func test_story_marks_survive_the_profile_round_trip() -> void:
	var p := MissionProfile.new()
	F.run_with({"a": p}).story_choice("a", "ouviu_salvia_1")
	var q := MissionProfile.from_dict(p.to_dict())
	check(q.has_flag("ouviu_salvia_1"), "marca volta do to_dict")


func test_character_mark_follows_the_chosen_character() -> void:
	var run := F.run_with({"a": MissionProfile.new()})
	run.tracker("a").character_id = "bram"
	var flags := run.tracker("a").dialogue_context(run.flags)["flags"] as Dictionary
	check(bool(flags.get("personagem_bram", false)), "marca do personagem escolhido")
	check(not bool(flags.get("personagem_aria", false)), "só um personagem por vez")


func test_time_expiry_returns_to_the_bridge_without_ending_the_run() -> void:
	var p := F.profile_with(["M01", "M02", "M03"])
	var run := F.run_with({"a": p})
	F.finish_bridge(run)
	var r := run.apply_event(F.ev(MissionIds.EV_TIME_EXPIRED))
	check(bool(r["accepted"]), "expiração aceita")
	check(not bool(r["run"]["ended"]), "a instância não encerra")
	check(p.is_completed("M04"), "o que já foi feito fica")


func test_after_the_return_the_bell_still_rings_and_completes_m05() -> void:
	var p := F.profile_with(["M01", "M02", "M03"])
	var run := F.run_with({"a": p})
	F.finish_bridge(run)
	run.apply_event(F.ev(MissionIds.EV_TIME_EXPIRED))
	var bell := run.apply_event(F.ev(MissionIds.EV_BELL_RUNG, {"actor": "a"}))
	check(bool(bell["accepted"]), "sino aceito na volta")
	check(p.is_completed("M05"), "M05 concluída na volta")


func test_nilo_cell_stays_closed_after_a_return() -> void:
	var p := F.profile_with(["M01", "M02", "M03"])
	var run := F.run_with({"a": p})
	run.apply_event(F.ev(MissionIds.EV_TIME_EXPIRED))
	run.apply_event(F.ev(MissionIds.EV_NILO_FREED))
	check(not p.is_completed("S01"), "a cela não abre nesta volta")


func test_nilo_cell_opens_when_nothing_was_lost_yet() -> void:
	var p := F.profile_with(["M01", "M02", "M03"])
	var run := F.run_with({"a": p})
	run.apply_event(F.ev(MissionIds.EV_NILO_FREED))
	check(p.is_completed("S01"), "antes de qualquer volta, a cela abre")
