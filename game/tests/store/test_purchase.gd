extends TestCase
## Fluxo de compra simulada: verificação persistida, entrega única, cancelamento, estorno, loja desligada.

var plat := SimPlatform.new()


func test_start_purchase_persists_verifying_across_reopen() -> void:
	var dir := StoreTestUtil.new_dir()
	var svc := StoreTestUtil.make(dir)
	var o := StoreTestUtil.open(svc, plat, "acc1", StoreTestUtil.PRODUCT_EMOTE)
	check(o["start"]["ok"], "abriu a compra")
	check_eq(o["start"]["state"], "verifying", "Verificando pagamento")
	check(not svc.owns("acc1", StoreTestUtil.PRODUCT_EMOTE), "sem licença enquanto verifica")
	# reabre a sessão: novo repositório sobre a mesma pasta
	var repo2 := PersistStore.new(dir)
	var svc2 := StoreTestUtil.reopen(repo2, ProgressionService.new(repo2))
	check_eq(svc2.purchase_state(o["tx"]["platform"], o["tx"]["transaction_id"]), "verifying", "ainda verificando")
	check_eq(svc2.purchases("acc1", "verifying").size(), 1, "uma pendente listada")
	var view := svc2.catalog_view("acc1")
	check_eq(_state_of(view, StoreTestUtil.PRODUCT_EMOTE), "verifying", "vitrine mostra verificando")
	var done := svc2.handle_notice(plat.confirm(o["tx"]))
	check(done["ok"] and not done["duplicate"], "confirmação após reabrir entrega")
	check(svc2.owns("acc1", StoreTestUtil.PRODUCT_EMOTE), "licença após confirmar")


func test_confirm_delivers_license_and_receipt_once() -> void:
	var svc := StoreTestUtil.make(StoreTestUtil.new_dir())
	var o := StoreTestUtil.open(svc, plat, "acc1", StoreTestUtil.PRODUCT_OUTFIT)
	var notice := plat.confirm(o["tx"])
	var first := svc.handle_notice(notice)
	check(first["ok"] and not first["duplicate"], "primeira entrega")
	check_eq(first["receipt"]["price_text"], "R$ 29,90", "recibo com preço final")
	for i in 5:
		var again := svc.handle_notice(notice)
		check(again["ok"] and again["duplicate"], "repetição é duplicada")
	check_eq(svc.receipts("acc1").size(), 1, "um recibo")
	check_eq(svc.ctx.book.active_keys_for_item("acc1", StoreTestUtil.PRODUCT_OUTFIT).size(), 1, "uma licença")
	check_eq(svc.purchase_state(o["tx"]["platform"], o["tx"]["transaction_id"]), "delivered", "entregue")


func test_same_transaction_cannot_open_twice() -> void:
	var svc := StoreTestUtil.make(StoreTestUtil.new_dir())
	var o := StoreTestUtil.open(svc, plat, "acc1", StoreTestUtil.PRODUCT_EMOTE)
	var again := svc.start_purchase("acc1", StoreTestUtil.PRODUCT_EMOTE, o["tx"]["platform"], o["tx"]["transaction_id"])
	check(again["ok"] and again["duplicate"], "mesmo par plataforma+transação")
	check_eq(svc.purchases("acc1").size(), 1, "uma compra só")
	var other := svc.start_purchase("acc1", StoreTestUtil.PRODUCT_OUTFIT, o["tx"]["platform"], o["tx"]["transaction_id"])
	check_eq(other["error"], "transacao_reutilizada", "transação de outro produto")


func test_owned_item_cannot_be_bought_again() -> void:
	var svc := StoreTestUtil.make(StoreTestUtil.new_dir())
	StoreTestUtil.buy(svc, plat, "acc1", StoreTestUtil.PRODUCT_EMOTE)
	var tx := plat.begin(StoreTestUtil.PRODUCT_EMOTE, 490)
	var res := svc.start_purchase("acc1", StoreTestUtil.PRODUCT_EMOTE, tx["platform"], tx["transaction_id"])
	check_eq(res["error"], "ja_possui", "bloqueia item possuído")
	check_eq(_state_of(svc.catalog_view("acc1"), StoreTestUtil.PRODUCT_EMOTE), "owned", "vitrine: possuído")
	# outra conta ainda pode comprar
	check(StoreTestUtil.buy(svc, plat, "acc2", StoreTestUtil.PRODUCT_EMOTE)["ok"], "outra conta compra")


