class_name SimPlatform
extends RefCounted
## Plataforma de pagamento FICTÍCIA. Não existe cobrança: gera avisos assinados com uma chave
## de simulação para o servidor da loja conferir. Em produção esta classe dá lugar ao SDK real.

const PLATFORM_ID := "plataforma_simulada"
const SIM_KEY := "echoes-simulacao-sem-cobranca"  # chave de teste, não é segredo real

const STATUS_PAID := "paid"
const STATUS_CANCELLED := "cancelled"
const STATUS_REFUNDED := "refunded"

var platform_id: String = PLATFORM_ID
var _counter := 0


## Abre uma transação fictícia. Retorna {platform, transaction_id, product_id, amount_cents}.
func begin(product_id: String, amount_cents: int) -> Dictionary:
	_counter += 1
	var tx := "SIM-%d-%04d" % [Time.get_ticks_usec(), _counter]
	return {"platform": platform_id, "transaction_id": tx, "product_id": product_id, "amount_cents": amount_cents}


func confirm(tx: Dictionary) -> Dictionary:
	return _notice(tx, STATUS_PAID)


func cancel(tx: Dictionary) -> Dictionary:
	return _notice(tx, STATUS_CANCELLED)


func refund(tx: Dictionary) -> Dictionary:
	return _notice(tx, STATUS_REFUNDED)


## Aviso com assinatura. Idempotente: o mesmo aviso pode ser reenviado quantas vezes quiser.
func _notice(tx: Dictionary, status: String) -> Dictionary:
	var n := tx.duplicate()
	n["status"] = status
	n["signature"] = sign_notice(n)
	return n


static func sign_notice(n: Dictionary) -> String:
	var text := "%s|%s|%s|%d|%s|%s" % [n.get("platform", ""), n.get("transaction_id", ""),
		n.get("product_id", ""), int(n.get("amount_cents", 0)), n.get("status", ""), SIM_KEY]
	return text.sha256_text()


static func verify_notice(n: Dictionary) -> bool:
	return String(n.get("signature", "")) == sign_notice(n)
