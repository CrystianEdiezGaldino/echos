class_name ProgressionService
extends RefCounted
## Fachada de Progressão para Missões e Núcleo. Trabalha sobre um PersistRepository.
##
## Conta (diário, passe, aparências) fica em ACCOUNT/JOURNAL; atributos por personagem
## ficam em CHARACTER (nível, XP, saldos) e LOADOUT (técnicas, passivas, equipamento).
## Entrega de etapa: deliver_stage()/deliver_group(). Leitura: summary().
## Escolhas, técnicas e equipamento: o objeto `loadouts` (LoadoutService).

const DEFAULT_SCHOOL := "mare"
const STARTING_BALANCES := {"conchas": 0, "fragmentos": 0}

var repo: PersistRepository
var outbox: RewardOutbox
var loadouts: LoadoutService


func _init(repository: PersistRepository) -> void:
	repo = repository
	outbox = RewardOutbox.new(repo, _build_reward)
	loadouts = LoadoutService.new(repo)


# --- Conta e personagem ---

## Cria a conta e o diário (idempotente).
func create_account(account_id: String) -> Dictionary:
	if account_id == "":
		return {"ok": false, "error": "conta_invalida"}
	if repo.has_record(PersistRepository.ACCOUNT, account_id):
		return {"ok": true, "created": false}
	var res := repo.commit([
		PersistRepository.insert_op(PersistRepository.ACCOUNT, account_id, {
			"id": account_id, "pass_xp": 0, "cosmetics": []}),
		PersistRepository.insert_op(PersistRepository.JOURNAL, account_id, {
			"account_id": account_id, "first_completion": {}, "first_ending": "",
			"endings": [], "first_bell_claimed": false}),
	])
	return {"ok": res["ok"], "created": res["ok"], "error": res["error"]}


## Cria personagem e ficha de equipamento (idempotente). Não altera um personagem existente.
func create_character(account_id: String, character_id: String, display_name: String,
		appearance: Dictionary = {}, school: String = DEFAULT_SCHOOL) -> Dictionary:
	if character_id == "" or character_id.contains(RewardOutbox.KEY_SEPARATOR):
		return {"ok": false, "error": "personagem_invalido"}
	if not repo.has_record(PersistRepository.ACCOUNT, account_id):
		return {"ok": false, "error": "conta_desconhecida"}
	if school not in ProgressionRules.SCHOOLS:
		return {"ok": false, "error": "escola_invalida"}
	if repo.has_record(PersistRepository.CHARACTER, character_id):
		return {"ok": true, "created": false}
	var res := repo.commit([
		PersistRepository.insert_op(PersistRepository.CHARACTER, character_id, {
			"id": character_id, "account_id": account_id, "name": display_name,
			"appearance": appearance, "level": 1, "xp": 0, "xp_capped": false,
			"balances": STARTING_BALANCES.duplicate()}),
		PersistRepository.insert_op(PersistRepository.LOADOUT, character_id,
			LoadoutService.new_loadout(character_id, school)),
	])
	return {"ok": res["ok"], "created": res["ok"], "error": res["error"]}


# --- Itens de missão ---

## Concede um item ao personagem uma única vez (chave personagem|item). Seguro para repetir:
## a segunda chamada devolve duplicate=true e não grava nada. Registro novo; nada se apaga.
## Resposta: {ok, created, duplicate, error}
func grant_item(character_id: String, item_id: String, run_id: String) -> Dictionary:
	if character_id == "" or item_id == "" or character_id.contains(RewardOutbox.KEY_SEPARATOR) \
			or item_id.contains(RewardOutbox.KEY_SEPARATOR):
		return {"ok": false, "created": false, "duplicate": false, "error": "item_invalido"}
	if not repo.has_record(PersistRepository.CHARACTER, character_id):
		return {"ok": false, "created": false, "duplicate": false, "error": "personagem_desconhecido"}
	var key := RewardOutbox.KEY_SEPARATOR.join([character_id, item_id])
	if repo.has_record(PersistRepository.ITEM, key):
		return {"ok": true, "created": false, "duplicate": true, "error": ""}
	var res := repo.commit([PersistRepository.insert_op(PersistRepository.ITEM, key, {
		"character_id": character_id, "item_id": item_id, "run_id": run_id})])
	return {"ok": res["ok"], "created": res["ok"], "duplicate": false, "error": res["error"]}


## Itens que o personagem já tem (para o resumo e para os testes de persistência).
func items_of(character_id: String) -> Array:
	var out: Array = []
	for rec: Dictionary in repo.list_records(PersistRepository.ITEM):
		if rec.get("character_id", "") == character_id:
			out.append(rec["item_id"])
	return out


