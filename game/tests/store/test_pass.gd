extends TestCase
## Passe da estação e T09: patamar 20, adesão tardia, retroativo, equipar prêmio, estorno.

const PASS := "passe_estacao"
var plat := SimPlatform.new()


func _to_tier_20(svc: StoreService) -> void:
	for i in 50:  # 50 travessias × 400 = 20.000 XP = patamar 20
		svc.passe.award_stage("acc1", "run%d" % i, "templo")
		svc.passe.award_stage("acc1", "run%d" % i, "ponte")


func test_stage_xp_160_temple_240_bridge() -> void:
	var svc := StoreTestUtil.make(StoreTestUtil.new_dir())
	check_eq(svc.passe.award_stage("acc1", "r1", "templo")["pass_xp"], 160, "templo")
	check_eq(svc.passe.award_stage("acc1", "r1", "ponte")["pass_xp"], 400, "ponte soma 240")
	check(svc.passe.award_stage("acc1", "r1", "ponte")["duplicate"], "mesmo evento não paga duas vezes")
	check_eq(svc.passe.pass_xp("acc1"), 400, "XP estável")
	check(svc.passe.award_stage("acc1", "r1", "sino").get("skipped", false), "sino não paga XP de passe")


func test_free_track_rewards_delivered_automatically() -> void:
	var svc := StoreTestUtil.make(StoreTestUtil.new_dir())
	svc.passe.add_xp("acc1", 999, "a")
	check_eq(svc.passe.tier("acc1"), 0, "999 XP ainda patamar 0")
	check(not svc.owns("acc1", "t1_free_01"), "nada antes do patamar 1")
	var res := svc.passe.add_xp("acc1", 1, "b")
	check_eq(res["tier"], 1, "patamar 1")
	check(svc.owns("acc1", "t1_free_01"), "emote saudação entregue")
	check(not svc.owns("acc1", "t1_prem_01"), "premium não entregue sem passe")


func test_t09_tier_20_late_join_retroactive_equip_and_refund() -> void:
	var svc := StoreTestUtil.make(StoreTestUtil.new_dir())
	_to_tier_20(svc)
	check_eq(svc.passe.tier("acc1"), 20, "patamar 20")
	check_eq(svc.passe.pass_xp("acc1"), 20000, "20.000 XP")
	for t in range(1, 21):
		check(svc.owns("acc1", svc.ctx.catalog.reward_id(t, "free")), "gratuito %d entregue" % t)
		check(not svc.owns("acc1", svc.ctx.catalog.reward_id(t, "premium")), "premium %d ainda não" % t)
	# adesão tardia: compra o passe no patamar 20
	var o := StoreTestUtil.open(svc, plat, "acc1", PASS)
	var notice := plat.confirm(o["tx"])
	var done := svc.handle_notice(notice)
	check(done["ok"], "passe comprado")
	check_eq(done["retroactive"].size(), 20, "20 premium retroativos")
	for t in range(1, 21):
		check(svc.owns("acc1", svc.ctx.catalog.reward_id(t, "premium")), "premium %d retroativo" % t)
	check(not svc.owns("acc1", svc.ctx.catalog.reward_id(21, "premium")), "21 ainda bloqueado")
	# repetir o evento não entrega de novo
	var count_before := svc.ctx.book.active("acc1").size()
	check(svc.handle_notice(notice)["duplicate"], "confirmação repetida")
	svc.passe.sync("acc1")
	check_eq(svc.ctx.book.active("acc1").size(), count_before, "sem licenças novas")
	# equipar prêmio premium (pet) e gratuito (emblema)
	check(svc.equip("acc1", "t1_prem_20")["ok"], "equipa pet caranguejo")
	check(svc.equip("acc1", "t1_free_20")["ok"], "equipa emblema de vela")
	# estorno
	var xp_before := svc.passe.pass_xp("acc1")
	var refund := svc.handle_notice(plat.refund(o["tx"]))
	check(refund["ok"], "estorno do passe")
	for t in range(1, 21):
		check(not svc.owns("acc1", svc.ctx.catalog.reward_id(t, "premium")), "premium %d revogado" % t)
		check(svc.owns("acc1", svc.ctx.catalog.reward_id(t, "free")), "gratuito %d preservado" % t)
	check(not svc.owns("acc1", PASS), "licença do passe revogada")
	check_eq(svc.passe.pass_xp("acc1"), xp_before, "XP preservado")
	check_eq(svc.passe.tier("acc1"), 20, "patamar preservado")
	check_eq(refund["reverted"].size(), 1, "só o pet voltou ao padrão")
	var visuals := svc.equipped_visuals("acc1")
	check(not visuals.has("pet") and visuals.has("badge"), "emblema fica, pet sai")
	# sync depois do estorno não devolve premium
	svc.passe.sync("acc1")
	check(not svc.owns("acc1", "t1_prem_01"), "sem premium sem licença")


