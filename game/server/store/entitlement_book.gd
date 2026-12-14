class_name EntitlementBook
extends RefCounted
## Livro de licenças (Entitlement) e visual equipado. Nada é apagado nem sobrescrito:
## licença é inserida uma vez; estorno é um NOVO registro (revogação) que a invalida.
## O visual equipado é uma escolha da conta e só aceita itens com licença ativa.

const SEP := "#"

var _repo: PersistRepository


func _init(repo: PersistRepository) -> void:
	_repo = repo


static func key(account_id: String, item_id: String, ref: String) -> String:
	return SEP.join(["ent", account_id, item_id, ref])


func exists(ent_key: String) -> bool:
	return _repo.has_record(StoreRules.COL_ENTITLEMENT, ent_key)


func is_active(ent_key: String) -> bool:
	return exists(ent_key) and not _repo.has_record(StoreRules.COL_REVOCATION, ent_key)


## Operação de inserção da licença. source: "purchase", "pass_free" ou "pass_premium".
func grant_op(account_id: String, item_id: String, ref: String, source: String, parent: String = "") -> Dictionary:
	var k := key(account_id, item_id, ref)
	return PersistRepository.insert_op(StoreRules.COL_ENTITLEMENT, k, {
		"key": k, "account_id": account_id, "item_id": item_id, "source": source,
		"ref": ref, "parent": parent})


## Licenças ativas da conta (todas as fontes).
func active(account_id: String) -> Array:
	var out: Array = []
	for rec: Dictionary in _repo.list_records(StoreRules.COL_ENTITLEMENT):
		if rec["account_id"] == account_id and is_active(String(rec["key"])):
			out.append(rec)
	return out


func active_keys_for_item(account_id: String, item_id: String) -> Array:
	var out: Array = []
	for rec: Dictionary in active(account_id):
		if rec["item_id"] == item_id:
			out.append(rec["key"])
	return out


func owns(account_id: String, item_id: String) -> bool:
	return not active_keys_for_item(account_id, item_id).is_empty()


## Licença + dependentes ativos (ex.: prêmios premium ligados à licença do passe).
func with_dependents(account_id: String, ent_key: String) -> Array:
	var out: Array = [ent_key]
	for rec: Dictionary in active(account_id):
		if rec["parent"] == ent_key and rec["key"] != ent_key:
			out.append(rec["key"])
	return out


# --- Visual equipado ---

func equipped_slots(account_id: String) -> Dictionary:
	var rec := _repo.get_record(StoreRules.COL_EQUIPPED, account_id)
	var slots: Dictionary = rec.get("slots", {})
	var out := {}
	for slot: String in slots:
		if owns(account_id, String(slots[slot])):
			out[slot] = slots[slot]
	return out


func equipped_op(account_id: String, slots: Dictionary) -> Dictionary:
	return PersistRepository.upsert_op(StoreRules.COL_EQUIPPED, account_id,
		{"account_id": account_id, "slots": slots})


## Operações que revogam as licenças e tiram do visual o que deixa de ser possuído.
## Retorna {ops, reverted: [{slot, item_id}]}.
func revoke_ops(account_id: String, ent_keys: Array, reason: String) -> Dictionary:
	var ops: Array = []
	var gone_items: Dictionary = {}
	var by_key: Dictionary = {}
	for rec: Dictionary in active(account_id):
		by_key[rec["key"]] = rec
	for k: Variant in ent_keys:
		var ent_key := String(k)
		if not by_key.has(ent_key):
			continue
		ops.append(PersistRepository.insert_op(StoreRules.COL_REVOCATION, ent_key,
			{"key": ent_key, "account_id": account_id, "reason": reason, "item_id": by_key[ent_key]["item_id"]}))
		gone_items[by_key[ent_key]["item_id"]] = true
	var reverted: Array = []
	var slots := equipped_slots(account_id)
	var kept := slots.duplicate()
	for slot: String in slots:
		var item_id := String(slots[slot])
		if gone_items.has(item_id) and _remaining_keys(by_key, ent_keys, account_id, item_id).is_empty():
			kept.erase(slot)
			reverted.append({"slot": slot, "item_id": item_id})
	if not reverted.is_empty():
		ops.append(equipped_op(account_id, kept))
	return {"ops": ops, "reverted": reverted}


func _remaining_keys(by_key: Dictionary, revoked: Array, _account_id: String, item_id: String) -> Array:
	var out: Array = []
	for k: String in by_key:
		var rec: Dictionary = by_key[k]
		if rec["item_id"] == item_id and k not in revoked:
			out.append(k)
	return out
