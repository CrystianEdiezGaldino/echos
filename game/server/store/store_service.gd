class_name StoreService
extends RefCounted
## Loja simulada. O servidor decide: valida o aviso da plataforma fictícia, entrega a licença
## e o recibo uma única vez e revoga só a licença estornada. Compra identificada pelo par
## plataforma + transaction_id; o estado "Verificando pagamento" fica gravado e sobrevive a
## reabrir a sessão (basta criar outro StoreService sobre o mesmo repositório).
##
## Respostas: {ok, error, duplicate, state, ...}. Erros são textos curtos em português.

var ctx: StoreContext
var passe: PassService


func _init(context: StoreContext) -> void:
	ctx = context
	passe = PassService.new(context)


# --- Consulta ---

func owns(account_id: String, item_id: String) -> bool:
	return ctx.book.owns(account_id, item_id)


func purchase(platform: String, transaction_id: String) -> Dictionary:
	return ctx.repo.get_record(StoreRules.COL_PURCHASE, StoreRules.purchase_key(platform, transaction_id))


func purchase_state(platform: String, transaction_id: String) -> String:
	return String(purchase(platform, transaction_id).get("state", ""))


## Compras da conta em um estado (ex.: "verifying" = "Verificando pagamento").
func purchases(account_id: String, state: String = "") -> Array:
	var out: Array = []
	for rec: Dictionary in ctx.repo.list_records(StoreRules.COL_PURCHASE):
		if rec["account_id"] == account_id and (state == "" or rec["state"] == state):
			out.append(rec)
	return out


func receipts(account_id: String) -> Array:
	var out: Array = []
	for rec: Dictionary in ctx.repo.list_records(StoreRules.COL_RECEIPT):
		if rec["account_id"] == account_id:
			out.append(rec)
	return out


## Vitrine da loja para a conta: um registro por produto (o passe tem tela própria).
## state: "available", "owned", "verifying" ou "unavailable" (loja desligada).
func catalog_view(account_id: String) -> Array:
	var out: Array = []
	var slots := ctx.book.equipped_slots(account_id)
	for p: Dictionary in ctx.catalog.products:
		if p["kind"] == "pass":
			continue
		out.append(_view_of(account_id, p, slots))
	return out


func _view_of(account_id: String, product: Dictionary, slots: Dictionary) -> Dictionary:
	var id := String(product["id"])
	var state := "available"
	if not ctx.enabled:
		state = "unavailable"
	elif ctx.book.owns(account_id, id):
		state = "owned"
	elif _verifying_for(account_id, id) != "":
		state = "verifying"
	var v := product.duplicate(true)
	v["price_text"] = StoreRules.format_brl(int(product["price_cents"]))
	v["state"] = state
	v["owned"] = ctx.book.owns(account_id, id)
	v["equipped"] = slots.get(String(product["slot"]), "") == id
	return v


## Visual escolhido e válido da conta: {espaço: {id, name, kind}}. Funciona com a loja desligada.
func equipped_visuals(account_id: String) -> Dictionary:
	var out := {}
	var slots := ctx.book.equipped_slots(account_id)
	for slot: String in slots:
		var it := ctx.catalog.item(String(slots[slot]))
		out[slot] = {"id": slots[slot], "name": it.get("name", ""), "kind": it.get("kind", "")}
	return out


# --- Compra ---

