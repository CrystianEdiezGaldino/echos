class_name PassService
extends RefCounted
## Passe da estação (simulado): 60 dias, 50 patamares de 1.000 XP, trilha gratuita e premium
## com a MESMA progressão. XP fica na conta (ACCOUNT.pass_xp, dono: Progressão).
## Prêmio gratuito é entregue ao alcançar o patamar. O premium é entregue quando há licença
## do passe: adesão tardia entrega retroativamente tudo que já foi alcançado.
## Estorno do passe revoga só a licença e os prêmios premium; XP e gratuitos ficam.

const SECONDS_PER_DAY := 86400
const STATE_LOCKED := "locked"      # medalha bloqueada
const STATE_REACHED := "reached"    # medalha alcançada, prêmio ainda não entregue (ex.: premium sem passe)
const STATE_CLAIMED := "claimed"    # medalha resgatada: licença ativa no inventário

var _ctx: StoreContext


func _init(context: StoreContext) -> void:
	_ctx = context


# --- Temporada ---

func season_start() -> int:
	return int(Time.get_unix_time_from_datetime_string(String(_ctx.catalog.season.get("start_utc", "1970-01-01T00:00:00"))))


func season_end() -> int:
	return season_start() + int(_ctx.catalog.season.get("duration_days", 0)) * SECONDS_PER_DAY


func season_ended() -> bool:
	return _ctx.now() >= season_end()


## {id, name, start, end, ended, days_left, end_text} — end_text no horário local.
func season_info() -> Dictionary:
	var now := _ctx.now()
	var left := maxi(season_end() - now, 0)
	return {"id": _ctx.catalog.season.get("id", ""), "name": _ctx.catalog.season.get("name", ""),
		"start": season_start(), "end": season_end(), "ended": now >= season_end(),
		"days_left": int(ceil(float(left) / SECONDS_PER_DAY)),
		"end_text": StoreRules.format_local(season_end(), _ctx.local_bias())}


# --- XP e patamares ---

func pass_xp(account_id: String) -> int:
	return int(_ctx.repo.get_record(PersistRepository.ACCOUNT, account_id).get("pass_xp", 0))


func tier(account_id: String) -> int:
	return mini(pass_xp(account_id) / _ctx.catalog.xp_per_tier(), _ctx.catalog.tier_count())


func has_premium(account_id: String) -> bool:
	return _ctx.book.owns(account_id, StoreRules.PASS_PRODUCT_ID)


## Soma XP de passe (event_id único evita pagar duas vezes) e entrega prêmios alcançados.
func add_xp(account_id: String, amount: int, event_id: String) -> Dictionary:
	if _ctx.progression == null:
		return {"ok": false, "error": "sem_progressao"}
	if not _ctx.enabled:
		return {"ok": true, "skipped": true, "error": ""}
	if season_ended():
		return {"ok": false, "error": "temporada_encerrada"}
	var res := _ctx.progression.add_pass_xp(account_id, amount, event_id)
	if not res["ok"]:
		return res
	var synced := sync(account_id)
	return {"ok": true, "duplicate": res["duplicate"], "pass_xp": res["pass_xp"], "tier": tier(account_id),
		"granted": synced["granted"], "error": ""}


## XP de uma etapa da travessia (templo 160, ponte 240). Seguro para repetir.
func award_stage(account_id: String, run_id: String, stage: String) -> Dictionary:
	var amount := _ctx.catalog.stage_xp(stage)
	if amount <= 0:
		return {"ok": true, "skipped": true, "error": ""}
	return add_xp(account_id, amount, "etapa:%s:%s" % [run_id, stage])


# --- Entrega ---

