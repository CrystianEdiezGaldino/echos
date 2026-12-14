class_name StoreSession
extends RefCounted
## Ponte entre as telas da loja e o servidor simulado. As telas só pedem e mostram:
## quem decide é o StoreService. Cada resposta vira um texto curto em português e,
## se houver EventBus, os sinais de apresentação da Loja.

signal changed

var service: StoreService
var account_id: String
var platform: SimPlatform
var bus: Node
var message := ""


func _init(store_service: StoreService, account: String, sim: SimPlatform = null, event_bus: Node = null) -> void:
	service = store_service
	account_id = account
	platform = sim if sim != null else SimPlatform.new()
	bus = event_bus


# --- Estados e textos ---

static func state_text(state: String, equipped: bool = false) -> String:
	if equipped:
		return "Equipado"
	match state:
		"available": return "Disponível"
		"verifying": return "Verificando pagamento…"
		"owned": return "Possuído"
		"unavailable": return "Loja indisponível"
	return state


static func error_text(code: String) -> String:
	match code:
		"ja_possui": return "Você já possui este item."
		"compra_em_andamento": return "Já existe um pagamento sendo verificado para este item."
		"loja_desligada": return "A loja está desligada. O jogo segue normalmente."
		"temporada_encerrada": return "A temporada já terminou."
		"sem_licenca": return "Você não possui este item."
	return "Não foi possível concluir (%s)." % code


# --- Ações ---

func purchase_of(product_id: String) -> Dictionary:
	for rec: Dictionary in service.purchases(account_id, StoreRules.STATE_VERIFYING):
		if rec["product_id"] == product_id:
			return rec
	return {}


## Prévia → confirmação feita pela tela → abre a compra. A plataforma fictícia responde depois.
func buy(product_id: String) -> Dictionary:
	var product := service.ctx.catalog.item(product_id)
	var tx := platform.begin(product_id, int(product.get("price_cents", 0)))
	var res := service.start_purchase(account_id, product_id, tx["platform"], tx["transaction_id"])
	if res["ok"]:
		_emit_state(String(res["key"]), "verifying")
		message = "Verificando pagamento…"
	else:
		message = error_text(String(res["error"]))
	changed.emit()
	return res


func platform_confirms(product_id: String) -> Dictionary:
	return _notice(product_id, platform.confirm(_tx_of(product_id)))


func platform_cancels(product_id: String) -> Dictionary:
	return _notice(product_id, platform.cancel(_tx_of(product_id)))


## Estorno simulado da compra entregue do produto.
func platform_refunds(product_id: String) -> Dictionary:
	return _notice(product_id, platform.refund(_tx_of(product_id)))


func toggle_equip(item_id: String) -> void:
	var item := service.ctx.catalog.item(item_id)
	var slot := String(item.get("slot", ""))
	var current: Variant = service.equipped_visuals(account_id).get(slot, {})
	if current is Dictionary and (current as Dictionary).get("id", "") == item_id:
		service.unequip(account_id, slot)
		message = "%s removido. O visual volta ao padrão." % item.get("name", "")
		_emit_equipped(slot, "")
	else:
		var res := service.equip(account_id, item_id)
		message = ("%s equipado." % item.get("name", "")) if res["ok"] else error_text(String(res["error"]))
		if res["ok"]:
			_emit_equipped(slot, item_id)
	changed.emit()


func is_equipped(item_id: String) -> bool:
	for slot: String in service.equipped_visuals(account_id):
		if service.equipped_visuals(account_id)[slot]["id"] == item_id:
			return true
	return false


# --- Internos ---

func _tx_of(product_id: String) -> Dictionary:
	var best: Dictionary = {}
	for rec: Dictionary in service.purchases(account_id):
		if rec["product_id"] != product_id:
			continue
		var live: bool = rec["state"] == StoreRules.STATE_VERIFYING or rec["state"] == StoreRules.STATE_DELIVERED
		if live:
			best = rec
	return {"platform": best.get("platform", ""), "transaction_id": best.get("transaction_id", ""),
		"product_id": product_id, "amount_cents": int(best.get("amount_cents", 0))}


func _notice(product_id: String, notice: Dictionary) -> Dictionary:
	var res := service.handle_notice(notice)
	if not res["ok"]:
		message = error_text(String(res["error"]))
	else:
		_after_notice(product_id, res)
	changed.emit()
	return res


func _after_notice(product_id: String, res: Dictionary) -> void:
	var label := String(service.ctx.catalog.item(product_id).get("name", product_id))
	var key := String(res["key"])
	_emit_state(key, String(res["state"]))
	match String(res["state"]):
		"delivered":
			message = "%s entregue. Recibo %s." % [label, (res["receipt"] as Dictionary).get("price_text", "")]
			_emit_entitlement(product_id, true)
		"cancelled":
			message = "Pagamento cancelado. Nada foi alterado no inventário."
		"refunded":
			message = "%s estornado." % label
			_emit_entitlement(product_id, false)
			for r: Dictionary in res.get("reverted", []):
				_emit_equipped(String(r["slot"]), "")
			if String(res.get("notice", "")) != "":
				message += " " + String(res["notice"])


func _emit_state(key: String, state: String) -> void:
	if bus != null and bus.has_signal("purchase_state_changed"):
		bus.emit_signal("purchase_state_changed", key, state)


func _emit_entitlement(item_id: String, active: bool) -> void:
	if bus != null and bus.has_signal("entitlement_changed"):
		bus.emit_signal("entitlement_changed", account_id, item_id, active)


func _emit_equipped(slot: String, item_id: String) -> void:
	if bus != null and bus.has_signal("equipped_visual_changed"):
		bus.emit_signal("equipped_visual_changed", account_id, slot, item_id)