func test_second_purchase_while_verifying_is_blocked() -> void:
	var svc := StoreTestUtil.make(StoreTestUtil.new_dir())
	StoreTestUtil.open(svc, plat, "acc1", StoreTestUtil.PRODUCT_EMOTE)
	var tx := plat.begin(StoreTestUtil.PRODUCT_EMOTE, 490)
	check_eq(svc.start_purchase("acc1", StoreTestUtil.PRODUCT_EMOTE, tx["platform"], tx["transaction_id"])["error"], "compra_em_andamento", "em andamento")


func test_cancel_keeps_inventory_and_blocks_late_confirmation() -> void:
	var svc := StoreTestUtil.make(StoreTestUtil.new_dir())
	var before := svc.ctx.book.active("acc1").size()
	var o := StoreTestUtil.open(svc, plat, "acc1", StoreTestUtil.PRODUCT_TRACK)
	var res := svc.handle_notice(plat.cancel(o["tx"]))
	check(res["ok"] and res["state"] == "cancelled", "cancelou")
	check_eq(svc.ctx.book.active("acc1").size(), before, "inventário igual")
	check(not svc.owns("acc1", StoreTestUtil.PRODUCT_TRACK), "sem licença")
	check_eq(svc.handle_notice(plat.confirm(o["tx"]))["error"], "compra_cancelada", "confirmação tardia recusada")
	check(svc.handle_notice(plat.cancel(o["tx"]))["duplicate"], "cancelar de novo é duplicado")
	check_eq(svc.receipts("acc1").size(), 0, "sem recibo")


func test_cancel_after_delivery_does_not_touch_inventory() -> void:
	var svc := StoreTestUtil.make(StoreTestUtil.new_dir())
	var o := StoreTestUtil.open(svc, plat, "acc1", StoreTestUtil.PRODUCT_EMOTE)
	svc.handle_notice(plat.confirm(o["tx"]))
	check_eq(svc.handle_notice(plat.cancel(o["tx"]))["error"], "ja_entregue", "cancelar entregue")
	check(svc.owns("acc1", StoreTestUtil.PRODUCT_EMOTE), "licença continua")


func test_refund_revokes_only_matching_license_and_reverts_visual() -> void:
	var svc := StoreTestUtil.make(StoreTestUtil.new_dir())
	var emote := StoreTestUtil.open(svc, plat, "acc1", StoreTestUtil.PRODUCT_EMOTE)
	svc.handle_notice(plat.confirm(emote["tx"]))
	var outfit := StoreTestUtil.open(svc, plat, "acc1", StoreTestUtil.PRODUCT_OUTFIT)
	svc.handle_notice(plat.confirm(outfit["tx"]))
	svc.equip("acc1", StoreTestUtil.PRODUCT_EMOTE)
	svc.equip("acc1", StoreTestUtil.PRODUCT_OUTFIT)
	var res := svc.handle_notice(plat.refund(outfit["tx"]))
	check(res["ok"] and not res["duplicate"], "estornou")
	check(not svc.owns("acc1", StoreTestUtil.PRODUCT_OUTFIT), "traje revogado")
	check(svc.owns("acc1", StoreTestUtil.PRODUCT_EMOTE), "emote preservado")
	check_eq(res["reverted"].size(), 1, "visual voltou ao padrão")
	check_eq(res["notice"], StoreRules.REVERT_NOTICE, "aviso ao jogador")
	var visuals := svc.equipped_visuals("acc1")
	check(not visuals.has("outfit"), "traje não está mais equipado")
	check(visuals.has("emote"), "emote continua equipado")
	check(svc.handle_notice(plat.refund(outfit["tx"]))["duplicate"], "estorno repetido é duplicado")
	check_eq(svc.receipts("acc1").size(), 2, "recibos preservados")


func test_refund_of_unequipped_item_has_no_revert_notice() -> void:
	var svc := StoreTestUtil.make(StoreTestUtil.new_dir())
	var o := StoreTestUtil.open(svc, plat, "acc1", StoreTestUtil.PRODUCT_EMOTE)
	svc.handle_notice(plat.confirm(o["tx"]))
	var res := svc.handle_notice(plat.refund(o["tx"]))
	check_eq(res["notice"], "", "sem aviso quando não estava equipado")


