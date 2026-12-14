extends TestCase
## Catálogo simulado, preços e contas do passe.


func test_catalog_loads_valid_with_flag_on() -> void:
	var c := StoreCatalog.load_default()
	check_eq(c.validate(), [], "catálogo sem problemas")
	check(c.store_enabled, "loja ligada por padrão")


func test_has_emote_outfit_track_with_final_price_in_reais() -> void:
	var c := StoreCatalog.load_default()
	check_eq(StoreRules.format_brl(int(c.item("aceno_do_cais")["price_cents"])), "R$ 4,90", "emote")
	check_eq(StoreRules.format_brl(int(c.item("traje_de_cartografo")["price_cents"])), "R$ 29,90", "traje")
	check_eq(c.item("trilha_mare_calma")["kind"], "track", "trilha")
	check_eq(StoreRules.format_brl(int(c.item("passe_estacao")["price_cents"])), "R$ 24,90", "passe")
	check_eq((c.item("traje_de_cartografo")["includes"] as Array).size(), 4, "peças incluídas do traje")


func test_item_with_gameplay_effect_is_rejected() -> void:
	var c := StoreCatalog.from_dict({"products": [
		{"id": "x", "kind": "outfit", "slot": "outfit", "name": "X", "price_cents": 100, "dano": 5}],
		"season": {}})
	check(not c.validate().is_empty(), "efeito de dano deve reprovar")
	var d := StoreCatalog.from_dict({"products": [
		{"id": "y", "kind": "outfit", "slot": "outfit", "name": "Y", "price_cents": 100, "effects": {"speed": 1}}],
		"season": {}})
	check(not d.validate().is_empty(), "bloco effects não vazio deve reprovar")


func test_season_numbers_match_the_gdd() -> void:
	var c := StoreCatalog.load_default()
	check_eq(c.tier_count(), 50, "patamares")
	check_eq(c.xp_per_tier(), 1000, "XP por patamar")
	check_eq(c.stage_xp("templo"), 160, "templo")
	check_eq(c.stage_xp("ponte"), 240, "ponte")
	check_eq(c.crossing_xp(), 400, "travessia")
	check_eq(c.season_xp_budget(), 50000, "8×2000 + 85×400")
	check_eq(c.total_pass_xp(), 50000, "total da trilha")
	check_eq(c.rewards().size(), 100, "50 patamares × 2 trilhas")


func test_named_rewards_follow_the_table() -> void:
	var c := StoreCatalog.load_default()
	check_eq(c.reward(1, "free")["name"], "Emote saudação", "1 gratuito")
	check_eq(c.reward(1, "premium")["name"], "Traje de aprendiz", "1 premium")
	check_eq(c.reward(20, "premium")["name"], "Pet caranguejo", "20 premium")
	check_eq(c.reward(50, "premium")["name"], "Despertar de coral", "50 premium")
	check(c.reward(7, "free")["name"] != "", "patamar comum tem conjunto identificado")


func test_money_and_local_time_formatting() -> void:
	check_eq(StoreRules.format_brl(2490), "R$ 24,90", "reais")
	check_eq(StoreRules.format_brl(5), "R$ 0,05", "centavos")
	# 2027-02-12 00:00 UTC em Brasília (-03:00) = 11/02/2027 21:00
	var end_utc := int(Time.get_unix_time_from_datetime_string("2027-02-12T00:00:00"))
	check_eq(StoreRules.format_local(end_utc, -180), "11/02/2027 21:00", "horário local")
