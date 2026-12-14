class_name StoreCatalog
extends RefCounted
## Catálogo simulado: produtos da loja e prêmios do passe. Carrega o JSON de dados,
## valida (nenhum item altera regra de jogo) e responde buscas por id.

const DEFAULT_PATH := "res://shared/data/store/catalog.json"

var store_enabled := true
var products: Array[Dictionary] = []
var season: Dictionary = {}
var _items: Dictionary = {}  # id -> item (produtos e prêmios)
var _rewards: Array[Dictionary] = []  # prêmios do passe, ordenados por patamar


static func load_default() -> StoreCatalog:
	return load_file(DEFAULT_PATH)


static func load_file(path: String) -> StoreCatalog:
	var text := FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary):
		push_error("StoreCatalog: JSON ilegível em %s" % path)
		return StoreCatalog.new()
	return from_dict(parsed)


static func from_dict(data: Dictionary) -> StoreCatalog:
	var c := StoreCatalog.new()
	c.store_enabled = bool(data.get("store_enabled", true))
	for p: Variant in data.get("products", []):
		var item: Dictionary = p
		item["price_cents"] = int(item.get("price_cents", 0))
		c.products.append(item)
		c._items[String(item["id"])] = item
	var season_data: Variant = data.get("season", {})
	c.season = season_data if season_data is Dictionary else {}
	c._build_rewards()
	return c


func item(item_id: String) -> Dictionary:
	return _items.get(item_id, {})


func has_item(item_id: String) -> bool:
	return _items.has(item_id)


func rewards() -> Array[Dictionary]:
	return _rewards


## Prêmio do patamar na trilha ("free"/"premium"), ou {}.
func reward(tier: int, track: String) -> Dictionary:
	return item(reward_id(tier, track))


func reward_id(tier: int, track: String) -> String:
	return "%s_%s_%02d" % [season.get("id", "t"), "free" if track == StoreRules.TRACK_FREE else "prem", tier]


func tier_count() -> int:
	return int(season.get("tiers", 0))


func xp_per_tier() -> int:
	return int(season.get("xp_per_tier", 1000))


func total_pass_xp() -> int:
	return tier_count() * xp_per_tier()


func stage_xp(stage: String) -> int:
	var table: Dictionary = season.get("stage_xp", {})
	return int(table.get(stage, 0))


## XP de uma travessia completa (templo + ponte).
func crossing_xp() -> int:
	var total := 0
	var table: Dictionary = season.get("stage_xp", {})
	for stage: String in table:
		total += int(table[stage])
	return total


## Desafios + travessias necessárias fecham a trilha? (conferência do GDD: 8×2000 + 85×400 = 50.000)
func season_xp_budget() -> int:
	var ch: Dictionary = season.get("challenges", {})
	return int(ch.get("count", 0)) * int(ch.get("xp", 0)) + int(season.get("crossings_to_complete", 0)) * crossing_xp()


## Lista de problemas do catálogo. Vazia = válido.
func validate() -> Array[String]:
	var problems: Array[String] = []
	for it: Dictionary in _items.values():
		var id := String(it.get("id", "?"))
		for key: String in StoreRules.FORBIDDEN_EFFECT_KEYS:
			if it.has(key):
				problems.append("%s declara efeito proibido '%s'" % [id, key])
		if it.has("effects") and not (it["effects"] is Dictionary and (it["effects"] as Dictionary).is_empty()):
			problems.append("%s declara efeitos de jogo" % id)
		if int(it.get("price_cents", 0)) < 0:
			problems.append("%s com preço negativo" % id)
	if _rewards.size() != tier_count() * 2:
		problems.append("prêmios do passe incompletos: %d" % _rewards.size())
	return problems


func _build_rewards() -> void:
	var named: Dictionary = {}
	for r: Variant in season.get("named_rewards", []):
		var rd: Dictionary = r
		named["%d:%s" % [int(rd["tier"]), String(rd["track"])]] = rd
	for tier in range(1, tier_count() + 1):
		for track in [StoreRules.TRACK_FREE, StoreRules.TRACK_PREMIUM]:
			_add_reward(tier, track, named)
	_rewards.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["tier"]) < int(b["tier"]))


func _add_reward(tier: int, track: String, named: Dictionary) -> void:
	var base: Dictionary = named.get("%d:%s" % [tier, track], {})
	if base.is_empty():
		var fillers: Array = season.get("filler_free" if track == StoreRules.TRACK_FREE else "filler_premium", [])
		if fillers.is_empty():
			return
		var f: Dictionary = fillers[(tier - 1) % fillers.size()]
		base = {"kind": f["kind"], "slot": f["slot"], "name": "%s %d" % [f["name"], tier]}
	var id := reward_id(tier, track)
	var it := {"id": id, "kind": base["kind"], "slot": base["slot"], "name": base["name"],
		"tier": tier, "track": track, "price_cents": 0, "includes": [], "reward": true}
	_items[id] = it
	_rewards.append(it)
