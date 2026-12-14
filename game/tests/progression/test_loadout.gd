extends TestCase


func _svc_at_level(level: int) -> ProgressionService:
	var svc := ProgTestUtil.make_service(ProgTestUtil.new_dir())
	ProgTestUtil.set_level(svc, "c1", level)
	return svc


## Dá uma peça de teste ao personagem (ficha na pasta própria do teste).
func _give(svc: ProgressionService, piece_id: String, slot: String, grade: String) -> void:
	var loadout := svc.repo.get_record(PersistRepository.LOADOUT, "c1")
	var inv: Array = loadout["inventory"]
	var piece := EquipmentRules.make_piece(piece_id, slot, grade)
	inv.append(piece)
	LoadoutService._note_best_grade(loadout, piece)
	svc.repo.commit([PersistRepository.upsert_op(PersistRepository.LOADOUT, "c1", loadout)])


func _give_balance(svc: ProgressionService, conchas: int, fragmentos: int) -> void:
	var rec := svc.repo.get_record(PersistRepository.CHARACTER, "c1")
	rec["balances"] = {"conchas": conchas, "fragmentos": fragmentos}
	svc.repo.commit([PersistRepository.upsert_op(PersistRepository.CHARACTER, "c1", rec)])


func test_equipped_piece_cannot_be_dismantled() -> void:
	var svc := _svc_at_level(5)
	_give(svc, "p1", "foco", "raro")
	svc.loadouts.equip("c1", "p1")
	var res := svc.loadouts.dismantle("c1", "p1", true)
	check(not res["ok"], "negada")
	check_eq(res["error"], "peca_equipada", "motivo")
	check_eq(svc.summary("c1")["character"]["loadout"]["inventory"].size(), 1, "peça segue no inventário")


func test_free_piece_needs_confirmation_then_yields_fragments() -> void:
	var svc := _svc_at_level(5)
	_give(svc, "p1", "veste", "raro")
	var denied := svc.loadouts.dismantle("c1", "p1", false)
	check_eq(denied["error"], "confirmacao_necessaria", "pede confirmação")
	var ok := svc.loadouts.dismantle("c1", "p1", true)
	check(ok["ok"], "desmontou")
	check_eq(svc.summary("c1")["character"]["balances"]["fragmentos"], 3, "raro rende 3")
	check_eq(svc.loadouts.dismantle("c1", "p1", true)["error"], "peca_desconhecida", "não desmonta duas vezes")


func test_dismantle_and_upgrade_require_bench() -> void:
	var svc := _svc_at_level(4)
	_give(svc, "p1", "foco", "comum")
	check_eq(svc.loadouts.dismantle("c1", "p1", true)["error"], "bancada_bloqueada", "desmontar")
	check_eq(svc.loadouts.upgrade("c1", "p1")["error"], "bancada_bloqueada", "melhorar")


func test_upgrade_validates_balance_before_charging() -> void:
	var svc := _svc_at_level(5)
	_give(svc, "p1", "foco", "comum")
	_give_balance(svc, 149, 8)
	check_eq(svc.loadouts.upgrade("c1", "p1")["error"], "saldo_insuficiente", "faltam conchas")
	check_eq(svc.summary("c1")["character"]["balances"]["conchas"], 149, "nada cobrado")
	_give_balance(svc, 150, 8)
	var ok := svc.loadouts.upgrade("c1", "p1")
	check(ok["ok"], "melhorou")
	check_eq(ok["piece"]["grade"], "raro", "grau")
	var bal: Dictionary = svc.summary("c1")["character"]["balances"]
	check_eq(bal["conchas"], 0, "conchas cobradas")
	check_eq(bal["fragmentos"], 0, "fragmentos cobrados")


