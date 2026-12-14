class_name RewardOutbox
extends RefCounted
## Fila durável de entregas de recompensa. Chave única: run_id|etapa|character_id.
##
## Fluxo: submit() = enqueue() (grava o evento pendente) + process() (grava recompensa,
## saldo e progresso numa única escrita). Reenvio do mesmo evento devolve o resultado
## original sem nova alteração. Se a escrita final falhar, o evento continua pendente e
## recover_pending() o aplica no próximo acesso.
##
## Quem calcula a recompensa é um "construtor" injetado (Callable) para a fila não depender
## das regras de progressão: builder(event) -> {ok, ops: Array, result: Dictionary,
## error: String, permanent: bool}.

const STATUS_PENDING := "pending"
const STATUS_APPLIED := "applied"
const STATUS_REJECTED := "rejected"
const KEY_SEPARATOR := "|"

var _repo: PersistRepository
var _builder: Callable


func _init(repo: PersistRepository, builder: Callable) -> void:
	_repo = repo
	_builder = builder


static func make_key(run_id: String, stage: String, character_id: String) -> String:
	return KEY_SEPARATOR.join([run_id, stage, character_id])


## Entrega completa: enfileira e aplica. Seguro para repetir.
## event: {run_id, stage, character_id, contribution=0.0, connected=true, within_reserve=false}
func submit(event: Dictionary) -> Dictionary:
	var queued := enqueue(event)
	if not queued["ok"]:
		return queued
	return process(String(queued["key"]))


## Só grava o evento pendente (ou reconhece que já existe). Retorna {ok, key, error}.
func enqueue(event: Dictionary) -> Dictionary:
	var problem := _validate(event)
	if problem != "":
		return {"ok": false, "error": problem}
	var key := make_key(event["run_id"], event["stage"], event["character_id"])
	if _repo.has_record(PersistRepository.REWARD, key) or _repo.has_record(PersistRepository.OUTBOX, key):
		return {"ok": true, "key": key}
	var ops: Array = [PersistRepository.insert_op(PersistRepository.OUTBOX, key, {
		"key": key, "seq": _repo.list_records(PersistRepository.OUTBOX).size() + 1,
		"status": STATUS_PENDING, "event": _clean_event(event), "error": "",
	})]
	ops.append_array(_bookkeeping_ops(event))
	var res := _repo.commit(ops)
	if not res["ok"]:
		return {"ok": false, "error": "fila_nao_gravou:" + String(res["error"])}
	return {"ok": true, "key": key}


## Aplica um evento pendente. Retorna {ok, status, key, duplicate, result, error}.
func process(key: String) -> Dictionary:
	var stored := _repo.get_record(PersistRepository.REWARD, key)
	if not stored.is_empty():
		return _applied_answer(key, stored, true)
	var entry := _repo.get_record(PersistRepository.OUTBOX, key)
	if entry.is_empty():
		return {"ok": false, "key": key, "error": "evento_desconhecido"}
	if entry["status"] == STATUS_REJECTED:
		return {"ok": false, "key": key, "status": STATUS_REJECTED, "error": entry["error"]}
	var built: Dictionary = _builder.call(entry["event"])
	if not built.get("ok", false):
		return _reject_or_keep(key, entry, built)
	var ops: Array = built["ops"]
	ops.append(PersistRepository.insert_op(PersistRepository.REWARD, key, {
		"key": key, "run_id": entry["event"]["run_id"], "stage": entry["event"]["stage"],
		"character_id": entry["event"]["character_id"], "seq": entry["seq"], "result": built["result"],
	}))
	entry["status"] = STATUS_APPLIED
	ops.append(PersistRepository.upsert_op(PersistRepository.OUTBOX, key, entry))
	var res := _repo.commit(ops)
	if not res["ok"]:
		return {"ok": true, "key": key, "status": STATUS_PENDING, "duplicate": false,
			"error": String(res["error"])}
	return {"ok": true, "key": key, "status": STATUS_APPLIED, "duplicate": false, "result": built["result"]}


## Aplica todas as pendências, na ordem de chegada. Retorna a lista de respostas.
func recover_pending() -> Array:
	var out: Array = []
	for entry: Dictionary in pending_entries():
		out.append(process(String(entry["key"])))
	return out


func pending_entries(character_id: String = "") -> Array:
	var out: Array = []
	for entry: Dictionary in _repo.list_records(PersistRepository.OUTBOX):
		if entry["status"] != STATUS_PENDING:
			continue
		if character_id != "" and entry["event"]["character_id"] != character_id:
			continue
		out.append(entry)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["seq"]) < int(b["seq"]))
	return out


## Presentes recebem sempre; desconectados só dentro da reserva e se contribuíram.
static func is_eligible(event: Dictionary) -> bool:
	if bool(event.get("connected", true)):
		return true
	return bool(event.get("within_reserve", false)) and float(event.get("contribution", 0.0)) > 0.0


# --- Internos ---

func _validate(event: Dictionary) -> String:
	for field in ["run_id", "stage", "character_id"]:
		var value: Variant = event.get(field)
		if not (value is String) or String(value) == "":
			return "campo_ausente:" + field
		if String(value).contains(KEY_SEPARATOR):
			return "campo_invalido:" + field
	if not is_eligible(event):
		return "sem_direito"
	return ""


func _clean_event(event: Dictionary) -> Dictionary:
	return {
		"run_id": event["run_id"], "stage": event["stage"], "character_id": event["character_id"],
		"contribution": float(event.get("contribution", 0.0)),
		"connected": bool(event.get("connected", true)),
		"within_reserve": bool(event.get("within_reserve", false)),
	}


## Corrida e participação (insere o que falta, nunca altera o que já existe).
func _bookkeeping_ops(event: Dictionary) -> Array:
	var ops: Array = []
	var run_id: String = event["run_id"]
	if not _repo.has_record(PersistRepository.RUN, run_id):
		ops.append(PersistRepository.insert_op(PersistRepository.RUN, run_id, {"run_id": run_id}))
	var pkey := "%s|%s" % [run_id, event["character_id"]]
	var part := _repo.get_record(PersistRepository.PARTICIPATION, pkey)
	if part.is_empty():
		part = {"run_id": run_id, "character_id": event["character_id"], "stages": {}}
	var stages: Dictionary = part["stages"]
	stages[event["stage"]] = {
		"contribution": float(event.get("contribution", 0.0)),
		"connected": bool(event.get("connected", true)),
		"within_reserve": bool(event.get("within_reserve", false)),
	}
	ops.append(PersistRepository.upsert_op(PersistRepository.PARTICIPATION, pkey, part))
	return ops


func _applied_answer(key: String, stored: Dictionary, duplicate: bool) -> Dictionary:
	return {"ok": true, "key": key, "status": STATUS_APPLIED, "duplicate": duplicate, "result": stored["result"]}


func _reject_or_keep(key: String, entry: Dictionary, built: Dictionary) -> Dictionary:
	var error := String(built.get("error", "erro"))
	if bool(built.get("permanent", false)):
		entry["status"] = STATUS_REJECTED
		entry["error"] = error
		_repo.commit([PersistRepository.upsert_op(PersistRepository.OUTBOX, key, entry)])
		return {"ok": false, "key": key, "status": STATUS_REJECTED, "error": error}
	return {"ok": true, "key": key, "status": STATUS_PENDING, "error": error}
