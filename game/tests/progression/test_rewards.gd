extends TestCase
## T08 e entrega de recompensas.


func test_ten_resends_change_once() -> void:
	var svc := ProgTestUtil.make_service(ProgTestUtil.new_dir())
	var first := svc.deliver_stage(ProgTestUtil.stage("r1", "templo"))
	check(first["ok"] and not first["duplicate"], "primeira aplicada")
	for i in 9:
		var again := svc.deliver_stage(ProgTestUtil.stage("r1", "templo"))
		check(again["duplicate"], "reenvio %d é duplicado" % i)
		check_eq(again["result"], first["result"], "mesmo resultado original")
	var sum := svc.summary("c1")
	check_eq(sum["character"]["balances"]["conchas"], 40, "conchas")
	check_eq(sum["character"]["balances"]["fragmentos"], 2, "fragmentos")
	check_eq(sum["character"]["xp"], 120 - 100, "xp restante")
	var ledger := svc.repo.list_records(PersistRepository.LEDGER)
	check_eq(ledger.size(), 3, "xp, conchas e fragmentos uma vez")


func test_first_full_crossing_with_bell_bonus() -> void:
	var svc := ProgTestUtil.make_service(ProgTestUtil.new_dir())
	ProgTestUtil.full_crossing(svc, "r1")
	var c: Dictionary = svc.summary("c1")["character"]
	check_eq(c["balances"]["conchas"], 100, "conchas")
	check_eq(c["balances"]["fragmentos"], 5, "fragmentos")
	var total_xp := ProgressionCurve.total_xp_to_reach(c["level"]) + int(c["xp"])
	check_eq(total_xp, 500, "500 XP no total")
	check_eq(c["loadout"]["inventory"].size(), 1, "peça pessoal da ponte")


func test_first_bell_only_once_per_account() -> void:
	var svc := ProgTestUtil.make_service(ProgTestUtil.new_dir())
	var a := svc.deliver_stage(ProgTestUtil.stage("r1", "sino"))
	var b := svc.deliver_stage(ProgTestUtil.stage("r2", "sino"))
	check_eq(a["result"]["xp"], 200, "primeiro sino")
	check(a["result"]["first_bell"], "marcado")
	check_eq(b["result"]["xp"], 0, "segundo sino sem bônus")


func test_six_crossings_fund_a_relic() -> void:
	var svc := ProgTestUtil.make_service(ProgTestUtil.new_dir())
	for i in 6:
		ProgTestUtil.full_crossing(svc, "run%d" % i)
	var c: Dictionary = svc.summary("c1")["character"]
	check_eq(c["balances"]["conchas"], 600, "conchas")
	check_eq(c["balances"]["fragmentos"], 30, "fragmentos")
	check_eq(c["loadout"]["inventory"].size(), 6, "seis peças pessoais")
	var slots := {}
	for piece: Dictionary in c["loadout"]["inventory"]:
		slots[piece["slot"]] = true
	check_eq(slots.size(), 3, "peças em rodízio de espaços")


func test_state_survives_reopen_and_resend_stays_duplicate() -> void:
	var dir := ProgTestUtil.new_dir()
	var svc := ProgTestUtil.make_service(dir)
	ProgTestUtil.full_crossing(svc, "r1")
	var reopened := ProgressionService.new(PersistStore.new(dir))
	var c: Dictionary = reopened.summary("c1")["character"]
	check_eq(c["balances"]["conchas"], 100, "saldo persistiu")
	var again := reopened.deliver_stage(ProgTestUtil.stage("r1", "ponte"))
	check(again["duplicate"], "duplicado após reabrir")
	check_eq(reopened.summary("c1")["character"]["balances"]["conchas"], 100, "sem nova alteração")


