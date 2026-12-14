class_name CombatFixture
extends RefCounted
## Montagem comum dos testes de combate.

const DT := 1.0 / 30.0


## Mundo com o jogador "p1" na origem olhando para -Z, todas as técnicas liberadas em Q/R/F/C.
static func world_with_caster(slots: Dictionary = {}) -> CombatWorld:
	var w := CombatWorld.new()
	w.add_combatant(CombatantState.make_player("p1", Vector3.ZERO))
	var use_slots := slots
	if use_slots.is_empty():
		use_slots = {"Q": "mare_arco", "R": "mare_corrente", "F": "mare_lago", "C": "mare_cupula"}
	w.abilities.set_loadout("p1", AbilitySystem.ABILITY_IDS, use_slots)
	return w


static func enemy(w: CombatWorld, id: String, pos: Vector3, hp: float = 1000.0, defense: float = 0.0,
		size: String = CombatantState.SIZE_NORMAL) -> CombatantState:
	var e := CombatantState.make_enemy(id, hp, 30.0, defense, size, pos)
	w.add_combatant(e)
	return e


static func run(w: CombatWorld, seconds: float) -> void:
	var steps := int(round(seconds / DT))
	for i in steps:
		w.step(DT)


static func count_events(events: Array[Dictionary], type: String) -> int:
	var n := 0
	for e in events:
		if e["type"] == type:
			n += 1
	return n
