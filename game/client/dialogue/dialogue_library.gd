class_name DialogueLibrary
extends RefCounted
## Carrega os dados de diálogo (JSON) de res://shared/data/dialogue/<npc>.json.

const DIR := "res://shared/data/dialogue"

static var _cache: Dictionary = {}


static func load_npc(npc_id: String) -> Dictionary:
	if _cache.has(npc_id):
		return _cache[npc_id]
	var path := "%s/%s.json" % [DIR, npc_id]
	if not FileAccess.file_exists(path):
		push_error("DialogueLibrary: sem dados para NPC '%s'" % npc_id)
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (parsed is Dictionary):
		push_error("DialogueLibrary: JSON inválido em %s" % path)
		return {}
	_cache[npc_id] = parsed
	return parsed


static func clear_cache() -> void:
	_cache.clear()


## Registra dados em memória sob uma chave (cenas de demonstração e testes).
static func register(key: String, data: Dictionary) -> void:
	_cache[key] = data


static func unregister(key: String) -> void:
	_cache.erase(key)
