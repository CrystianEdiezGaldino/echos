class_name ObjectiveFall
extends RefCounted
## Regras de queda. Na expedição custa 10% do PV máximo (mínimo 1 PV de perda), sem nunca
## matar: o jogador fica com ao menos 1 PV. Na sala de treino não há custo (falha de treino).


## PV perdidos numa queda de expedição.
static func expedition_hp_loss(hp_current: int, hp_max: int) -> int:
	var raw := maxi(roundi(float(hp_max) * GameConst.EXPEDITION_FALL_PENALTY), 1)
	return clampi(raw, 0, maxi(hp_current - 1, 0))
