class_name LoadoutService
extends RefCounted
## Ficha de equipamento e escolhas do personagem: técnicas, passivas, escolas e peças.
## Trocas de técnica/passiva/escola só no porto (flag `at_port` vem de quem chama).
## Bancada (melhorar/desmontar) só a partir do nível 5.
## Cada operação grava personagem, ficha e livro-razão numa única escrita.

var _repo: PersistRepository


func _init(repo: PersistRepository) -> void:
	_repo = repo


# --- Ficha nova e utilitários puros ---

static func new_loadout(character_id: String, school: String) -> Dictionary:
	var techniques: Array = []
	for i in range(1, ProgressionRules.TECHNIQUE_BASE_COUNT + 1):
		techniques.append(ProgressionRules.technique_id(school, i))
	return {"character_id": character_id, "primary_school": school, "techniques": techniques,
		"choices": {}, "inventory": [], "equipped": {}, "best_grade": {}, "piece_rotation": 0,
		"dismantled": []}


## Sorteia (com semente derivada da chave da entrega) uma peça pessoal em rodízio de espaço
## e a coloca no inventário. Muda `loadout` e devolve a peça.
static func grant_piece(loadout: Dictionary, key: String) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = key.hash()
	var slot: String = EquipmentRules.SLOTS[int(loadout["piece_rotation"]) % EquipmentRules.SLOTS.size()]
	loadout["piece_rotation"] = int(loadout["piece_rotation"]) + 1
	var piece := EquipmentRules.make_piece("peca:" + key, slot, EquipmentRules.roll_grade(rng))
	var inventory: Array = loadout["inventory"]
	inventory.append(piece)
	_note_best_grade(loadout, piece)
	return piece.duplicate()


## Ao subir de nível, técnicas recém-liberadas da escola principal ocupam espaços vazios.
static func fill_new_techniques(loadout: Dictionary, old_level: int, new_level: int) -> void:
	if new_level <= old_level:
		return
	var techniques: Array = loadout["techniques"]
	var slots := ProgressionRules.technique_count_unlocked(new_level)
	for i in range(1, slots + 1):
		var id := ProgressionRules.technique_id(loadout["primary_school"], i)
		if techniques.size() < slots and id not in techniques:
			techniques.append(id)


static func _note_best_grade(loadout: Dictionary, piece: Dictionary) -> void:
	var best: Dictionary = loadout["best_grade"]
	var slot: String = piece["slot"]
	if EquipmentRules.grade_index(piece["grade"]) > EquipmentRules.grade_index(String(best.get(slot, ""))):
		best[slot] = piece["grade"]


## Escolhas já liberadas pelo nível e ainda não feitas.
func pending_choices(character: Dictionary, loadout: Dictionary) -> Array:
	var out: Array = []
	var chosen: Dictionary = loadout["choices"]
	for slot: String in ProgressionRules.CHOICE_SLOTS:
		var info: Dictionary = ProgressionRules.CHOICE_SLOTS[slot]
		if int(character["level"]) >= int(info["level"]) and not chosen.has(slot):
			out.append({"slot": slot, "options": info["options"]})
	return out


## Atributos finais: nível + peças equipadas + passivas. {hp_max, poder, defesa, mana_max, vigor_max}.
func stats(character: Dictionary, loadout: Dictionary) -> Dictionary:
	var level := int(character["level"])
	var equipped: Array = []
	var inventory: Array = loadout["inventory"]
	var equipped_ids: Dictionary = loadout["equipped"]
	for piece: Dictionary in inventory:
		if equipped_ids.get(piece["slot"], "") == piece["id"]:
			equipped.append(piece)
	var bonus := EquipmentRules.total_bonus(equipped)
	var choices: Dictionary = loadout["choices"]
	return {
		"hp_max": ProgressionCurve.hp_max(level),
		"poder": ProgressionCurve.power(level) + float(bonus["poder"]),
		"defesa": float(bonus["defesa"]),
		"mana_max": GameConst.BASE_MANA + float(bonus["mana"]) + (10.0 if choices.get("passiva_1", "") == "mana_10" else 0.0),
		"vigor_max": GameConst.BASE_STAMINA + (10.0 if choices.get("passiva_1", "") == "vigor_10" else 0.0),
	}


# --- Escolhas e técnicas (só no porto) ---

func set_choice(character_id: String, slot: String, option: String, at_port: bool) -> Dictionary:
	var ctx := _load(character_id)
	if not ctx["ok"]:
		return ctx
	if not at_port:
		return _err("fora_do_porto")
	if not ProgressionRules.CHOICE_SLOTS.has(slot):
		return _err("escolha_invalida")
	var info: Dictionary = ProgressionRules.CHOICE_SLOTS[slot]
	var character: Dictionary = ctx["character"]
	var loadout: Dictionary = ctx["loadout"]
	if int(character["level"]) < int(info["level"]):
		return _err("nivel_insuficiente")
	if option not in info["options"]:
		return _err("opcao_invalida")
	var choices: Dictionary = loadout["choices"]
	if slot.begins_with("escola_") and _school_taken(loadout, slot, option):
		return _err("escola_repetida")
	choices[slot] = option
	_prune_techniques(loadout)
	return _save(character, loadout, [])


