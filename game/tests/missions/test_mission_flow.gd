extends TestCase
## Fluxo M01–M05 e S01 de um personagem.

const F = preload("res://tests/missions/mission_fixtures.gd")


func test_m01_gives_compass_once_and_unlocks_m02() -> void:
	var p := MissionProfile.new()
	var run := F.run_with({"a": p})
	var r1 := run.apply_event(F.ev("talk_npc", {"actor": "a", "npc": "iara"}))
	check_eq(r1["participants"]["a"]["grants"].size(), 1, "primeira conversa entrega bússola")
	check_eq(r1["participants"]["a"]["grants"][0]["id"], "bussola", "item")
	check_eq(run.tracker("a").state_of("M02"), "available", "M02 liberada")
	var r2 := run.apply_event(F.ev("talk_npc", {"actor": "a", "npc": "iara"}))
	check_eq(r2["participants"]["a"]["grants"].size(), 0, "segunda conversa não duplica")
	var run2 := F.run_with({"a": p})  # nova sessão, mesma conta
	var r3 := run2.apply_event(F.ev("talk_npc", {"actor": "a", "npc": "iara"}))
	check_eq(r3["participants"]["a"]["grants"].size(), 0, "nova sessão não duplica")
	check_eq(p.completions("M01"), 1, "M01 contada uma vez")


func test_talk_to_other_npc_does_not_complete_m01() -> void:
	var run := F.run_with({"a": MissionProfile.new()})
	run.apply_event(F.ev("talk_npc", {"actor": "a", "npc": "tain"}))
	check_eq(run.tracker("a").state_of("M01"), "available", "outro NPC não vale")


func test_m02_requires_all_three_and_is_repeatable() -> void:
	var p := F.profile_with(["M01"])
	var run := F.run_with({"a": p})
	run.apply_event(F.ev("dodge", {"actor": "a"}))
	run.apply_event(F.ev("target_hit", {"actor": "a", "target_id": "t"}))
	check(not p.is_completed("M02"), "faltando a placa")
	var r := run.apply_event(F.ev("plate_engraved", {"actor": "a", "plate_id": "p"}))
	check(p.is_completed("M02"), "M02 concluída")
	var unlocks: Array = r["participants"]["a"]["unlocks"]
	check(unlocks.has("grade_aberta") and unlocks.has("fila_liberada"), "libera grade e fila")
	F.train(run, "a")
	check_eq(p.completions("M02"), 2, "treino repetível")
	var again := run.apply_event(F.ev("dodge", {"actor": "a"}))
	check_eq(again["participants"]["a"]["repeat_rewards"].size(), 0, "sem conclusão ainda")


func test_m02_is_personal_only_for_the_actor() -> void:
	var pa := F.profile_with(["M01"])
	var pb := F.profile_with(["M01"])
	var run := F.run_with({"a": pa, "b": pb})
	F.train(run, "a")
	check(pa.is_completed("M02"), "ator concluiu")
	check(not pb.is_completed("M02"), "o outro não")


func test_m03_needs_three_distinct_altars() -> void:
	var p := F.profile_with(["M01", "M02"])
	var run := F.run_with({"a": p})
	for id in ["altar_a", "altar_a", "altar_b"]:
		run.apply_event(F.ev("altar_lit", {"altar_id": id}))
	check(not p.is_completed("M03"), "repetir o mesmo altar não conta")
	run.apply_event(F.ev("altar_lit", {"altar_id": "altar_c"}))
	check(p.is_completed("M03"), "três distintos concluem")
	check(p.has_flag("bridge_access"), "acesso à ponte gravado")


func test_bridge_access_kept_on_repetition() -> void:
	var p := F.profile_with(["M01", "M02"])
	F.light_altars(F.run_with({"a": p}))
	var run2 := F.run_with({"a": p})
	F.light_altars(run2)
	check(p.has_flag("bridge_access"), "acesso mantido")
	check_eq(p.completions("M03"), 2, "repetição contada")
	check_eq(run2.tracker("a").state_of("M04"), "available", "M04 segue liberada")