## Abre a compra em "Verificando pagamento". Repetir o mesmo par plataforma+transação devolve a
## compra existente sem criar outra.
func start_purchase(account_id: String, product_id: String, platform: String, transaction_id: String) -> Dictionary:
	if not ctx.enabled:
		return _err("loja_desligada")
	if not StoreRules.valid_token(platform) or not StoreRules.valid_token(transaction_id):
		return _err("transacao_invalida")
	if not ctx.repo.has_record(PersistRepository.ACCOUNT, account_id) or account_id.contains(EntitlementBook.SEP):
		return _err("conta_desconhecida")
	var product := ctx.catalog.item(product_id)
	if product.is_empty() or bool(product.get("reward", false)):
		return _err("produto_desconhecido")
	var key := StoreRules.purchase_key(platform, transaction_id)
	var existing := ctx.repo.get_record(StoreRules.COL_PURCHASE, key)
	if not existing.is_empty():
		if existing["product_id"] != product_id or existing["account_id"] != account_id:
			return _err("transacao_reutilizada")
		return {"ok": true, "duplicate": true, "key": key, "state": existing["state"], "error": ""}
	if ctx.book.owns(account_id, product_id):
		return _err("ja_possui")
	if _verifying_for(account_id, product_id) != "":
		return _err("compra_em_andamento")
	if product["kind"] == "pass" and passe.season_ended():
		return _err("temporada_encerrada")
	var rec := {"key": key, "platform": platform, "transaction_id": transaction_id,
		"account_id": account_id, "product_id": product_id, "amount_cents": int(product["price_cents"]),
		"state": StoreRules.STATE_VERIFYING, "entitlement_key": "", "started_at": ctx.now()}
	var res := ctx.repo.commit([PersistRepository.insert_op(StoreRules.COL_PURCHASE, key, rec)])
	if not res["ok"]:
		return _err(String(res["error"]))
	return {"ok": true, "duplicate": false, "key": key, "state": StoreRules.STATE_VERIFYING, "error": ""}


## Aviso da plataforma (confirmação, cancelamento ou estorno). Seguro para repetir.
func handle_notice(notice: Dictionary) -> Dictionary:
	if not SimPlatform.verify_notice(notice):
		return _err("assinatura_invalida")
	var key := StoreRules.purchase_key(String(notice.get("platform", "")), String(notice.get("transaction_id", "")))
	var rec := ctx.repo.get_record(StoreRules.COL_PURCHASE, key)
	if rec.is_empty():
		return _err("compra_desconhecida")
	if notice.get("product_id", "") != rec["product_id"] or int(notice.get("amount_cents", -1)) != int(rec["amount_cents"]):
		return _err("aviso_divergente")
	match String(notice.get("status", "")):
		SimPlatform.STATUS_PAID:
			return _on_paid(rec)
		SimPlatform.STATUS_CANCELLED:
			return _on_cancelled(rec)
		SimPlatform.STATUS_REFUNDED:
			return _on_refunded(rec)
	return _err("status_desconhecido")


# --- Visual equipado ---

func equip(account_id: String, item_id: String) -> Dictionary:
	var it := ctx.catalog.item(item_id)
	if it.is_empty():
		return _err("item_desconhecido")
	var slot := String(it.get("slot", ""))
	if slot == "":
		return _err("item_nao_equipavel")
	if not ctx.book.owns(account_id, item_id):
		return _err("sem_licenca")
	var slots := ctx.book.equipped_slots(account_id)
	slots[slot] = item_id
	var res := ctx.repo.commit([ctx.book.equipped_op(account_id, slots)])
	return {"ok": res["ok"], "slot": slot, "error": res["error"]}


func unequip(account_id: String, slot: String) -> Dictionary:
	var slots := ctx.book.equipped_slots(account_id)
	if not slots.has(slot):
		return _err("espaco_vazio")
	slots.erase(slot)
	var res := ctx.repo.commit([ctx.book.equipped_op(account_id, slots)])
	return {"ok": res["ok"], "slot": slot, "error": res["error"]}


# --- Avisos ---

func _on_paid(rec: Dictionary) -> Dictionary:
	var state := String(rec["state"])
	if state == StoreRules.STATE_DELIVERED or state == StoreRules.STATE_REFUNDED:
		return {"ok": true, "duplicate": true, "state": state, "key": rec["key"], "error": ""}
	if state == StoreRules.STATE_CANCELLED:
		return _err("compra_cancelada")
	if not ctx.enabled:
		return _err("loja_desligada")  # segue em "Verificando pagamento" até a loja voltar
	return _deliver(rec)