func test_revocation_is_a_new_record_and_nothing_is_overwritten() -> void:
	var svc := StoreTestUtil.make(StoreTestUtil.new_dir())
	var o := StoreTestUtil.open(svc, plat, "acc1", StoreTestUtil.PRODUCT_EMOTE)
	svc.handle_notice(plat.confirm(o["tx"]))
	var ent_key: String = svc.purchase(o["tx"]["platform"], o["tx"]["transaction_id"])["entitlement_key"]
	var before := svc.ctx.repo.get_record(StoreRules.COL_ENTITLEMENT, ent_key)
	svc.handle_notice(plat.refund(o["tx"]))
	check_eq(svc.ctx.repo.get_record(StoreRules.COL_ENTITLEMENT, ent_key), before, "licença original intacta")
	check(svc.ctx.repo.has_record(StoreRules.COL_REVOCATION, ent_key), "revogação é registro novo")
	var tx2 := plat.begin(StoreTestUtil.PRODUCT_EMOTE, 490)
	check(svc.start_purchase("acc1", StoreTestUtil.PRODUCT_EMOTE, tx2["platform"], tx2["transaction_id"])["ok"], "pode recomprar após estorno")


func test_tampered_or_mismatched_notice_is_rejected() -> void:
	var svc := StoreTestUtil.make(StoreTestUtil.new_dir())
	var o := StoreTestUtil.open(svc, plat, "acc1", StoreTestUtil.PRODUCT_OUTFIT)
	var forged: Dictionary = plat.confirm(o["tx"]).duplicate()
	forged["amount_cents"] = 1
	check_eq(svc.handle_notice(forged)["error"], "assinatura_invalida", "valor adulterado")
	var cheaper: Dictionary = o["tx"].duplicate()
	cheaper["amount_cents"] = 1
	check_eq(svc.handle_notice(plat.confirm(cheaper))["error"], "aviso_divergente", "valor assinado mas diferente do pedido")
	var unknown := plat.begin(StoreTestUtil.PRODUCT_EMOTE, 490)
	check_eq(svc.handle_notice(plat.confirm(unknown))["error"], "compra_desconhecida", "transação sem pedido")
	check(not svc.owns("acc1", StoreTestUtil.PRODUCT_OUTFIT), "nada entregue")


func test_equip_requires_license() -> void:
	var svc := StoreTestUtil.make(StoreTestUtil.new_dir())
	check_eq(svc.equip("acc1", StoreTestUtil.PRODUCT_EMOTE)["error"], "sem_licenca", "sem licença")
	StoreTestUtil.buy(svc, plat, "acc1", StoreTestUtil.PRODUCT_EMOTE)
	check(svc.equip("acc1", StoreTestUtil.PRODUCT_EMOTE)["ok"], "equipa")
	check_eq(svc.equipped_visuals("acc1")["emote"]["id"], StoreTestUtil.PRODUCT_EMOTE, "equipado")
	check(svc.unequip("acc1", "emote")["ok"], "desequipa")
	check_eq(svc.equip("acc1", "passe_estacao")["error"], "item_nao_equipavel", "passe não equipa")


func test_store_off_keeps_game_working_without_store() -> void:
	var svc := StoreTestUtil.make(StoreTestUtil.new_dir())
	var bought := StoreTestUtil.open(svc, plat, "acc1", StoreTestUtil.PRODUCT_EMOTE)
	svc.handle_notice(plat.confirm(bought["tx"]))
	svc.equip("acc1", StoreTestUtil.PRODUCT_EMOTE)
	svc.ctx.enabled = false
	check_eq(_state_of(svc.catalog_view("acc1"), StoreTestUtil.PRODUCT_OUTFIT), "unavailable", "vitrine indisponível")
	var tx := plat.begin(StoreTestUtil.PRODUCT_OUTFIT, 2990)
	check_eq(svc.start_purchase("acc1", StoreTestUtil.PRODUCT_OUTFIT, tx["platform"], tx["transaction_id"])["error"], "loja_desligada", "não vende")
	check(svc.owns("acc1", StoreTestUtil.PRODUCT_EMOTE), "licenças continuam válidas")
	check(svc.equipped_visuals("acc1").has("emote"), "visual continua")
	var xp := svc.passe.add_xp("acc1", 400, "e1")
	check(xp["ok"] and xp.get("skipped", false), "passe não conta XP com loja desligada")
	# o jogo da progressão segue normal
	var prog := svc.ctx.progression
	check(prog.deliver_stage(ProgTestUtil.stage("r1", "templo"))["ok"], "progressão funciona sem loja")


func test_catalog_flag_off_loads_disabled() -> void:
	var c := StoreCatalog.from_dict({"store_enabled": false, "products": [], "season": {}})
	var ctx := StoreContext.new(PersistStore.new(StoreTestUtil.new_dir()), c)
	check(not ctx.enabled, "flag global do catálogo desliga")


func _state_of(view: Array, id: String) -> String:
	for v: Dictionary in view:
		if v["id"] == id:
			return String(v["state"])
	return "?"
