class_name EquipmentRules
extends RefCounted
## Regras das peças de equipamento: graus, bônus, custos de melhoria e desmontagem.

const SLOTS: Array[String] = ["foco", "veste", "talisma"]
const SLOT_STAT := {"foco": "poder", "veste": "defesa", "talisma": "mana"}
const GRADES: Array[String] = ["comum", "raro", "reliquia"]
const GRADE_BONUS: Array[int] = [5, 10, 15]
## Chance de cada grau em uma peça nova (soma 1.0): 75% comum, 22% raro, 3% relíquia.
const GRADE_ODDS: Array[float] = [0.75, 0.22, 0.03]
## Custo para subir a partir do grau (índice 0 = comum→raro, 1 = raro→relíquia).
const UPGRADE_COST: Array[Dictionary] = [
	{"conchas": 150, "fragmentos": 8},
	{"conchas": 600, "fragmentos": 30},
]
const DISMANTLE_FRAGMENTS: Array[int] = [1, 3, 6]


static func grade_index(grade: String) -> int:
	return GRADES.find(grade)


static func roll_grade(rng: RandomNumberGenerator) -> String:
	var roll := rng.randf()
	var acc := 0.0
	for i in GRADES.size():
		acc += GRADE_ODDS[i]
		if roll < acc:
			return GRADES[i]
	return GRADES[0]


static func make_piece(piece_id: String, slot: String, grade: String) -> Dictionary:
	return {"id": piece_id, "slot": slot, "grade": grade}


static func bonus_for(piece: Dictionary) -> int:
	var idx := grade_index(String(piece.get("grade", "")))
	return GRADE_BONUS[idx] if idx >= 0 else 0


## Soma dos bônus das peças equipadas: {poder, defesa, mana}.
static func total_bonus(equipped_pieces: Array) -> Dictionary:
	var out := {"poder": 0, "defesa": 0, "mana": 0}
	for piece: Dictionary in equipped_pieces:
		var stat: String = SLOT_STAT.get(String(piece.get("slot", "")), "")
		if stat != "":
			out[stat] = int(out[stat]) + bonus_for(piece)
	return out


## Custo de melhoria da peça, ou {} se já é relíquia.
static func upgrade_cost(grade: String) -> Dictionary:
	var idx := grade_index(grade)
	if idx < 0 or idx >= UPGRADE_COST.size():
		return {}
	return UPGRADE_COST[idx].duplicate()


static func dismantle_yield(grade: String) -> int:
	var idx := grade_index(grade)
	return DISMANTLE_FRAGMENTS[idx] if idx >= 0 else 0
