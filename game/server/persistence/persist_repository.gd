class_name PersistRepository
extends RefCounted
## Interface do repositório de persistência. Hoje: PersistStore (JSON local em user://).
## No futuro: implementação que fala com a API Laravel + PostgreSQL, sem mudar quem chama.
##
## Regras do contrato:
## - Não existe remoção nem truncamento. Só inserir (chave única) ou atualizar.
## - commit() é atômico: todas as operações do lote entram juntas ou nenhuma entra.
## - Coleções "somente inserção" (recompensa, livro-razão) nunca aceitam atualização.

const CHARACTER := "character"
const LOADOUT := "loadout"
const RUN := "run"
const PARTICIPATION := "participation"
const REWARD := "reward"
const LEDGER := "ledger"
const JOURNAL := "journal"
const ACCOUNT := "account"
const OUTBOX := "outbox"
const ITEM := "item"

const INSERT_ONLY: Array[String] = [REWARD, LEDGER, ITEM]


static func insert_op(collection: String, key: String, value: Dictionary) -> Dictionary:
	return {"op": "insert", "collection": collection, "key": key, "value": value}


static func upsert_op(collection: String, key: String, value: Dictionary) -> Dictionary:
	return {"op": "upsert", "collection": collection, "key": key, "value": value}


## Cópia do registro, ou {} se não existe.
func get_record(_collection: String, _key: String) -> Dictionary:
	push_error("PersistRepository.get_record não implementado")
	return {}


func has_record(_collection: String, _key: String) -> bool:
	push_error("PersistRepository.has_record não implementado")
	return false


## Cópias de todos os registros da coleção, ordenados pela chave.
func list_records(_collection: String) -> Array:
	push_error("PersistRepository.list_records não implementado")
	return []


## Aplica o lote de operações de uma vez. Retorna {ok: bool, error: String}.
func commit(_ops: Array) -> Dictionary:
	push_error("PersistRepository.commit não implementado")
	return {"ok": false, "error": "nao_implementado"}


## false quando o armazenamento não pôde ser lido com segurança (nada é gravado nesse caso).
func is_healthy() -> bool:
	return false
