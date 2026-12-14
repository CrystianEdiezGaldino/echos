class_name NetImpairment
extends RefCounted
## Atraso e perda artificiais para os ensaios (--lag=ms --loss=fração). Uma instância por sentido.
## lag_seconds vale por sentido (latência de ida). Perda só afeta pacotes não confiáveis:
## os confiáveis são retransmitidos pelo próprio ENet e precisam chegar.

var lag_seconds := 0.0
var loss_chance := 0.0
var _rng := RandomNumberGenerator.new()
var _queue: Array[Dictionary] = []   # {due: float, payload: PackedByteArray}


func _init(rng_seed: int = 1) -> void:
	_rng.seed = rng_seed


func configure(lag_ms: float, loss: float) -> void:
	lag_seconds = maxf(lag_ms, 0.0) / 1000.0
	loss_chance = clampf(loss, 0.0, 1.0)


## Enfileira um pacote para ser liberado em now + lag. Pode descartá-lo se for não confiável.
func submit(payload: PackedByteArray, reliable: bool, now: float) -> void:
	if not reliable and loss_chance > 0.0 and _rng.randf() < loss_chance:
		return
	_queue.append({"due": now + lag_seconds, "payload": payload})


## Pacotes já vencidos, na ordem de envio.
func take_due(now: float) -> Array[PackedByteArray]:
	var out: Array[PackedByteArray] = []
	while not _queue.is_empty() and float(_queue[0]["due"]) <= now:
		out.append(_queue.pop_front()["payload"])
	return out


## Descarta o que ainda estava em trânsito (usado ao reconectar: pacotes do socket antigo não valem).
func clear() -> void:
	_queue.clear()


func pending_count() -> int:
	return _queue.size()