# --- Entrega de etapa ---

## Entrega a conclusão de uma etapa para um personagem. Seguro para repetir.
## event: {run_id, stage ("templo"/"ponte"/"sino"), character_id, contribution, connected, within_reserve}
## Resposta: {ok, status ("applied"/"pending"), duplicate, key, result, error}
## result: {xp, conchas, fragmentos, piece, first_bell, level_before, level, xp_now, levels_gained,
##          xp_discarded, xp_capped, unlocked, balances}
func deliver_stage(event: Dictionary) -> Dictionary:
	return outbox.submit(event)


## Entrega a mesma etapa para vários participantes. participants: Array de
## {character_id, contribution, connected, within_reserve}. Retorna {character_id: resposta}.
func deliver_group(run_id: String, stage: String, participants: Array) -> Dictionary:
	var out := {}
	for p: Dictionary in participants:
		var event := p.duplicate()
		event["run_id"] = run_id
		event["stage"] = stage
		out[String(p.get("character_id", ""))] = deliver_stage(event)
	return out


## Aplica entregas que ficaram pendentes (chamar ao abrir o serviço e antes de ler o resumo).
func recover_pending() -> Array:
	return outbox.recover_pending()


# --- Leitura ---

## Resumo de um personagem: o que está confirmado, o que mudou na partida e o que aguarda.
func summary(character_id: String, run_id: String = "") -> Dictionary:
	var character := repo.get_record(PersistRepository.CHARACTER, character_id)
	if character.is_empty():
		return {"ok": false, "error": "personagem_desconhecido"}
	var loadout := repo.get_record(PersistRepository.LOADOUT, character_id)
	var account_id: String = character["account_id"]
	var level := int(character["level"])
	return {
		"ok": true,
		"character": {
			"id": character_id, "name": character["name"], "level": level, "xp": int(character["xp"]),
			"xp_to_next": ProgressionCurve.xp_to_next(level), "xp_capped": bool(character["xp_capped"]),
			"balances": character["balances"], "stats": loadouts.stats(character, loadout),
			"loadout": loadout, "pending_choices": loadouts.pending_choices(character, loadout),
			"bench": ProgressionRules.bench_unlocked(level),
		},
		"account": _account_view(account_id),
		"changes": _changes(character_id, run_id),
		"pending": outbox.pending_entries(character_id),
		"notices": ["xp_personagem_cessou"] if bool(character["xp_capped"]) else [],
	}


# --- Passe e diário (conta) ---

## XP de passe: independente do nível do personagem. event_id único evita pagar duas vezes.
func add_pass_xp(account_id: String, amount: int, event_id: String) -> Dictionary:
	var account := repo.get_record(PersistRepository.ACCOUNT, account_id)
	if account.is_empty() or amount <= 0 or event_id == "":
		return {"ok": false, "error": "pedido_invalido"}
	var ledger_id := "passe:%s:%s" % [account_id, event_id]
	if repo.has_record(PersistRepository.LEDGER, ledger_id):
		return {"ok": true, "duplicate": true, "pass_xp": int(account["pass_xp"])}
	account["pass_xp"] = int(account["pass_xp"]) + amount
	var res := repo.commit([
		PersistRepository.upsert_op(PersistRepository.ACCOUNT, account_id, account),
		PersistRepository.insert_op(PersistRepository.LEDGER, ledger_id, _ledger_entry(
			ledger_id, "", account_id, "passe_xp", amount, "passe")),
	])
	return {"ok": res["ok"], "duplicate": false, "pass_xp": int(account["pass_xp"]), "error": res["error"]}


## Registra a conclusão no diário. A primeira conclusão e o primeiro final nunca são trocados.
func record_completion(account_id: String, run_id: String, character_id: String, ending_id: String) -> Dictionary:
	var journal := repo.get_record(PersistRepository.JOURNAL, account_id)
	if journal.is_empty():
		return {"ok": false, "error": "conta_desconhecida"}
	if journal["first_completion"].is_empty():
		journal["first_completion"] = {"run_id": run_id, "character_id": character_id}
	if journal["first_ending"] == "" and ending_id != "":
		journal["first_ending"] = ending_id
	var endings: Array = journal["endings"]
	if ending_id != "" and ending_id not in endings:
		endings.append(ending_id)
	var res := repo.commit([PersistRepository.upsert_op(PersistRepository.JOURNAL, account_id, journal)])
	return {"ok": res["ok"], "journal": journal, "error": res["error"]}


# --- Cálculo da recompensa (construtor da fila) ---

