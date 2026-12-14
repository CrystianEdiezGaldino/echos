class_name GroundStrikes
extends RefCounted
## Golpes rasteiros dos chefes da sala de prova (Cervo, Garça, Guardião). O pulo passa por cima deles, como as
## ondas do treino (CombatantState.clears_ground_hazard). Golpes altos ou corporais ficam fora da lista e
## acertam quem pula. A chave é o `kind` do golpe. A IA é de outra frente: a regra mora aqui, na integração.

const KINDS := [
	"cervo_anel",                 # Cervo da Maré, fase 2 em diante: anel de sal no chão
	"garca_de_cinza_pouso",       # Garça: onda do pouso, círculo de 3 m
	"guardiao_eclipse_espelho",   # Guardião: faixa no chão que repete o avanço do jogador
	"guardiao_eclipse_anel",      # Guardião: anel com as duas placas
]


static func is_ground(kind: String) -> bool:
	return KINDS.has(kind)


## Aplica um golpe da IA (evento "hit") ao CombatWorld. Rasteiro e com o alvo no ar: esquiva por pulo, sem dano.
## Os demais seguem para o CombatWorld (guarda, esquiva, segunda chance).
static func apply_hit(world: CombatWorld, e: Dictionary, from: Vector3) -> void:
	var alvo := str(e["alvo"])
	var kind := str(e["kind"])
	var source := str(e["source"])
	var target := world.get_combatant(alvo)
	if target == null:
		return
	if is_ground(kind) and target.clears_ground_hazard():
		world.emit("dodged", {"target": alvo, "source": source, "by": "jump"})
		return
	world.apply_damage(alvo, float(e["base"]), 1.0, from, source, {"kind": kind})