## Entrega o que falta (gratuito e, havendo passe, premium). Idempotente.
## Retorna {ok, granted: [item_id], error}.
func sync(account_id: String) -> Dictionary:
	if not _ctx.enabled:
		return {"ok": true, "granted": [], "error": ""}
	var reached := tier(account_id)
	var ops: Array = []
	var granted: Array = []
	var pass_keys := _ctx.book.active_keys_for_item(account_id, StoreRules.PASS_PRODUCT_ID)
	var pass_key := String(pass_keys[0]) if not pass_keys.is_empty() else ""
	for t in range(1, reached + 1):
		_queue(ops, granted, account_id, _ctx.catalog.reward_id(t, StoreRules.TRACK_FREE), "passe", "pass_free", "")
		if pass_key != "":
			_queue(ops, granted, account_id, _ctx.catalog.reward_id(t, StoreRules.TRACK_PREMIUM), pass_key, "pass_premium", pass_key)
	if ops.is_empty():
		return {"ok": true, "granted": [], "error": ""}
	var res := _ctx.repo.commit(ops)
	if not res["ok"]:
		return {"ok": false, "granted": [], "error": res["error"]}
	return {"ok": true, "granted": granted, "error": ""}


func _queue(ops: Array, granted: Array, account_id: String, item_id: String, ref: String, source: String, parent: String) -> void:
	if _ctx.book.exists(EntitlementBook.key(account_id, item_id, ref)):
		return
	ops.append(_ctx.book.grant_op(account_id, item_id, ref, source, parent))
	granted.append(item_id)


# --- Vitrine do passe ---

## Uma linha por patamar: {tier, free: {...}, premium: {...}}; cada prêmio traz id, name, kind, state.
func track_view(account_id: String) -> Array:
	var reached := tier(account_id)
	var out: Array = []
	for t in range(1, _ctx.catalog.tier_count() + 1):
		out.append({"tier": t,
			"free": _reward_view(account_id, t, StoreRules.TRACK_FREE, reached),
			"premium": _reward_view(account_id, t, StoreRules.TRACK_PREMIUM, reached)})
	return out


func _reward_view(account_id: String, t: int, track: String, reached: int) -> Dictionary:
	var it := _ctx.catalog.reward(t, track)
	var state := STATE_LOCKED
	if t <= reached:
		state = STATE_CLAIMED if _ctx.book.owns(account_id, String(it["id"])) else STATE_REACHED
	return {"id": it["id"], "name": it["name"], "kind": it["kind"], "state": state}


# --- Fim da temporada ---

## Arquiva o histórico da conta ao fim da temporada. Itens válidos continuam válidos.
## Seguro para repetir. Retorna {ok, duplicate, archive, error}.
func archive(account_id: String) -> Dictionary:
	if not season_ended():
		return {"ok": false, "error": "temporada_em_andamento"}
	var archive_key := "%s%s%s" % [_ctx.catalog.season.get("id", ""), StoreRules.KEY_SEPARATOR, account_id]
	var existing := _ctx.repo.get_record(StoreRules.COL_ARCHIVE, archive_key)
	if not existing.is_empty():
		return {"ok": true, "duplicate": true, "archive": existing, "error": ""}
	sync(account_id)
	var claimed: Array = []
	for row: Dictionary in track_view(account_id):
		for track in ["free", "premium"]:
			var r: Dictionary = row[track]
			if r["state"] == STATE_CLAIMED:
				claimed.append(r["id"])
	var snapshot := {"key": archive_key, "account_id": account_id, "season_id": _ctx.catalog.season.get("id", ""),
		"pass_xp": pass_xp(account_id), "tier": tier(account_id), "premium": has_premium(account_id),
		"claimed": claimed, "ended_at": season_end(), "end_text": StoreRules.format_local(season_end(), _ctx.local_bias())}
	var res := _ctx.repo.commit([PersistRepository.insert_op(StoreRules.COL_ARCHIVE, archive_key, snapshot)])
	if not res["ok"]:
		return {"ok": false, "error": res["error"]}
	return {"ok": true, "duplicate": false, "archive": snapshot, "error": ""}
