class_name ComboSet
extends RefCounted
## Combos de uma afinidade, lidos de shared/data/combos/<afinidade>.json. Servidor e previsão leem o
## mesmo arquivo: corrente de golpes (2 a 4), variações (aéreo, dash e contra-golpe) e as regras da
## afinidade (janelas, corte da recarga e bônus de técnica). Ver 04-Combate, "Combos por afinidade".

const DATA_DIR := "res://shared/data/combos/"
const AFFINITIES: Array[String] = ["vendaval", "mare", "brasa"]
const RULE_KEYS: Array[String] = ["counter_window", "dash_follow_window", "mark_explode_coef",
	"technique_lock_cut", "technique_bonus"]
const CHAIN_MAX := 4

static var _cache: Dictionary = {}

var affinity := ""
var display_name := ""
var chain: Array[ComboMove] = []
var air: ComboMove
var dash: ComboMove
var counter: ComboMove
var counter_window := 0.0          # s depois do rolamento que esquivou de fato
var dash_follow_window := 0.0      # s depois do dash em que o golpe ainda é o de dash
var mark_explode_coef := 0.0       # coeficiente do estouro da marca de Brasa (0 = sem marca)
var technique_lock_cut := 0.0      # s tirados da recarga do básico quando uma técnica sai na janela
var technique_bonus := 0.0         # fração a mais no próximo golpe depois dessa técnica


## Combo da afinidade (cacheado). null se a afinidade não existe ou o arquivo está errado.
static func load_affinity(aff: String) -> ComboSet:
	if not aff in AFFINITIES:
		return null
	if _cache.has(aff):
		return _cache[aff]
	var text := FileAccess.get_file_as_string(DATA_DIR + aff + ".json")
	var parsed: Variant = JSON.parse_string(text) if text != "" else null
	if not parsed is Dictionary:
		push_error("ComboSet: arquivo de combo ilegível para %s" % aff)
		_cache[aff] = null
		return null
	var res := parse(parsed as Dictionary)
	if res["set"] == null:
		push_error("ComboSet %s: %s" % [aff, res["error"]])
	_cache[aff] = res["set"]
	return res["set"] as ComboSet


## Monta o combo a partir do dicionário do JSON. Devolve {set, error}.
static func parse(data: Dictionary) -> Dictionary:
	for key in ["affinity", "rules", "chain", "air", "dash", "counter"]:
		if not data.has(key):
			return _fail("falta %s" % key)
	var rules: Dictionary = data["rules"]
	for key in RULE_KEYS:
		if not rules.has(key):
			return _fail("regra %s" % key)
	var combo := ComboSet.new()
	combo.affinity = str(data["affinity"])
	combo.display_name = str(data.get("name", combo.affinity))
	if typeof(data.get("chain")) != TYPE_ARRAY:
		return _fail("chain precisa ser uma lista")
	var steps: Array = data["chain"]
	if steps.is_empty() or steps.size() > CHAIN_MAX:
		return _fail("corrente com %d golpes (de 1 a %d)" % [steps.size(), CHAIN_MAX])
	for item in steps:
		if not item is Dictionary:
			return _fail("golpe da corrente precisa ser um objeto")
		var step := ComboMove.parse(item as Dictionary)
		if str(step["error"]) != "":
			return _fail("golpe da corrente: %s" % step["error"])
		combo.chain.append(step["move"])
	var variants := {"air": data["air"], "dash": data["dash"], "counter": data["counter"]}
	for kind in variants:
		if not variants[kind] is Dictionary:
			return _fail("%s precisa ser um objeto" % kind)
		var res := ComboMove.parse(variants[kind] as Dictionary)
		if str(res["error"]) != "":
			return _fail("%s: %s" % [kind, res["error"]])
		combo.set_variant(str(kind), res["move"] as ComboMove)
	combo.counter_window = float(rules["counter_window"])
	combo.dash_follow_window = float(rules["dash_follow_window"])
	combo.mark_explode_coef = float(rules["mark_explode_coef"])
	combo.technique_lock_cut = float(rules["technique_lock_cut"])
	combo.technique_bonus = float(rules["technique_bonus"])
	return {"set": combo, "error": ""}


func set_variant(kind: String, move: ComboMove) -> void:
	match kind:
		"air":
			air = move
		"dash":
			dash = move
		"counter":
			counter = move


static func _fail(message: String) -> Dictionary:
	return {"set": null, "error": message}