func test_six_crossings_pay_a_rare_to_relic_upgrade() -> void:
	var svc := ProgTestUtil.make_service(ProgTestUtil.new_dir())
	for i in 6:
		ProgTestUtil.full_crossing(svc, "run%d" % i)
	_give(svc, "alvo", "talisma", "raro")
	var res := svc.loadouts.upgrade("c1", "alvo")
	check(res["ok"], "raro vira relíquia com 600/30")
	check_eq(res["piece"]["grade"], "reliquia", "grau")
	check_eq(svc.summary("c1")["character"]["balances"]["conchas"], 0, "saldo zerado")
	check_eq(svc.loadouts.upgrade("c1", "alvo")["error"], "grau_maximo", "relíquia é o teto")


func test_equip_swaps_and_stats_follow_grades() -> void:
	var svc := _svc_at_level(5)
	_give(svc, "f1", "foco", "comum")
	_give(svc, "f2", "foco", "reliquia")
	_give(svc, "v1", "veste", "raro")
	_give(svc, "t1", "talisma", "comum")
	for id in ["f1", "v1", "t1"]:
		svc.loadouts.equip("c1", id)
	var stats: Dictionary = svc.summary("c1")["character"]["stats"]
	check_near(stats["poder"], 58.0 + 5.0, 0.001, "foco comum")
	check_near(stats["defesa"], 10.0, 0.001, "veste rara")
	check_near(stats["mana_max"], 105.0, 0.001, "talismã comum")
	svc.loadouts.equip("c1", "f2")
	check_near(svc.summary("c1")["character"]["stats"]["poder"], 58.0 + 15.0, 0.001, "troca de foco")
	check_eq(svc.loadouts.unequip("c1", "veste")["ok"], true, "desequipar")
	check_eq(svc.loadouts.dismantle("c1", "f1", true)["ok"], true, "foco antigo ficou livre")
	var best: Dictionary = svc.summary("c1")["character"]["loadout"]["best_grade"]
	check_eq(best["foco"], "reliquia", "maior grau por espaço")


func test_choices_only_in_port_and_by_level() -> void:
	var svc := _svc_at_level(9)
	check_eq(svc.loadouts.set_choice("c1", "passiva_1", "vigor_10", true)["error"], "nivel_insuficiente", "nível 9")
	ProgTestUtil.set_level(svc, "c1", 10)
	check_eq(svc.summary("c1")["character"]["pending_choices"].size(), 1, "uma escolha pendente")
	check_eq(svc.loadouts.set_choice("c1", "passiva_1", "vigor_10", false)["error"], "fora_do_porto", "fora do porto")
	check_eq(svc.loadouts.set_choice("c1", "passiva_1", "nada", true)["error"], "opcao_invalida", "opção")
	check(svc.loadouts.set_choice("c1", "passiva_1", "vigor_10", true)["ok"], "no porto")
	var c: Dictionary = svc.summary("c1")["character"]
	check_near(c["stats"]["vigor_max"], 110.0, 0.001, "+10 vigor")
	check(svc.loadouts.set_choice("c1", "passiva_1", "mana_10", true)["ok"], "troca no porto")
	check_near(svc.summary("c1")["character"]["stats"]["mana_max"], 110.0, 0.001, "+10 mana")


func test_techniques_follow_level_and_port() -> void:
	var svc := _svc_at_level(1)
	var loadout := svc.repo.get_record(PersistRepository.LOADOUT, "c1")
	check_eq(loadout["techniques"], ["mare_1", "mare_2"], "nível 1: duas técnicas")
	check_eq(svc.loadouts.set_techniques("c1", ["mare_1", "mare_3"], true)["error"], "acima_do_limite" if false else "tecnica_bloqueada", "3ª bloqueada no 1")
	check_eq(svc.loadouts.set_techniques("c1", ["mare_1"], false)["error"], "fora_do_porto", "porto")
	ProgTestUtil.set_level(svc, "c1", 5)
	check_eq(svc.loadouts.set_techniques("c1", ["mare_1", "mare_2", "mare_3", "mare_4"], true)["ok"], true, "4 espaços no 5")
	check_eq(svc.loadouts.set_techniques("c1", ["mare_1", "mare_1"], true)["error"], "tecnica_duplicada", "duplicada")