func test_premium_bought_early_delivers_as_tiers_are_reached() -> void:
	var svc := StoreTestUtil.make(StoreTestUtil.new_dir())
	StoreTestUtil.buy(svc, plat, "acc1", PASS)
	check(svc.passe.has_premium("acc1"), "premium ativo")
	check(not svc.owns("acc1", "t1_prem_01"), "patamar 0: nada")
	svc.passe.add_xp("acc1", 1000, "x")
	check(svc.owns("acc1", "t1_prem_01") and svc.owns("acc1", "t1_free_01"), "as duas trilhas no patamar 1")


func test_same_progression_on_both_tracks() -> void:
	var a := StoreTestUtil.make(StoreTestUtil.new_dir())
	var b := StoreTestUtil.make(StoreTestUtil.new_dir())
	StoreTestUtil.buy(b, plat, "acc1", PASS)
	for svc in [a, b]:
		(svc as StoreService).passe.award_stage("acc1", "r", "templo")
		(svc as StoreService).passe.award_stage("acc1", "r", "ponte")
	check_eq(a.passe.pass_xp("acc1"), b.passe.pass_xp("acc1"), "mesmo XP com e sem passe")
	check_eq(a.passe.tier("acc1"), b.passe.tier("acc1"), "mesmo patamar")


func test_repurchase_after_refund_redelivers_premium() -> void:
	var svc := StoreTestUtil.make(StoreTestUtil.new_dir())
	svc.passe.add_xp("acc1", 3000, "x")
	var o := StoreTestUtil.open(svc, plat, "acc1", PASS)
	svc.handle_notice(plat.confirm(o["tx"]))
	svc.handle_notice(plat.refund(o["tx"]))
	check(not svc.owns("acc1", "t1_prem_02"), "revogado")
	var again := StoreTestUtil.buy(svc, plat, "acc1", PASS)
	check(again["ok"], "comprou de novo")
	check(svc.owns("acc1", "t1_prem_02") and svc.owns("acc1", "t1_prem_03"), "premium entregue de novo")


func test_tier_caps_at_fifty() -> void:
	var svc := StoreTestUtil.make(StoreTestUtil.new_dir())
	svc.passe.add_xp("acc1", 60000, "big")
	check_eq(svc.passe.tier("acc1"), 50, "limite 50")
	check(svc.owns("acc1", "t1_free_50"), "traje do cais")


func test_track_view_states_locked_reached_claimed() -> void:
	var svc := StoreTestUtil.make(StoreTestUtil.new_dir())
	svc.passe.add_xp("acc1", 2000, "x")
	var rows := svc.passe.track_view("acc1")
	check_eq(rows.size(), 50, "50 linhas")
	check_eq(rows[0]["free"]["state"], "claimed", "gratuito resgatado")
	check_eq(rows[0]["premium"]["state"], "reached", "premium alcançado sem passe")
	check_eq(rows[2]["free"]["state"], "locked", "patamar 3 bloqueado")


func test_season_end_date_in_local_time() -> void:
	var svc := StoreTestUtil.make(StoreTestUtil.new_dir())
	var info := svc.passe.season_info()
	check_eq(info["end_text"], "29/01/2027 21:00", "fim no horário de Brasília")
	check(not info["ended"], "em andamento")
	check_eq(info["days_left"], 38, "dias restantes em 23/12")
	svc.ctx.bias_minutes = 0
	check_eq(svc.passe.season_info()["end_text"], "30/01/2027 00:00", "UTC")


func test_season_end_archives_history_and_keeps_items() -> void:
	var svc := StoreTestUtil.make(StoreTestUtil.new_dir())
	svc.passe.add_xp("acc1", 5000, "x")
	StoreTestUtil.buy(svc, plat, "acc1", PASS)
	StoreTestUtil.buy(svc, plat, "acc1", StoreTestUtil.PRODUCT_OUTFIT)
	check_eq(svc.passe.archive("acc1")["error"], "temporada_em_andamento", "antes do fim")
	var after_end := svc.passe.season_end() + 10
	svc.ctx.clock = func() -> int: return after_end
	check(svc.passe.season_info()["ended"], "encerrada")
	var items_before := svc.ctx.book.active("acc1").size()
	var arch := svc.passe.archive("acc1")
	check(arch["ok"] and not arch["duplicate"], "arquivou")
	check_eq(arch["archive"]["tier"], 5, "histórico guarda o patamar")
	check(arch["archive"]["premium"], "histórico guarda o premium")
	check_eq(arch["archive"]["end_text"], "29/01/2027 21:00", "data de encerramento local")
	check(svc.passe.archive("acc1")["duplicate"], "arquivar de novo é duplicado")
	check_eq(svc.ctx.book.active("acc1").size(), items_before, "itens válidos mantidos")
	check(svc.owns("acc1", "t1_prem_05") and svc.owns("acc1", StoreTestUtil.PRODUCT_OUTFIT), "itens seguem válidos")
	check_eq(svc.passe.add_xp("acc1", 400, "late")["error"], "temporada_encerrada", "sem XP depois do fim")
	var tx := plat.begin(PASS, 2490)
	check(svc.start_purchase("acc2", PASS, tx["platform"], tx["transaction_id"])["error"] == "temporada_encerrada", "sem venda depois do fim")
