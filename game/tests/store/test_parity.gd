extends TestCase
## Paridade: nenhum item da loja altera regra de jogo. Conta gratuita e premium com o mesmo
## equipamento têm atributos idênticos.

var plat := SimPlatform.new()


func _equip_same_piece(svc: StoreService, char_id: String) -> void:
	# Mesma peça nos dois personagens (dado de teste na pasta própria).
	var loadout := svc.ctx.repo.get_record(PersistRepository.LOADOUT, char_id)
	var inventory: Array = loadout["inventory"]
	inventory.append(EquipmentRules.make_piece("peca_igual", "foco", "raro"))
	var equipped: Dictionary = loadout["equipped"]
	equipped["foco"] = "peca_igual"
	svc.ctx.repo.commit([PersistRepository.upsert_op(PersistRepository.LOADOUT, char_id, loadout)])


func test_free_and_premium_accounts_have_identical_stats() -> void:
	var svc := StoreTestUtil.make(StoreTestUtil.new_dir())
	_equip_same_piece(svc, "c1")
	_equip_same_piece(svc, "c2")
	# acc1 vira premium e usa tudo da loja; acc2 fica gratuita e sem nada
	StoreTestUtil.buy(svc, plat, "acc1", "passe_estacao")
	for id in [StoreTestUtil.PRODUCT_EMOTE, StoreTestUtil.PRODUCT_OUTFIT, StoreTestUtil.PRODUCT_TRACK]:
		StoreTestUtil.buy(svc, plat, "acc1", id)
		svc.equip("acc1", id)
	svc.passe.add_xp("acc1", 20000, "x")
	svc.equip("acc1", "t1_prem_20")
	var s1: Dictionary = svc.ctx.progression.summary("c1")["character"]
	var s2: Dictionary = svc.ctx.progression.summary("c2")["character"]
	check_eq(s1["stats"], s2["stats"], "atributos idênticos")
	check_eq(s1["level"], s2["level"], "mesmo nível")
	check_eq(s1["xp"], s2["xp"], "mesmo XP de personagem")
	check_eq(s1["balances"], s2["balances"], "mesmas moedas")
	check_eq(s1["bench"], s2["bench"], "mesma bancada")


func test_cosmetics_never_touch_loadout_or_character_records() -> void:
	var svc := StoreTestUtil.make(StoreTestUtil.new_dir())
	_equip_same_piece(svc, "c1")
	var loadout_before := svc.ctx.repo.get_record(PersistRepository.LOADOUT, "c1")
	var character_before := svc.ctx.repo.get_record(PersistRepository.CHARACTER, "c1")
	StoreTestUtil.buy(svc, plat, "acc1", StoreTestUtil.PRODUCT_OUTFIT)
	svc.equip("acc1", StoreTestUtil.PRODUCT_OUTFIT)
	check_eq(svc.ctx.repo.get_record(PersistRepository.LOADOUT, "c1"), loadout_before, "ficha igual")
	check_eq(svc.ctx.repo.get_record(PersistRepository.CHARACTER, "c1"), character_before, "personagem igual")


func test_every_catalog_item_is_purely_visual() -> void:
	var c := StoreCatalog.load_default()
	check_eq(c.validate(), [], "catálogo sem efeito de jogo")
	for it: Dictionary in c.rewards():
		for key in StoreRules.FORBIDDEN_EFFECT_KEYS:
			check(not it.has(key), "%s não tem '%s'" % [it["id"], key])
	for p in c.products:
		for key in StoreRules.FORBIDDEN_EFFECT_KEYS:
			check(not p.has(key), "%s não tem '%s'" % [p["id"], key])
	var forbidden_source := FileAccess.get_file_as_string("res://shared/data/store/catalog.json")
	check(not forbidden_source.contains("\"dano\""), "JSON sem chave de dano")
