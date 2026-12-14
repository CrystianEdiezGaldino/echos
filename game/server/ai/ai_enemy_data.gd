class_name AiEnemyData
extends RefCounted
## Carrega a ficha de um adversário de shared/data/enemies/<id>.json.
## Só leitura: quem usa a ficha é AiEnemyBase e as subclasses de adversário.

const DIR := "res://shared/data/enemies/"
const REQUIRED_KEYS := ["id", "nome", "pv", "defesa", "velocidade", "distancia_parada", "espera", "golpes"]


## Ficha do adversário `def_id`, ou Dictionary vazio se não existir ou estiver incompleta.
static func load_def(def_id: String) -> Dictionary:
	var path := DIR + def_id + ".json"
	if not FileAccess.file_exists(path):
		push_error("AiEnemyData: ficha ausente '%s'" % path)
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("AiEnemyData: JSON inválido em '%s'" % path)
		return {}
	var def: Dictionary = parsed
	for key in REQUIRED_KEYS:
		if not def.has(key):
			push_error("AiEnemyData: '%s' sem a chave '%s'" % [path, key])
			return {}
	return def
