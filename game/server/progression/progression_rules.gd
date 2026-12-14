class_name ProgressionRules
extends RefCounted
## Tabelas de recompensa e de desbloqueio (06-Progressao). Valores de balanceamento vivem aqui.

const STAGE_TEMPLO := "templo"
const STAGE_PONTE := "ponte"
const STAGE_SINO := "sino"

const STAGE_REWARDS := {
	"templo": {"xp": 120, "conchas": 40, "fragmentos": 2, "piece": false},
	"ponte": {"xp": 180, "conchas": 60, "fragmentos": 3, "piece": true},
	"sino": {"xp": 0, "conchas": 0, "fragmentos": 0, "piece": false},
}
const FIRST_BELL_BONUS_XP := 200

const SCHOOLS: Array[String] = ["mare", "brasa", "vendaval"]
const TECHNIQUES_PER_SCHOOL := 4
## Quantas técnicas da escola principal estão liberadas: 2 no nível 1, 3 no 3 e 4 no 5.
const TECHNIQUE_UNLOCK_LEVELS: Array[int] = [1, 3, 5]
const TECHNIQUE_BASE_COUNT := 2
const BENCH_LEVEL := 5
const SECONDARY_SCHOOL_MAX_EQUIPPED := 2

## Espaços de escolha: nível de liberação e opções válidas.
const CHOICE_SLOTS := {
	"passiva_1": {"level": 10, "options": ["vigor_10", "mana_10"]},
	"escola_2": {"level": 15, "options": ["mare", "brasa", "vendaval"]},
	"passiva_2": {"level": 20, "options": ["esquiva_apos_guarda_perfeita", "mana_ao_ativar_placa"]},
	"escola_3": {"level": 20, "options": ["mare", "brasa", "vendaval"]},
}


static func stage_reward(stage: String) -> Dictionary:
	if not STAGE_REWARDS.has(stage):
		return {}
	var r: Dictionary = STAGE_REWARDS[stage]
	return r.duplicate(true)


static func technique_count_unlocked(level: int) -> int:
	var count := TECHNIQUE_BASE_COUNT
	for i in range(1, TECHNIQUE_UNLOCK_LEVELS.size()):
		if level >= TECHNIQUE_UNLOCK_LEVELS[i]:
			count += 1
	return count


static func technique_id(school: String, index: int) -> String:
	return "%s_%d" % [school, index]


static func bench_unlocked(level: int) -> bool:
	return level >= BENCH_LEVEL


## Textos do que passou a valer entre dois níveis (para o resumo de recompensa).
static func unlock_notices(old_level: int, new_level: int) -> Array:
	var out: Array = []
	for lv in range(old_level + 1, new_level + 1):
		if lv in TECHNIQUE_UNLOCK_LEVELS:
			out.append("tecnica_liberada:nivel_%d" % lv)
		if lv == BENCH_LEVEL:
			out.append("bancada")
		for slot: String in CHOICE_SLOTS:
			var info: Dictionary = CHOICE_SLOTS[slot]
			if int(info["level"]) == lv:
				out.append("escolha:" + slot)
	return out