func test_m04_needs_valid_crossing_and_deer() -> void:
	var p := F.profile_with(["M01", "M02", "M03"])
	var run := F.run_with({"a": p})
	var bad := run.apply_event(F.ev("bridge_crossed", {"method": "pulo"}))
	check(not bad["accepted"], "método inválido recusado")
	run.apply_event(F.ev("bridge_crossed", {"method": "partner"}))
	check(not p.is_completed("M04"), "falta o Cervo")
	var r := run.apply_event(F.ev("deer_freed"))
	check(p.is_completed("M04"), "M04 concluída")
	check(r["run"]["flags"]["bell_unlocked"], "sino liberado")
	check(r["run"]["victory_pending"], "vitória pendente")
	check(not p.is_completed("M05"), "M05 ainda não")
	check(r["participants"]["a"]["unlocks"].has("sino_interativo"), "sino interativo")


func test_bell_before_unlock_rejected() -> void:
	var run := F.run_with({"a": F.profile_with(["M01", "M02", "M03"])})
	var r := run.apply_event(F.ev("bell_rung", {"actor": "a"}))
	check(not r["accepted"], "sino bloqueado")


func test_m05_grants_scarf_once_and_ends_instance() -> void:
	var p := F.veteran()
	var run := F.run_with({"a": p})
	F.finish_bridge(run)
	var r := run.apply_event(F.ev("bell_rung", {"actor": "a"}))
	check(r["accepted"], "sino aceito")
	check(r["run"]["ended"] and r["run"]["dawn"], "amanhecer e fim")
	var ids: Array = []
	for g in r["participants"]["a"]["grants"]:
		ids.append(g["id"])
	check(ids.has("lenco_bordado"), "lenço bordado")
	var run2 := F.run_with({"a": p})
	F.finish_bridge(run2)
	var r2 := run2.apply_event(F.ev("bell_rung", {"actor": "a"}))
	check_eq(r2["participants"]["a"]["grants"].size(), 0, "lenço só uma vez")
	check_eq(p.completions("M05"), 2, "mas a conclusão repete")


func test_s01_before_bell_gives_stamp_once() -> void:
	var p := F.profile_with(["M01", "M02", "M03"])
	var run := F.run_with({"a": p})
	var r := run.apply_event(F.ev("nilo_freed"))
	check_eq(r["participants"]["a"]["grants"].size(), 1, "estampa única")
	check_eq(r["participants"]["a"]["grants"][0]["id"], "estampa_nilo", "id")
	check(p.diary["nilo_rescued"], "diário marca resgate")
	var run2 := F.run_with({"a": p})
	var r2 := run2.apply_event(F.ev("nilo_freed"))
	check_eq(r2["participants"]["a"]["grants"].size(), 0, "estampa não duplica")


func test_nilo_after_bell_is_rejected() -> void:
	var p := F.veteran()
	var run := F.run_with({"a": p})
	F.finish_bridge(run)
	run.apply_event(F.ev("bell_rung", {"actor": "a"}))
	var r := run.apply_event(F.ev("nilo_freed"))
	check(not r["accepted"], "depois do sino não vale")
	check(not p.is_completed("S01"), "S01 não concluída")


func test_unknown_event_and_unknown_actor_rejected() -> void:
	var run := F.run_with({"a": MissionProfile.new()})
	check(not run.apply_event(F.ev("voar"))["accepted"], "desconhecido")
	check(not run.apply_event(F.ev("dodge", {"actor": "zzz"}))["accepted"], "ator desconhecido")
	check(not run.apply_event({})["accepted"], "vazio")


func test_catalog_loads_tres_matching_builder() -> void:
	var cat := MissionCatalog.load_all()
	check_eq(cat.ids(), ["M00", "M01", "M02", "M03", "M04", "M05", "M06", "S01"], "ids")
	for built in MissionCatalog.build_defs():
		var path := "%s/%s.tres" % [MissionCatalog.DATA_DIR, built.id.to_lower()]
		check(ResourceLoader.exists(path), "existe " + path)
		var d := cat.get_def(built.id)
		check_eq(d.bindings, built.bindings, "bindings " + built.id)
		check_eq(d.prerequisites, built.prerequisites, "prereq " + built.id)


func test_profile_roundtrip() -> void:
	var p := F.veteran()
	p.record_final("nilo_livre")
	p.try_grant_once("item", "bussola")
	var q := MissionProfile.from_dict(p.to_dict())
	check_eq(q.to_dict(), p.to_dict(), "ida e volta")
	check(q.has_flag("compass_given"), "flag da bússola")
