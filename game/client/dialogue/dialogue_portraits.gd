class_name DialoguePortraits
extends RefCounted
## Onde mora o retrato de cada falante. Trocar o rascunho pela arte final é só soltar o PNG
## no caminho certo (especificação em Docs/08-Interface-Audio.md, "Retratos de diálogo"):
##   res://client/dialogue/portraits/<tipo>/<id>.png              neutro (obrigatório)
##   res://client/dialogue/portraits/<tipo>/<id>_<expressão>.png  variação (opcional)
## <tipo> é "npc" ou "mob". Sem a variação, usa o neutro; sem o neutro, o caminho antigo do
## JSON ("portrait"); sem nada, a caixa mostra o provisório genérico com a inicial.

const ROOT := "res://client/dialogue/portraits"
const KINDS: Array[String] = ["npc", "mob"]
const PLACEHOLDER := "res://art/ui/dialogo/retrato-provisorio.png"
const FILE_SIZE := Vector2i(1024, 1280)  # px do arquivo (4:5)

static var _cache: Dictionary = {}


## Caminhos em ordem de preferência. Vazio se tipo ou id forem inválidos.
static func candidates(kind: String, id: String, expression: String = "", legacy: String = "") -> Array[String]:
	var out: Array[String] = []
	if not KINDS.has(kind) or not _valid_id(id):
		return out
	if expression != "" and _valid_id(expression):
		out.append("%s/%s/%s_%s.png" % [ROOT, kind, id, expression])
	out.append("%s/%s/%s.png" % [ROOT, kind, id])
	if legacy != "":
		out.append(legacy)
	return out


## Primeiro caminho que existe, ou "".
static func resolve(kind: String, id: String, expression: String = "", legacy: String = "") -> String:
	for path in candidates(kind, id, expression, legacy):
		if _exists(path):
			return path
	return ""


## Textura do caminho (cache). Aceita PNG solto ainda não importado pelo editor.
static func load_texture(path: String) -> Texture2D:
	if path == "":
		return null
	if _cache.has(path):
		return _cache[path] as Texture2D
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	elif FileAccess.file_exists(path):
		var img := Image.load_from_file(ProjectSettings.globalize_path(path))
		if img != null and not img.is_empty():
			tex = ImageTexture.create_from_image(img)
	if tex == null:
		push_error("DialoguePortraits: não carregou %s" % path)
		return null
	_cache[path] = tex
	return tex


static func placeholder() -> Texture2D:
	return load_texture(PLACEHOLDER) if _exists(PLACEHOLDER) else null


static func clear_cache() -> void:
	_cache.clear()


static func _exists(path: String) -> bool:
	return ResourceLoader.exists(path) or FileAccess.file_exists(path)


static func _valid_id(id: String) -> bool:
	if id == "":
		return false
	for ch in id:
		if not (ch.is_valid_identifier() or ch.is_valid_int()):
			return false
	return true
