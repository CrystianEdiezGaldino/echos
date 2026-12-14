class_name EncounterData
extends RefCounted
## Dados de encontro por ilha (shared/data/encounters/<ilha>.json), só leitura e validação.
## Formato: {"ilha": str, "encontros": [{"id", "gatilho", "semente"?, "inimigos": [{"ficha", "pos": [x,y,z]}]}]}
## Gatilho: "inicio" | "evento:<nome>" | "encontro:<id>" (um encontro anterior do mesmo arquivo, concluído).
## pos é relativa ao ponto de entrada da ilha (metros). Máximo de 3 encontros e 4 inimigos por encontro.

const DIR := "res://shared/data/encounters/"
const DEFAULT_SEED := 2026
const MAX_ENCOUNTERS := 3
const MAX_ENEMIES := 4
const TRIGGER_START := "inicio"
const TRIGGER_EVENT_PREFIX := "evento:"
const TRIGGER_ENCOUNTER_PREFIX := "encontro:"
const SIRI_ID := "siri_de_sal"


## Lista de fichas aceitas: as do bestiário (AiEnemyRoster) e o Siri de Sal (classe própria).
static func known_fichas() -> Array[String]:
	var out: Array[String] = []
	out.assign(AiEnemyRoster.IDS)
	out.append(SIRI_ID)
	return out


static func load_island(island_id: String) -> Dictionary:
	var path := DIR + island_id + ".json"
	if not FileAccess.file_exists(path):
		push_error("EncounterData: arquivo ausente '%s'" % path)
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("EncounterData: JSON inválido em '%s'" % path)
		return {}
	return parsed


## Lista de erros de validação (vazia = válido). Não lança: quem chama decide.
static func validate(data: Dictionary) -> Array[String]:
	var errors: Array[String] = []
	if str(data.get("ilha", "")) == "":
		errors.append("falta 'ilha'")
	var encounters: Variant = data.get("encontros", null)
	if typeof(encounters) != TYPE_ARRAY or (encounters as Array).is_empty():
		errors.append("'encontros' deve ser uma lista com ao menos um encontro")
		return errors
	if (encounters as Array).size() > MAX_ENCOUNTERS:
		errors.append("mais de %d encontros" % MAX_ENCOUNTERS)
	var seen: Array[String] = []
	for enc in encounters:
		_validate_encounter(enc, seen, errors)
	return errors


static func _validate_encounter(enc: Variant, seen: Array[String], errors: Array[String]) -> void:
	if typeof(enc) != TYPE_DICTIONARY:
		errors.append("encontro que não é um objeto")
		return
	var id := str(enc.get("id", ""))
	if id == "" or seen.has(id):
		errors.append("encontro sem id ou repetido: '%s'" % id)
	var trigger := str(enc.get("gatilho", ""))
	if not _trigger_ok(trigger, seen):
		errors.append("gatilho inválido em '%s': '%s'" % [id, trigger])
	var enemies: Variant = enc.get("inimigos", null)
	if typeof(enemies) != TYPE_ARRAY or (enemies as Array).is_empty() or (enemies as Array).size() > MAX_ENEMIES:
		errors.append("'%s' precisa de 1 a %d inimigos" % [id, MAX_ENEMIES])
	else:
		for e in enemies:
			_validate_enemy(id, e, errors)
	seen.append(id)


static func _trigger_ok(trigger: String, seen: Array[String]) -> bool:
	if trigger == TRIGGER_START:
		return true
	if trigger.begins_with(TRIGGER_EVENT_PREFIX):
		return trigger.length() > TRIGGER_EVENT_PREFIX.length()
	if trigger.begins_with(TRIGGER_ENCOUNTER_PREFIX):
		return seen.has(trigger.substr(TRIGGER_ENCOUNTER_PREFIX.length()))
	return false


static func _validate_enemy(encounter_id: String, e: Variant, errors: Array[String]) -> void:
	if typeof(e) != TYPE_DICTIONARY:
		errors.append("inimigo que não é objeto em '%s'" % encounter_id)
		return
	var ficha := str(e.get("ficha", ""))
	if not known_fichas().has(ficha):
		errors.append("ficha desconhecida '%s' em '%s'" % [ficha, encounter_id])
	var pos: Variant = e.get("pos", null)
	if typeof(pos) != TYPE_ARRAY or (pos as Array).size() != 3:
		errors.append("pos com 3 números faltando em '%s'" % encounter_id)


## Vetor de uma posição do JSON ([x, y, z]).
static func vector_of(pos: Array) -> Vector3:
	return Vector3(float(pos[0]), float(pos[1]), float(pos[2]))
