class_name PuzzleEchoPlatform
extends RefCounted
## Plataforma de eco (14-Roteiro, capítulos 3 e 11): o corpo (tábuas, pedra, viga) só é sólido enquanto
## o gatilho está ocupado pela regra escolhida. Sem gatilho ocupado, não existe, e ninguém cai nele.
## A ponte usa regra "any" (eco ou pessoa segura o gatilho); a viga da Forja usa "echo".
## Evento: platform_solid_changed {platform_id, solid} só na mudança.

var platform_id: String
var trigger_center: Vector3
var trigger_size: Vector2
var trigger_rule: String
var body_center: Vector3
var body_size: Vector2
var solid := false


func _init(p_id: String, p_trigger_center: Vector3, p_body_center: Vector3, p_body_size: Vector2,
		p_rule: String = PuzzleRules.SOURCE_ANY, p_trigger_size: Vector2 = PuzzleDoublePlate.DEFAULT_SIZE) -> void:
	platform_id = p_id
	trigger_center = p_trigger_center
	trigger_size = p_trigger_size
	trigger_rule = p_rule
	body_center = p_body_center
	body_size = p_body_size
	if not PuzzleRules.is_rule(p_rule):
		push_error("PuzzleEchoPlatform '%s': regra inválida" % p_id)


func step(people: Dictionary, echoes: Array) -> Array[Dictionary]:
	var now := PuzzleRules.occupied(trigger_rule, trigger_center, trigger_size, people, echoes)
	if now == solid:
		return []
	solid = now
	return [{"type": "platform_solid_changed", "platform_id": platform_id, "solid": solid}]


## Pode alguém ficar em `pos` sobre o corpo agora?
func can_stand(pos: Vector3) -> bool:
	return solid and PuzzleRules.inside(pos, body_center, body_size)
