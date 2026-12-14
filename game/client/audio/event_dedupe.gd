class_name EventDedupe
extends RefCounted
## Evita disparo duplicado quando o mesmo evento chega de novo (rede, eco local do servidor).
## Três formas: por id (só uma vez), por janela de tempo e por tick crescente.

const MAX_IDS := 256

var _ids: Dictionary = {}      # id -> true, em ordem de chegada
var _times: Dictionary = {}    # chave -> instante do último aceito
var _ticks: Dictionary = {}    # chave -> maior tick aceito


## Verdadeiro só na primeira vez que o id aparece.
func accept_id(id: String) -> bool:
	if _ids.has(id):
		return false
	_ids[id] = true
	while _ids.size() > MAX_IDS:
		_ids.erase(_ids.keys()[0])
	return true


func forget_id(id: String) -> void:
	_ids.erase(id)


func id_count() -> int:
	return _ids.size()


## Verdadeiro se a chave não foi aceita nos últimos `window` segundos.
func accept(key: String, now: float, window: float) -> bool:
	if _times.has(key) and now - float(_times[key]) < window:
		return false
	_times[key] = now
	return true


## Verdadeiro se o tick é maior que o último aceito para a chave.
func accept_tick(key: String, tick: int) -> bool:
	if _ticks.has(key) and tick <= int(_ticks[key]):
		return false
	_ticks[key] = tick
	return true
