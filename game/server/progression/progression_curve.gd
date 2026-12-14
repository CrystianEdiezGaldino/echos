class_name ProgressionCurve
extends RefCounted
## Curva de XP do personagem (06-Progressao). XP de passe é separado e não passa por aqui.

const MAX_LEVEL := 30
const BASE_XP := 100
const XP_STEP := 40
const HP_PER_LEVEL := 8.0
const POWER_PER_LEVEL := 2.0


## XP para passar do nível n para n+1. No nível máximo, 0.
static func xp_to_next(level: int) -> int:
	if level >= MAX_LEVEL:
		return 0
	return BASE_XP + XP_STEP * (maxi(level, 1) - 1)


## XP acumulado necessário para chegar ao nível (do nível 1).
static func total_xp_to_reach(level: int) -> int:
	var total := 0
	for n in range(1, clampi(level, 1, MAX_LEVEL)):
		total += xp_to_next(n)
	return total


## Soma XP e sobe de nível. Retorna {level, xp, gained, discarded, levels_gained, capped}.
## No nível máximo o XP de personagem cessa: tudo vai para "discarded".
static func apply_xp(level: int, xp: int, amount: int) -> Dictionary:
	var lv := clampi(level, 1, MAX_LEVEL)
	var cur := maxi(xp, 0)
	var gain := maxi(amount, 0)
	if lv >= MAX_LEVEL:
		return {"level": lv, "xp": 0, "gained": 0, "discarded": gain, "levels_gained": 0, "capped": true}
	cur += gain
	var start := lv
	while lv < MAX_LEVEL and cur >= xp_to_next(lv):
		cur -= xp_to_next(lv)
		lv += 1
	var discarded := 0
	if lv >= MAX_LEVEL:
		discarded = cur
		cur = 0
	return {"level": lv, "xp": cur, "gained": gain - discarded, "discarded": discarded,
		"levels_gained": lv - start, "capped": lv >= MAX_LEVEL}


static func hp_max(level: int) -> float:
	return GameConst.BASE_HP + HP_PER_LEVEL * (clampi(level, 1, MAX_LEVEL) - 1)


static func power(level: int) -> float:
	return GameConst.BASE_POWER + POWER_PER_LEVEL * (clampi(level, 1, MAX_LEVEL) - 1)