func test_pending_event_is_recovered_once_on_next_access() -> void:
	var dir := ProgTestUtil.new_dir()
	var svc := ProgTestUtil.make_service(dir)
	var queued := svc.outbox.enqueue(ProgTestUtil.stage("r1", "templo"))
	check(queued["ok"], "enfileirou")
	check_eq(svc.summary("c1")["pending"].size(), 1, "pendência visível")
	var reopened := ProgressionService.new(PersistStore.new(dir))
	var recovered := reopened.recover_pending()
	check_eq(recovered.size(), 1, "uma recuperada")
	check_eq(reopened.summary("c1")["character"]["balances"]["conchas"], 40, "aplicada")
	check_eq(reopened.recover_pending().size(), 0, "nada pendente depois")
	check_eq(reopened.summary("c1")["pending"].size(), 0, "sem pendência")


func test_failed_final_write_leaves_event_pending_then_recovers() -> void:
	var svc := ProgTestUtil.make_service(ProgTestUtil.new_dir())
	var store: PersistStore = svc.repo
	var queued := svc.outbox.enqueue(ProgTestUtil.stage("r1", "ponte"))
	store.simulate_write_failures = 1
	var res := svc.outbox.process(queued["key"])
	check_eq(res["status"], "pending", "continua pendente")
	check_eq(svc.summary("c1")["character"]["balances"]["conchas"], 0, "saldo intacto")
	svc.recover_pending()
	check_eq(svc.summary("c1")["character"]["balances"]["conchas"], 60, "aplicada na recuperação")
	svc.deliver_stage(ProgTestUtil.stage("r1", "ponte"))
	check_eq(svc.summary("c1")["character"]["balances"]["conchas"], 60, "uma vez só")


func test_disconnected_within_reserve_with_contribution_is_paid() -> void:
	var svc := ProgTestUtil.make_service(ProgTestUtil.new_dir())
	svc.create_character("acc1", "c2", "Bruno")
	svc.create_character("acc1", "c3", "Caio")
	var out := svc.deliver_group("r1", "templo", [
		{"character_id": "c1", "contribution": 0.0, "connected": true},
		{"character_id": "c2", "contribution": 5.0, "connected": false, "within_reserve": true},
		{"character_id": "c3", "contribution": 5.0, "connected": false, "within_reserve": false},
	])
	check(out["c1"]["ok"], "presente recebe")
	check(out["c2"]["ok"], "desconectado na reserva que contribuiu recebe")
	check(not out["c3"]["ok"], "fora da reserva não recebe")
	check_eq(svc.summary("c2")["character"]["balances"]["conchas"], 40, "c2 recebeu o próprio saque")
	check_eq(svc.summary("c3")["character"]["balances"]["conchas"], 0, "c3 nada")
	var zero := svc.deliver_stage({"run_id": "r1", "stage": "ponte", "character_id": "c3",
		"contribution": 0.0, "connected": false, "within_reserve": true})
	check(not zero["ok"], "sem contribuição não recebe")


func test_unknown_character_or_stage_is_rejected_without_change() -> void:
	var svc := ProgTestUtil.make_service(ProgTestUtil.new_dir())
	check(not svc.deliver_stage(ProgTestUtil.stage("r1", "templo", "ninguem"))["ok"], "personagem")
	check(not svc.deliver_stage(ProgTestUtil.stage("r1", "lava"))["ok"], "etapa")
	check(not svc.deliver_stage({"run_id": "", "stage": "templo", "character_id": "c1"})["ok"], "campo vazio")
	check_eq(svc.summary("c1")["pending"].size(), 0, "nada pendente")


func test_completed_stage_is_kept_when_next_fails() -> void:
	var svc := ProgTestUtil.make_service(ProgTestUtil.new_dir())
	svc.deliver_stage(ProgTestUtil.stage("r1", "templo"))
	var store: PersistStore = svc.repo
	store.simulate_write_failures = 2
	var res := svc.deliver_stage(ProgTestUtil.stage("r1", "ponte"))
	check(not res["ok"] or res["status"] == "pending", "ponte não confirmada")
	check_eq(svc.summary("c1")["character"]["balances"]["conchas"], 40, "templo preservado")