func set_techniques(character_id: String, technique_ids: Array, at_port: bool) -> Dictionary:
	var ctx := _load(character_id)
	if not ctx["ok"]:
		return ctx
	if not at_port:
		return _err("fora_do_porto")
	var character: Dictionary = ctx["character"]
	var loadout: Dictionary = ctx["loadout"]
	var problem := _check_techniques(technique_ids, int(character["level"]), loadout)
	if problem != "":
		return _err(problem)
	loadout["techniques"] = technique_ids.duplicate()
	return _save(character, loadout, [])


## Troca a escola principal por uma já disponível (a principal, a 2ª no 15 ou a 3ª no 20).
func switch_primary(character_id: String, school: String, at_port: bool) -> Dictionary:
	var ctx := _load(character_id)
	if not ctx["ok"]:
		return ctx
	if not at_port:
		return _err("fora_do_porto")
	var character: Dictionary = ctx["character"]
	var loadout: Dictionary = ctx["loadout"]
	if school not in _available_schools(int(character["level"]), loadout):
		return _err("escola_indisponivel")
	loadout["primary_school"] = school
	var techniques: Array = []
	for i in range(1, ProgressionRules.technique_count_unlocked(int(character["level"])) + 1):
		techniques.append(ProgressionRules.technique_id(school, i))
	loadout["techniques"] = techniques
	return _save(character, loadout, [])


# --- Equipamento ---

## Equipa uma peça livre do inventário no espaço dela (a anterior volta a ficar livre).
func equip(character_id: String, piece_id: String) -> Dictionary:
	var ctx := _load(character_id)
	if not ctx["ok"]:
		return ctx
	var loadout: Dictionary = ctx["loadout"]
	var piece := _find_piece(loadout, piece_id)
	if piece.is_empty():
		return _err("peca_desconhecida")
	var equipped: Dictionary = loadout["equipped"]
	equipped[piece["slot"]] = piece_id
	return _save(ctx["character"], loadout, [])


func unequip(character_id: String, slot: String) -> Dictionary:
	var ctx := _load(character_id)
	if not ctx["ok"]:
		return ctx
	var loadout: Dictionary = ctx["loadout"]
	var equipped: Dictionary = loadout["equipped"]
	if not equipped.has(slot):
		return _err("espaco_vazio")
	equipped.erase(slot)
	return _save(ctx["character"], loadout, [])


## Desmonta peça livre em fragmentos. Peça equipada é negada; peça livre exige confirmed=true.
func dismantle(character_id: String, piece_id: String, confirmed: bool) -> Dictionary:
	var ctx := _load(character_id)
	if not ctx["ok"]:
		return ctx
	var character: Dictionary = ctx["character"]
	var loadout: Dictionary = ctx["loadout"]
	if not ProgressionRules.bench_unlocked(int(character["level"])):
		return _err("bancada_bloqueada")
	var piece := _find_piece(loadout, piece_id)
	if piece.is_empty():
		return _err("peca_desconhecida")
	var equipped: Dictionary = loadout["equipped"]
	if equipped.get(piece["slot"], "") == piece_id:
		return _err("peca_equipada")
	if not confirmed:
		return _err("confirmacao_necessaria")
	var gain := EquipmentRules.dismantle_yield(piece["grade"])
	var inventory: Array = loadout["inventory"]
	inventory.erase(piece)
	var archived: Array = loadout["dismantled"]
	archived.append(piece)
	var balances: Dictionary = character["balances"]
	balances["fragmentos"] = int(balances["fragmentos"]) + gain
	var id := "desmontar:%s:%s" % [character_id, piece_id]
	var entry := ProgressionService._ledger_entry(id, character_id, character["account_id"], "fragmentos", gain, "desmontar")
	var res := _save(character, loadout, [PersistRepository.insert_op(PersistRepository.LEDGER, id, entry)])
	if res["ok"]:
		res["fragmentos"] = gain
	return res


