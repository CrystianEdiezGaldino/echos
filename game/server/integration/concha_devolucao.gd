class_name ConchaDevolucao
extends RefCounted
## Conchas devolvidas aos donos no epílogo (14-Roteiro, mudança 22). Dados em shared/data/conchas/costa.json:
## cada uma das doze conchas opcionais da Costa tem um dono do porto e uma frase de volta. Regra pura e
## determinística: dadas as conchas achadas (ids), devolve quem aparece no porto e o que diz, na ordem do arquivo.
## Ids desconhecidos são ignorados; repetidos contam uma vez. Nada aqui toca em rede nem em cena.

const DATA_PATH := "res://shared/data/conchas/costa.json"
const EXPECTED_CONCHAS := 12
const KEY_CONCHAS := "conchas"
const KEY_DONOS := "donos"
const KEY_ID := "id"
const KEY_DONO := "dono"
const KEY_LEMBRANCA := "lembranca"
const KEY_DEVOLUCAO := "devolucao"
const KEY_NOME := "nome"

var _conchas: Array[Dictionary] = []  # {id, dono, lembranca, devolucao}, na ordem do arquivo
var _donos: Dictionary = {}           # dono_id -> {nome, papel}


## Carrega shared/data/conchas/costa.json. Dados inválidos: erro e catálogo vazio.
static func load_default() -> ConchaDevolucao:
	return load_from(DATA_PATH)


static func load_from(path: String) -> ConchaDevolucao:
	if not FileAccess.file_exists(path):
		push_error("ConchaDevolucao: arquivo ausente '%s'" % path)
		return ConchaDevolucao.new()
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("ConchaDevolucao: JSON inválido em '%s'" % path)
		return ConchaDevolucao.new()
	return from_dictionary(parsed)


static func from_dictionary(data: Dictionary) -> ConchaDevolucao:
	var catalog := ConchaDevolucao.new()
	var problems := errors_in(data)
	if not problems.is_empty():
		push_error("ConchaDevolucao: dados inválidos: %s" % "; ".join(PackedStringArray(problems)))
		return catalog
	for dono: Dictionary in data[KEY_DONOS]:
		catalog._donos[str(dono[KEY_ID])] = {KEY_NOME: str(dono[KEY_NOME])}
	for concha: Dictionary in data[KEY_CONCHAS]:
		catalog._conchas.append({
			KEY_ID: str(concha[KEY_ID]), KEY_DONO: str(concha[KEY_DONO]),
			KEY_LEMBRANCA: str(concha[KEY_LEMBRANCA]), KEY_DEVOLUCAO: str(concha[KEY_DEVOLUCAO]),
		})
	return catalog


## Lista de erros do arquivo (vazia = válido): quantidade, ids repetidos, dono inexistente ou dono com mais de uma concha.
static func errors_in(data: Dictionary) -> Array[String]:
	var problems: Array[String] = []
	var conchas: Array = data.get(KEY_CONCHAS, [])
	var donos: Array = data.get(KEY_DONOS, [])
	if conchas.size() != EXPECTED_CONCHAS:
		problems.append("esperadas %d conchas, há %d" % [EXPECTED_CONCHAS, conchas.size()])
	var dono_ids: Dictionary = {}
	for dono: Dictionary in donos:
		dono_ids[str(dono.get(KEY_ID, ""))] = true
	var concha_ids: Dictionary = {}
	var owners_used: Dictionary = {}
	for concha: Dictionary in conchas:
		var id := str(concha.get(KEY_ID, ""))
		var dono := str(concha.get(KEY_DONO, ""))
		if concha_ids.has(id):
			problems.append("concha repetida '%s'" % id)
		concha_ids[id] = true
		if not dono_ids.has(dono):
			problems.append("concha '%s' sem dono cadastrado ('%s')" % [id, dono])
		if owners_used.has(dono):
			problems.append("dono '%s' com mais de uma concha" % dono)
		owners_used[dono] = true
	return problems


func concha_ids() -> Array[String]:
	var ids: Array[String] = []
	for concha in _conchas:
		ids.append(str(concha[KEY_ID]))
	return ids


func lembranca(concha_id: String) -> String:
	for concha in _conchas:
		if str(concha[KEY_ID]) == concha_id:
			return str(concha[KEY_LEMBRANCA])
	return ""


## Quem aparece no porto e o que diz: uma entrada por concha achada, na ordem do arquivo.
## Cada entrada: {concha, dono, nome, frase}. Sem concha achada, ninguém aparece.
func resolve(found: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for concha in _conchas:
		if not found.has(concha[KEY_ID]):
			continue
		var dono := str(concha[KEY_DONO])
		out.append({
			"concha": str(concha[KEY_ID]), "dono": dono,
			"nome": str(_donos[dono][KEY_NOME]), "frase": str(concha[KEY_DEVOLUCAO]),
		})
	return out