func _deliver(rec: Dictionary) -> Dictionary:
	var account_id := String(rec["account_id"])
	var product := ctx.catalog.item(String(rec["product_id"]))
	var key := String(rec["key"])
	var grant := ctx.book.grant_op(account_id, String(rec["product_id"]), key, "purchase")
	var receipt := {"receipt_id": "R-" + key, "purchase_key": key, "account_id": account_id,
		"product_id": rec["product_id"], "name": product.get("name", ""),
		"includes": product.get("includes", []), "price_cents": rec["amount_cents"],
		"price_text": StoreRules.format_brl(int(rec["amount_cents"])), "platform": rec["platform"],
		"transaction_id": rec["transaction_id"], "entitlement_key": grant["key"], "issued_at": ctx.now()}
	rec["state"] = StoreRules.STATE_DELIVERED
	rec["entitlement_key"] = grant["key"]
	rec["updated_at"] = ctx.now()
	var res := ctx.repo.commit([
		PersistRepository.upsert_op(StoreRules.COL_PURCHASE, key, rec),
		grant,
		PersistRepository.insert_op(StoreRules.COL_RECEIPT, key, receipt),
		PersistRepository.insert_op(StoreRules.COL_EVENT, "entregue" + StoreRules.KEY_SEPARATOR + key,
			{"kind": "entregue", "purchase_key": key, "at": ctx.now()}),
	])
	if not res["ok"]:
		return _err(String(res["error"]))
	var retro := passe.sync(account_id) if product["kind"] == "pass" else {"granted": []}
	return {"ok": true, "duplicate": false, "state": StoreRules.STATE_DELIVERED, "key": key,
		"receipt": receipt, "retroactive": retro.get("granted", []), "error": ""}


func _on_cancelled(rec: Dictionary) -> Dictionary:
	var state := String(rec["state"])
	if state == StoreRules.STATE_CANCELLED:
		return {"ok": true, "duplicate": true, "state": state, "key": rec["key"], "error": ""}
	if state != StoreRules.STATE_VERIFYING:
		return _err("ja_entregue")  # cancelamento nunca mexe no inventário
	return _close_without_delivery(rec)


func _close_without_delivery(rec: Dictionary) -> Dictionary:
	rec["state"] = StoreRules.STATE_CANCELLED
	rec["updated_at"] = ctx.now()
	var res := ctx.repo.commit([PersistRepository.upsert_op(StoreRules.COL_PURCHASE, String(rec["key"]), rec)])
	if not res["ok"]:
		return _err(String(res["error"]))
	return {"ok": true, "duplicate": false, "state": rec["state"], "key": rec["key"], "error": ""}


func _on_refunded(rec: Dictionary) -> Dictionary:
	var state := String(rec["state"])
	if state == StoreRules.STATE_REFUNDED or state == StoreRules.STATE_CANCELLED:
		return {"ok": true, "duplicate": true, "state": state, "key": rec["key"], "error": ""}
	if state == StoreRules.STATE_VERIFYING:
		return _close_without_delivery(rec)  # nada foi entregue, nada a revogar
	return _refund_delivered(rec)


func _refund_delivered(rec: Dictionary) -> Dictionary:
	var account_id := String(rec["account_id"])
	var keys := ctx.book.with_dependents(account_id, String(rec["entitlement_key"]))
	var revoked := ctx.book.revoke_ops(account_id, keys, "estorno:" + String(rec["key"]))
	var ops: Array = revoked["ops"]
	rec["state"] = StoreRules.STATE_REFUNDED
	rec["updated_at"] = ctx.now()
	ops.append(PersistRepository.upsert_op(StoreRules.COL_PURCHASE, String(rec["key"]), rec))
	ops.append(PersistRepository.insert_op(StoreRules.COL_EVENT, "estorno" + StoreRules.KEY_SEPARATOR + String(rec["key"]),
		{"kind": "estorno", "purchase_key": rec["key"], "at": ctx.now()}))
	var res := ctx.repo.commit(ops)
	if not res["ok"]:
		return _err(String(res["error"]))
	var reverted: Array = revoked["reverted"]
	return {"ok": true, "duplicate": false, "state": rec["state"], "key": rec["key"],
		"revoked": keys, "reverted": reverted,
		"notice": StoreRules.REVERT_NOTICE if not reverted.is_empty() else "", "error": ""}


func _verifying_for(account_id: String, product_id: String) -> String:
	for rec: Dictionary in purchases(account_id, StoreRules.STATE_VERIFYING):
		if rec["product_id"] == product_id:
			return String(rec["key"])
	return ""


func _err(message: String) -> Dictionary:
	return {"ok": false, "duplicate": false, "error": message}