func _build_reward(event: Dictionary) -> Dictionary:
	var char_id: String = event["character_id"]
	var character := repo.get_record(PersistRepository.CHARACTER, char_id)
	if character.is_empty():
		return _refuse("personagem_desconhecido")
	var base := ProgressionRules.stage_reward(String(event["stage"]))
	if base.is_empty():
		return _refuse("etapa_desconhecida")
	var loadout := repo.get_record(PersistRepository.LOADOUT, char_id)
	var key := RewardOutbox.make_key(event["run_id"], event["stage"], char_id)
	var ops: Array = []
	var xp := int(base["xp"])
	var first_bell := false
	if event["stage"] == ProgressionRules.STAGE_SINO:
		first_bell = _claim_first_bell(character["account_id"], ops)
		xp += ProgressionRules.FIRST_BELL_BONUS_XP if first_bell else 0
	var level_before := int(character["level"])
	var grown := ProgressionCurve.apply_xp(level_before, int(character["xp"]), xp)
	character["level"] = grown["level"]
	character["xp"] = grown["xp"]
	character["xp_capped"] = grown["capped"]
	var balances: Dictionary = character["balances"]
	balances["conchas"] = int(balances["conchas"]) + int(base["conchas"])
	balances["fragmentos"] = int(balances["fragmentos"]) + int(base["fragmentos"])
	var piece := {}
	if bool(base["piece"]):
		piece = LoadoutService.grant_piece(loadout, key)
	LoadoutService.fill_new_techniques(loadout, level_before, int(grown["level"]))
	ops.append(PersistRepository.upsert_op(PersistRepository.CHARACTER, char_id, character))
	ops.append(PersistRepository.upsert_op(PersistRepository.LOADOUT, char_id, loadout))
	ops.append_array(_reward_ledger(key, character, event, base, xp))
	return {"ok": true, "ops": ops, "result": {
		"xp": xp, "conchas": int(base["conchas"]), "fragmentos": int(base["fragmentos"]),
		"piece": piece, "first_bell": first_bell, "level_before": level_before,
		"level": int(grown["level"]), "xp_now": int(grown["xp"]), "levels_gained": int(grown["levels_gained"]),
		"xp_discarded": int(grown["discarded"]), "xp_capped": bool(grown["capped"]),
		"unlocked": ProgressionRules.unlock_notices(level_before, int(grown["level"])),
		"balances": balances.duplicate(),
	}}


func _refuse(error: String) -> Dictionary:
	return {"ok": false, "error": error, "permanent": true}


## Se o primeiro sino da conta ainda não foi concedido, marca no diário (dentro da mesma escrita).
func _claim_first_bell(account_id: String, ops: Array) -> bool:
	var journal := repo.get_record(PersistRepository.JOURNAL, account_id)
	if journal.is_empty() or bool(journal["first_bell_claimed"]):
		return false
	journal["first_bell_claimed"] = true
	ops.append(PersistRepository.upsert_op(PersistRepository.JOURNAL, account_id, journal))
	return true


func _reward_ledger(key: String, character: Dictionary, event: Dictionary, base: Dictionary, xp: int) -> Array:
	var amounts := {"xp": xp, "conchas": int(base["conchas"]), "fragmentos": int(base["fragmentos"])}
	var out: Array = []
	for currency: String in amounts:
		if int(amounts[currency]) == 0:
			continue
		var id := "%s#%s" % [key, currency]
		out.append(PersistRepository.insert_op(PersistRepository.LEDGER, id, _ledger_entry(
			id, character["id"], character["account_id"], currency, int(amounts[currency]),
			"recompensa:" + String(event["stage"]))))
	return out


static func _ledger_entry(id: String, character_id: String, account_id: String, currency: String,
		delta: int, reason: String) -> Dictionary:
	return {"id": id, "character_id": character_id, "account_id": account_id,
		"currency": currency, "delta": delta, "reason": reason}


func _account_view(account_id: String) -> Dictionary:
	var account := repo.get_record(PersistRepository.ACCOUNT, account_id)
	var journal := repo.get_record(PersistRepository.JOURNAL, account_id)
	return {"id": account_id, "pass_xp": int(account.get("pass_xp", 0)),
		"cosmetics": account.get("cosmetics", []), "journal": journal}


func _changes(character_id: String, run_id: String) -> Array:
	var out: Array = []
	for reward: Dictionary in repo.list_records(PersistRepository.REWARD):
		if reward["character_id"] != character_id:
			continue
		if run_id != "" and reward["run_id"] != run_id:
			continue
		out.append({"run_id": reward["run_id"], "stage": reward["stage"], "result": reward["result"]})
	return out
