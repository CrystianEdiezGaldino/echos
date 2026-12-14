class_name RenderVfxCatalog
extends RefCounted
## Catálogo dos efeitos em flipbook (art/vfx/flipbooks): lê manifesto.json e os atlas <nome>.json.
## Sem cena e sem estado: devolve dicionários que o RenderFlipbook toca.
## Técnicas usam ids de shared/data/abilities; effect_for_ability() traduz id + fase para o nome do efeito.

const DIR := "res://art/vfx/flipbooks/"
const MANIFEST_FILE := "manifesto.json"
const GROUND_TAG := "visto de cima"   # tipo no manifesto dos efeitos deitados no chão
const PROJECTILE_TAG := "proj"        # tipo no manifesto dos projéteis (billboard, aponta para +X)
const FAMILIES := ["mare", "brasa", "vendaval"]
## Derivados do catálogo: nome -> base (efeito do manifesto), cor do tingimento, escala e altura (m acima do pé).
## "estado-fortalecido" é o brilho quente subindo (chamas de estado-queimando em dourado, maiores).
const TINTED := {
	"estado-fortalecido": {"base": "estado-queimando", "cor": "#FFC85C", "escala": 1.6},
}

const FASE_LANCAR := "lancar"
const FASE_IMPACTO := "impacto"
const FASE_DESPERTAR := "despertar"
const FASE_EXPLOSAO := "explosao"
const FASE_VAPOR := "vapor"
const LAUNCH_OVERRIDES := {"brasa_estopim": "brasa-estopim-marca"}
const EXPLOSION_EFFECT := "brasa-estopim-explosao"
const VAPOR_EFFECT := "vapor"
const IMPACT_SUFFIX := "-impacto"
const WAKE_PREFIX := "despertar-"
const ID_SEPARATOR := "_"
const NAME_SEPARATOR := "-"

const DEFAULT_FPS := 24.0
const CENTER_PIVOT := Vector2(0.5, 0.5)


## Nome -> entrada, na ordem do manifesto. Vazio (com push_error) se o manifesto não carregar.
## Depois do manifesto entram os derivados (TINTED): mesmo flipbook, outra cor e escala.
static func load_entries() -> Dictionary:
	var entries := {}
	var listed: Array = _read_json(DIR + MANIFEST_FILE).get("efeitos", [])
	if listed.is_empty():
		push_error("RenderVfxCatalog: manifesto sem efeitos em %s" % DIR)
		return entries
	for raw in listed:
		var entry := _entry_from(raw)
		if not entry.is_empty():
			entries[entry["nome"]] = entry
	for nome in TINTED:
		_add_tinted(entries, nome, TINTED[nome])
	return entries


## Efeito derivado: a textura de outro efeito, tingida e com escala própria. Sem base no catálogo, avisa e pula.
static func _add_tinted(entries: Dictionary, nome: String, spec: Dictionary) -> void:
	var base_name := str(spec.get("base", ""))
	if not entries.has(base_name):
		push_error("RenderVfxCatalog: derivado '%s' sem o efeito base '%s'" % [nome, base_name])
		return
	var entry: Dictionary = entries[base_name].duplicate()
	entry["nome"] = nome
	entry["cor"] = Color(str(spec.get("cor", "#FFFFFF")))
	entry["escala_m"] = float(entry["escala_m"]) * float(spec.get("escala", 1.0))
	entry["altura"] = float(spec.get("altura", entry.get("altura", 0.0)))
	entries[nome] = entry


## Nome do efeito para uma técnica e fase. Ex.: ("mare_arco", "lancar") -> "mare-arco".
## Devolve "" (com push_error) se a técnica ou a fase não existirem.
static func effect_for_ability(ability_id: String, fase: String) -> String:
	var family := ability_id.get_slice(ID_SEPARATOR, 0)
	if not FAMILIES.has(family):
		push_error("RenderVfxCatalog: técnica sem família conhecida '%s'" % ability_id)
		return ""
	match fase:
		FASE_LANCAR:
			return str(LAUNCH_OVERRIDES.get(ability_id, ability_id.replace(ID_SEPARATOR, NAME_SEPARATOR)))
		FASE_IMPACTO:
			return family + IMPACT_SUFFIX
		FASE_DESPERTAR:
			return WAKE_PREFIX + family
		FASE_EXPLOSAO:
			return EXPLOSION_EFFECT
		FASE_VAPOR:
			return VAPOR_EFFECT
	push_error("RenderVfxCatalog: fase desconhecida '%s'" % fase)
	return ""


## Tamanho padrão do quad em metros (largura = escala do manifesto; altura pela proporção do quadro).
static func default_size(entry: Dictionary) -> Vector2:
	var quadro: Vector2 = entry["quadro_px"]
	var largura: float = entry["escala_m"]
	return Vector2(largura, largura * quadro.y / maxf(quadro.x, 1.0))


static func _entry_from(raw: Variant) -> Dictionary:
	if typeof(raw) != TYPE_DICTIONARY:
		return {}
	var nome := str(raw.get("nome", ""))
	var frames := int(raw.get("quadros", 0))
	var atlas := _read_json(DIR + str(raw.get("atlas", "")))
	var meta: Dictionary = atlas.get("meta", {})
	if nome.is_empty() or frames <= 0 or int(meta.get("frameCount", 0)) != frames:
		push_error("RenderVfxCatalog: efeito inconsistente '%s' (manifesto e atlas divergem)" % nome)
		return {}
	var tipo := str(raw.get("tipo", ""))
	return {
		"nome": nome,
		"textura": DIR + str(raw.get("imagem", "")),
		"quadros": frames,
		"quadro_px": _vec2(raw.get("quadro_px", [0, 0])),
		"fps": float(raw.get("fps", DEFAULT_FPS)),
		"laco": bool(raw.get("laco", false)),
		"duracao": float(raw.get("duracao_s", 0.0)),
		"pivo": _vec2(raw.get("pivo", [CENTER_PIVOT.x, CENTER_PIVOT.y]), CENTER_PIVOT),
		"escala_m": float(raw.get("escala_effekseer_m", 1.0)),
		"altura": float(raw.get("altura_m", 0.0)),
		"chao": tipo.contains(GROUND_TAG),
		"projetil": tipo.contains(PROJECTILE_TAG),
	}


static func _vec2(value: Variant, fallback: Vector2 = Vector2.ZERO) -> Vector2:
	if typeof(value) != TYPE_ARRAY or value.size() < 2:
		return fallback
	return Vector2(float(value[0]), float(value[1]))


static func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		push_error("RenderVfxCatalog: arquivo não encontrado %s" % path)
		return {}
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(data) != TYPE_DICTIONARY:
		push_error("RenderVfxCatalog: JSON inválido em %s" % path)
		return {}
	return data