func test_levelup_fills_new_techniques_from_deliveries() -> void:
	var svc := ProgTestUtil.make_service(ProgTestUtil.new_dir())
	ProgTestUtil.full_crossing(svc, "r1")
	var c: Dictionary = svc.summary("c1")["character"]
	check_eq(c["level"], 4, "nível 4")
	check_eq(c["loadout"]["techniques"].size(), 3, "3ª técnica entrou no nível 3")
	check(not c["bench"], "bancada só no 5")
	var res: Dictionary = svc.deliver_stage(ProgTestUtil.stage("r2", "ponte"))
	check_eq(res["result"]["level"], 5, "nível 5")
	check("bancada" in res["result"]["unlocked"], "avisa bancada")
	check_eq(svc.summary("c1")["character"]["loadout"]["techniques"].size(), 4, "4ª técnica")


func test_second_school_limit_and_switch() -> void:
	var svc := _svc_at_level(15)
	check(svc.loadouts.set_choice("c1", "escola_2", "brasa", true)["ok"], "escolhe 2ª escola")
	check_eq(svc.loadouts.set_choice("c1", "escola_2", "mare", true)["error"], "escola_repetida", "não repete a principal")
	check_eq(svc.loadouts.set_techniques("c1", ["mare_1", "brasa_1", "brasa_2", "brasa_3"], true)["error"], "limite_escola_secundaria", "no máximo duas")
	check(svc.loadouts.set_techniques("c1", ["mare_1", "mare_2", "brasa_1", "brasa_2"], true)["ok"], "duas da 2ª")
	check_eq(svc.loadouts.switch_primary("c1", "vendaval", true)["error"], "escola_indisponivel", "3ª só no 20")
	ProgTestUtil.set_level(svc, "c1", 20)
	check(svc.loadouts.set_choice("c1", "escola_3", "vendaval", true)["ok"], "3ª escola")
	check(svc.loadouts.switch_primary("c1", "vendaval", false)["error"] == "fora_do_porto", "troca só no porto")
	check(svc.loadouts.switch_primary("c1", "vendaval", true)["ok"], "troca de escola principal")
	check_eq(svc.repo.get_record(PersistRepository.LOADOUT, "c1")["primary_school"], "vendaval", "principal")


func test_level_cap_stops_character_xp_but_pass_xp_is_independent() -> void:
	var svc := _svc_at_level(30)
	var res := svc.deliver_stage(ProgTestUtil.stage("r1", "ponte"))
	check_eq(res["result"]["level"], 30, "segue no 30")
	check(res["result"]["xp_capped"], "aviso de limite")
	check_eq(res["result"]["xp_discarded"], 180, "XP descartado")
	check_eq(res["result"]["conchas"], 60, "moeda continua")
	check("xp_personagem_cessou" in svc.summary("c1")["notices"], "resumo avisa")
	check_eq(svc.add_pass_xp("acc1", 250, "evt1")["pass_xp"], 250, "passe soma")
	check(svc.add_pass_xp("acc1", 250, "evt1")["duplicate"], "mesmo evento não paga duas vezes")
	check_eq(svc.summary("c1")["account"]["pass_xp"], 250, "XP de passe da conta")
	check_eq(svc.summary("c1")["character"]["level"], 30, "nível intacto")


func test_account_data_is_separate_from_character_and_journal_keeps_first_ending() -> void:
	var svc := ProgTestUtil.make_service(ProgTestUtil.new_dir())
	svc.create_character("acc1", "c2", "Outro")
	svc.add_pass_xp("acc1", 100, "e1")
	check_eq(svc.summary("c2")["account"]["pass_xp"], 100, "passe compartilhado na conta")
	check_eq(svc.summary("c2")["character"]["level"], 1, "nível é do personagem")
	svc.record_completion("acc1", "r1", "c1", "nilo_livre")
	var j: Dictionary = svc.record_completion("acc1", "r2", "c2", "sem_resgate")["journal"]
	check_eq(j["first_ending"], "nilo_livre", "primeiro final preservado")
	check_eq(j["first_completion"]["run_id"], "r1", "primeira conclusão preservada")
	check_eq(j["endings"], ["nilo_livre", "sem_resgate"], "finais vistos")
