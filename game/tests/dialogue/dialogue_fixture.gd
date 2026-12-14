extends RefCounted
## Dados de teste do diálogo com escolhas (registrados em memória, fora de shared/data).

const KEY := "teste_escolhas"
const PATH := "res://tests/dialogue/fixtures/escolhas.json"


static func register() -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	DialogueLibrary.register(KEY, parsed as Dictionary)


static func unregister() -> void:
	DialogueLibrary.unregister(KEY)


static func ctx(flags: Dictionary = {}) -> Dictionary:
	return {"missions": {}, "flags": flags, "run": {}, "level": 1}
