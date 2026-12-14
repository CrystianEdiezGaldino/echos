extends TestCase
## Cenários de verificação dos READMEs: T12, tempo esgotado, dois clientes, P2.

const F = preload("res://tests/missions/mission_fixtures.gd")


func _full_run(profile: MissionProfile, rescue: bool, char_id: String = "a") -> MissionRun:
	var run := F.run_with({char_id: profile})
	if rescue:
		run.apply_event(F.ev("nilo_freed"))
	F.finish_bridge(run)
	run.apply_event(F.ev("bell_rung", {"actor": char_id}))
	return run


func test_t12_rescue_then_repeat_without_rescue_preserves_first_final() -> void:
	var p := F.profile_with(["M01", "M02", "M03"])
	var run1 := _full_run(p, true)
	var s1 := run1.summary("a")
	check_eq(s1["current"]["final"], "nilo_livre", "final da 1a partida")
	check(s1["current"]["nilo_in_epilogue"], "Nilo no epílogo")
	check(s1["current"]["first_time"].has("S01"), "S01 inédita")
	var run2 := _full_run(p, false)
	var s2 := run2.summary("a")
	check_eq(s2["current"]["final"], "sem_nilo", "final atual da 2a partida")
	check(not s2["current"]["nilo_in_epilogue"], "sem Nilo agora")
	check_eq(s2["history"]["first_final"], "nilo_livre", "diário preserva o primeiro final")
	check(s2["history"]["nilo_rescued"], "resgate anterior não desfeito")
	check_eq(s2["history"]["finals"], {"nilo_livre": 1, "sem_nilo": 1}, "histórico acumula")
	check(p.is_completed("S01"), "S01 continua concluída")
	check("estampa_nilo" in s2["history"]["stamps"], "estampa mantida")


func test_t12_first_without_rescue_keeps_that_as_first_final() -> void:
	var p := F.profile_with(["M01", "M02", "M03"])
	_full_run(p, false)
	var s := _full_run(p, true).summary("a")
	check_eq(s["history"]["first_final"], "sem_nilo", "primeiro final permanece")
	check_eq(s["current"]["final"], "nilo_livre", "atual distinto do histórico")


func test_time_expired_after_m04_has_no_m05() -> void:
	var p := F.profile_with(["M01", "M02", "M03"])
	var run := F.run_with({"a": p})
	F.finish_bridge(run)
	check(p.is_completed("M04"), "M04 concluída")
	var r := run.apply_event(F.ev("time_expired"))
	check(r["accepted"] and r["run"]["ended"], "instância encerrada")
	check_eq(r["run"]["outcome"], "expired", "resultado")
	var bell := run.apply_event(F.ev("bell_rung", {"actor": "a"}))
	check(not bell["accepted"], "sino depois do tempo recusado")
	check(not p.is_completed("M05"), "sem M05")
	check_eq(p.diary["first_final"], "", "diário sem final")
	check_eq(run.summary("a")["current"]["outcome"], "expired", "resumo")


func test_two_clients_confirming_bell_conclude_once_per_eligible() -> void:
	var pa := F.veteran()
	var pb := F.veteran()
	var run := F.run_with({"a": pa, "b": pb})
	F.finish_bridge(run)
	var ra := run.apply_event(F.ev("bell_rung", {"actor": "a"}))
	var rb := run.apply_event(F.ev("bell_rung", {"actor": "b"}))
	check(ra["accepted"], "primeiro aceito")
	check(not rb["accepted"], "segundo recusado")
	check_eq(pa.completions("M05"), 1, "a: uma conclusão")
	check_eq(pb.completions("M05"), 1, "b: uma conclusão (resultado individual)")
	check_eq(pa.diary["finals"]["sem_nilo"], 1, "a: um final")
	check_eq(pb.diary["finals"]["sem_nilo"], 1, "b: um final")


func test_p2_veteran_helper_does_not_advance_blocked_steps() -> void:
	var vet := F.veteran()
	var novice := F.profile_with(["M01", "M02"])  # sem M03
	var run := F.run_with({"vet": vet, "new": novice})
	F.light_altars(run)
	check(novice.is_completed("M03"), "novato avança M03 que já podia")
	var helper := F.profile_with(["M01"])  # M02 pendente: M03 bloqueada
	var run2 := F.run_with({"vet": vet, "help": helper})
	F.light_altars(run2)
	F.finish_bridge(run2)
	run2.apply_event(F.ev("bell_rung", {"actor": "vet"}))
	check(not helper.is_completed("M03"), "ajudante não ganha M03")
	check(not helper.is_completed("M04"), "nem M04")
	check(not helper.is_completed("M05"), "nem M05")
	check_eq(helper.diary["first_final"], "", "nem final")
	var s := run2.summary("help")
	check(s["current"]["blocked"].has("M03"), "bloqueio registrado")
	check(s["current"]["repeat_rewards"].has("M03"), "recebe recompensa de repetição")
	check_eq(vet.completions("M05"), 1, "veterano concluiu")


func test_veteran_repeat_gets_repeat_rewards_not_first_time() -> void:
	var vet := F.profile_with(["M01", "M02", "M03"])
	var run := F.run_with({"v": vet})
	F.light_altars(run)
	var s := run.summary("v")
	check(s["current"]["repeat_rewards"].has("M03"), "repetição")
	check(not s["current"]["first_time"].has("M03"), "não é inédita")


func test_summary_unknown_participant_returns_empty() -> void:
	var run := F.run_with({"a": MissionProfile.new()})
	check(run.summary("x").is_empty(), "vazio")
