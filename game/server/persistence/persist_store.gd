class_name PersistStore
extends PersistRepository
## Repositório local durável: um JSON em <dir>/store.json com todas as coleções.
## Escrita atômica: grava store.json.tmp, guarda cópia do estado anterior em store.json.prev
## e só então renomeia o temporário sobre o arquivo principal. Nada é apagado.
## Se o arquivo principal estiver ilegível na abertura, usa a cópia .prev; se ambas
## falharem o store fica "não saudável" e recusa gravações (nunca sobrescreve dados ilegíveis).

const FORMAT_VERSION := 1
const FILE_NAME := "store.json"
const TMP_SUFFIX := ".tmp"
const PREV_SUFFIX := ".prev"

var root_dir: String
var last_error := ""
## Para testes: as próximas N escritas falham (a memória volta ao estado anterior).
var simulate_write_failures := 0

var _data: Dictionary = {}  # coleção -> {chave -> Dictionary}
var _healthy := true


func _init(dir_path: String) -> void:
	root_dir = dir_path
	_open()


func main_path() -> String:
	return root_dir.path_join(FILE_NAME)


func is_healthy() -> bool:
	return _healthy


func get_record(collection: String, key: String) -> Dictionary:
	var bucket: Dictionary = _data.get(collection, {})
	if not bucket.has(key):
		return {}
	var rec: Dictionary = bucket[key]
	return rec.duplicate(true)


func has_record(collection: String, key: String) -> bool:
	var bucket: Dictionary = _data.get(collection, {})
	return bucket.has(key)


func list_records(collection: String) -> Array:
	var bucket: Dictionary = _data.get(collection, {})
	var keys: Array = bucket.keys()
	keys.sort()
	var out: Array = []
	for k in keys:
		var rec: Dictionary = bucket[k]
		out.append(rec.duplicate(true))
	return out


func commit(ops: Array) -> Dictionary:
	if not _healthy:
		return _fail("armazenamento_ilegivel")
	var problem := _validate(ops)
	if problem != "":
		return _fail(problem)
	var undo: Array = []
	for op: Dictionary in ops:
		_apply(op, undo)
	var err := _flush_to_disk()
	if err != "":
		_rollback(undo)
		return _fail(err)
	return {"ok": true, "error": ""}


# --- Validação e memória ---

func _validate(ops: Array) -> String:
	var seen: Dictionary = {}
	for op: Dictionary in ops:
		var kind: String = op.get("op", "")
		var collection: String = op.get("collection", "")
		var key: String = op.get("key", "")
		if collection == "" or key == "" or not (op.get("value") is Dictionary):
			return "operacao_invalida"
		if kind != "insert" and kind != "upsert":
			return "operacao_invalida"
		var id := "%s/%s" % [collection, key]
		if kind == "insert" and (has_record(collection, key) or seen.has(id)):
			return "chave_duplicada:" + id
		if kind == "upsert" and collection in INSERT_ONLY and (has_record(collection, key) or seen.has(id)):
			return "somente_insercao:" + id
		seen[id] = true
	return ""


func _apply(op: Dictionary, undo: Array) -> void:
	var collection: String = op["collection"]
	var key: String = op["key"]
	if not _data.has(collection):
		_data[collection] = {}
	var bucket: Dictionary = _data[collection]
	var had := bucket.has(key)
	var old: Variant = bucket[key] if had else null
	undo.append({"collection": collection, "key": key, "had": had, "old": old})
	var value: Dictionary = op["value"]
	bucket[key] = value.duplicate(true)


func _rollback(undo: Array) -> void:
	for i in range(undo.size() - 1, -1, -1):
		var u: Dictionary = undo[i]
		var bucket: Dictionary = _data[u["collection"]]
		if u["had"]:
			bucket[u["key"]] = u["old"]
		else:
			bucket.erase(u["key"])


func _fail(message: String) -> Dictionary:
	last_error = message
	return {"ok": false, "error": message}


# --- Disco ---

func _open() -> void:
	var err := DirAccess.make_dir_recursive_absolute(root_dir)
	if err != OK and not DirAccess.dir_exists_absolute(root_dir):
		_healthy = false
		last_error = "pasta_indisponivel"
		return
	var main := main_path()
	var prev := main + PREV_SUFFIX
	if not FileAccess.file_exists(main) and not FileAccess.file_exists(prev):
		return  # base nova
	var loaded := _read_file(main)
	if loaded.is_empty():
		loaded = _read_file(prev)
	if loaded.is_empty():
		_healthy = false
		last_error = "arquivo_ilegivel"
		return
	_data = loaded


func _read_file(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var text := FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary):
		return {}
	var root: Dictionary = parsed
	if not (root.get("collections") is Dictionary):
		return {}
	var cols: Dictionary = _normalize(root["collections"])
	return cols


## O JSON devolve todo número como float; números inteiros voltam a int.
func _normalize(value: Variant) -> Variant:
	if value is Dictionary:
		var d: Dictionary = value
		var out := {}
		for k in d:
			out[k] = _normalize(d[k])
		return out
	if value is Array:
		var a: Array = value
		var out_a: Array = []
		for item in a:
			out_a.append(_normalize(item))
		return out_a
	if value is float:
		var f: float = value
		if is_equal_approx(f, round(f)) and absf(f) < 9.0e15:
			return int(f)
	return value


func _flush_to_disk() -> String:
	if simulate_write_failures > 0:
		simulate_write_failures -= 1
		return "escrita_simulada_falhou"
	var main := main_path()
	var tmp := main + TMP_SUFFIX
	var text := JSON.stringify({"version": FORMAT_VERSION, "collections": _data}, "\t")
	var file := FileAccess.open(tmp, FileAccess.WRITE)
	if file == null:
		return "nao_abriu_temporario"
	file.store_string(text)
	file.flush()
	var write_err := file.get_error()
	file.close()
	if write_err != OK:
		return "escrita_falhou"
	if FileAccess.file_exists(main):
		if DirAccess.copy_absolute(main, main + PREV_SUFFIX) != OK:
			return "copia_anterior_falhou"
	if DirAccess.rename_absolute(tmp, main) != OK:
		return "renomear_falhou"
	return ""
