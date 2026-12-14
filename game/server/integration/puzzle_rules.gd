class_name PuzzleRules
extends RefCounted
## Regras comuns dos quebra-cabeças (servidor, puro). Uma área é um retângulo no plano XZ, centrado em
## `center`, com `size` (x, z). Quem ocupa uma área é uma pessoa (posição em people) ou um eco autorizado.

const SOURCE_PERSON := "person"
const SOURCE_ECHO := "echo"
const SOURCE_ANY := "any"
const RULES: Array[String] = [SOURCE_PERSON, SOURCE_ECHO, SOURCE_ANY]


static func is_rule(rule: String) -> bool:
	return RULES.has(rule)


static func inside(pos: Vector3, center: Vector3, size: Vector2) -> bool:
	var half := size * 0.5
	return absf(pos.x - center.x) <= half.x and absf(pos.z - center.z) <= half.y


## Está a área ocupada, pela regra? people: {id: Vector3}. echoes: [{id, position, authorized}].
static func occupied(rule: String, center: Vector3, size: Vector2, people: Dictionary, echoes: Array) -> bool:
	if rule != SOURCE_ECHO:
		for pid in people:
			if inside(people[pid], center, size):
				return true
	if rule != SOURCE_PERSON:
		for echo in echoes:
			if bool(echo.get("authorized", false)) and inside(echo.get("position", Vector3.INF), center, size):
				return true
	return false