## Sobe a peça um grau, cobrando conchas e fragmentos. Valida o saldo antes de gravar.
func upgrade(character_id: String, piece_id: String) -> Dictionary:
	var ctx := _load(character_id)
	if not ctx["ok"]:
		return ctx
	var character: Dictionary = ctx["character"]
	var loadout: Dictionary = ctx["loadout"]
	if not ProgressionRules.bench_unlocked(int(character["level"])):
		return _err("bancada_bloqueada")
	var piece := _find_piece(loadout, piece_id)
	if piece.is_empty():
		return _err("peca_desconhecida")
	var cost := EquipmentRules.upgrade_cost(piece["grade"])
	if cost.is_empty():
		return _err("grau_maximo")
	var balances: Dictionary = character["balances"]
	for currency: String in cost:
		if int(balances[currency]) < int(cost[currency]):
			return _err("saldo_insuficiente")
	var from_grade: String = piece["grade"]
	var ops: Array = []
	for currency: String in cost:
		balances[currency] = int(balances[currency]) - int(cost[currency])
		var id := "melhoria:%s:%s:%s:%s" % [character_id, piece_id, from_grade, currency]
		ops.append(PersistRepository.insert_op(PersistRepository.LEDGER, id, ProgressionService._ledger_entry(
			id, character_id, character["account_id"], currency, -int(cost[currency]), "melhoria")))
	piece["grade"] = EquipmentRules.GRADES[EquipmentRules.grade_index(from_grade) + 1]
	_replace_piece(loadout, piece)
	_note_best_grade(loadout, piece)
	var res := _save(character, loadout, ops)
	if res["ok"]:
		res["piece"] = piece
	return res


# --- Internos ---

func _load(character_id: String) -> Dictionary:
	var character := _repo.get_record(PersistRepository.CHARACTER, character_id)
	var loadout := _repo.get_record(PersistRepository.LOADOUT, character_id)
	if character.is_empty() or loadout.is_empty():
		return _err("personagem_desconhecido")
	return {"ok": true, "character": character, "loadout": loadout}


func _save(character: Dictionary, loadout: Dictionary, extra_ops: Array) -> Dictionary:
	var ops: Array = [
		PersistRepository.upsert_op(PersistRepository.CHARACTER, character["id"], character),
		PersistRepository.upsert_op(PersistRepository.LOADOUT, character["id"], loadout),
	]
	ops.append_array(extra_ops)
	var res := _repo.commit(ops)
	if not res["ok"]:
		return _err(String(res["error"]))
	return {"ok": true, "error": "", "balances": character["balances"], "loadout": loadout}


static func _err(code: String) -> Dictionary:
	return {"ok": false, "error": code}


func _find_piece(loadout: Dictionary, piece_id: String) -> Dictionary:
	for piece: Dictionary in loadout["inventory"]:
		if piece["id"] == piece_id:
			return piece.duplicate()
	return {}


func _replace_piece(loadout: Dictionary, piece: Dictionary) -> void:
	var inventory: Array = loadout["inventory"]
	for i in inventory.size():
		var existing: Dictionary = inventory[i]
		if existing["id"] == piece["id"]:
			inventory[i] = piece


func _available_schools(level: int, loadout: Dictionary) -> Array:
	var out: Array = [loadout["primary_school"]]
	var choices: Dictionary = loadout["choices"]
	for slot in ["escola_2", "escola_3"]:
		var info: Dictionary = ProgressionRules.CHOICE_SLOTS[slot]
		if level >= int(info["level"]) and choices.has(slot):
			out.append(choices[slot])
	return out


func _school_taken(loadout: Dictionary, slot: String, school: String) -> bool:
	if school == loadout["primary_school"]:
		return true
	var choices: Dictionary = loadout["choices"]
	for other in ["escola_2", "escola_3"]:
		if other != slot and choices.get(other, "") == school:
			return true
	return false


## Remove técnicas de escolas que deixaram de estar disponíveis.
func _prune_techniques(loadout: Dictionary) -> void:
	var schools := _available_schools(ProgressionCurve.MAX_LEVEL, loadout)
	var kept: Array = []
	for id: String in loadout["techniques"]:
		if id.rsplit("_", true, 1)[0] in schools:
			kept.append(id)
	loadout["techniques"] = kept


func _check_techniques(ids: Array, level: int, loadout: Dictionary) -> String:
	if ids.size() > ProgressionRules.technique_count_unlocked(level):
		return "acima_do_limite"
	var schools := _available_schools(level, loadout)
	var per_school := {}
	for id: String in ids:
		if ids.count(id) > 1:
			return "tecnica_duplicada"
		var parts := id.rsplit("_", true, 1)
		var school: String = parts[0]
		var index := int(parts[1]) if parts.size() == 2 and parts[1].is_valid_int() else 0
		if school not in schools or index < 1 or index > ProgressionRules.TECHNIQUES_PER_SCHOOL:
			return "tecnica_invalida"
		var allowed := ProgressionRules.technique_count_unlocked(level) if school == loadout["primary_school"] \
			else ProgressionRules.TECHNIQUES_PER_SCHOOL
		if index > allowed:
			return "tecnica_bloqueada"
		per_school[school] = int(per_school.get(school, 0)) + 1
		if school != loadout["primary_school"] and int(per_school[school]) > ProgressionRules.SECONDARY_SCHOOL_MAX_EQUIPPED:
			return "limite_escola_secundaria"
	return ""
