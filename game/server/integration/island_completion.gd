class_name IslandCompletion
extends RefCounted
## O que falta para uma ilha ficar completa (16-Ilhas-Puzzles-Encontros). Só registra resultados: quem abre
## os portões é a frente das ilhas, que escuta island_completed(island_id). Itens obrigatórios: todos.
## Opcionais nunca entram em `required`.

var island_id: String
var required: Array[String] = []
var _done: Dictionary = {}


func _init(p_island_id: String, p_required: Array[String]) -> void:
	island_id = p_island_id
	required = p_required


## Marca um item como feito. Devolve true só na vez em que a ilha passa a estar completa.
func mark(item_id: String) -> bool:
	if not required.has(item_id) or _done.has(item_id):
		return false
	var was_complete := is_complete()
	_done[item_id] = true
	return not was_complete and is_complete()


func is_complete() -> bool:
	return missing().is_empty()


func missing() -> Array[String]:
	var out: Array[String] = []
	for item in required:
		if not _done.has(item):
			out.append(item)
	return out
