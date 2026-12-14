class_name ComboCombat
extends RefCounted
## Acerto de um golpe de combo no servidor: forma do golpe, dano com o coeficiente do arquivo,
## empurrão do alvo pequeno, molhado, marca e estouro da marca (Brasa). Quem decide qual golpe sai e
## quando é a simulação (CharacterSim); aqui só se resolve o que acertou.

const DEFAULT_FACING := Vector3(0.0, 0.0, -1.0)


## Resolve um golpe do jogador `caster`. Devolve os ids atingidos (o estouro conta como acerto do alvo).
static func resolve(world: CombatWorld, caster: CombatantState, move: ComboMove, combo: ComboSet,
		bonus: bool) -> Array[String]:
	var dir := HitShapes.flat_dir(caster.facing)
	if dir == Vector3.ZERO:
		dir = DEFAULT_FACING
	var coef := move.coef * (1.0 + combo.technique_bonus) if bonus else move.coef
	var hits: Array[String] = []
	for t in _targets(world, caster, move, dir):
		if _strike(world, caster, t, move, coef, combo):
			hits.append(t.id)
	return hits


static func _targets(world: CombatWorld, caster: CombatantState, move: ComboMove, dir: Vector3) -> Array[CombatantState]:
	var out: Array[CombatantState] = []
	for t in world.enemies_of(caster):
		if _inside(move, caster.position, dir, t.position):
			out.append(t)
	return out


static func _inside(move: ComboMove, origin: Vector3, dir: Vector3, p: Vector3) -> bool:
	match move.shape:
		"cone":
			return HitShapes.in_cone(origin, dir, move.range_m, move.arc_deg, p)
		"line":
			return HitShapes.in_line(origin, dir, move.range_m, move.width_m, p)
		"circle":
			return HitShapes.in_circle(origin + dir * move.offset_m, move.radius_m, p)
	return false


static func _strike(world: CombatWorld, caster: CombatantState, t: CombatantState, move: ComboMove,
		coef: float, combo: ComboSet) -> bool:
	var had_mark := t.mark_left > 0.0 and t.mark_by == caster.id
	var origin := caster.position
	var res := world.apply_damage(t.id, caster.power, coef, origin, caster.id, {"kind": "combo"})
	if res["result"] != "hit":
		return false
	if had_mark:
		t.mark_left = 0.0
		t.mark_by = ""
		if t.is_alive() and combo.mark_explode_coef > 0.0:
			world.apply_damage(t.id, caster.power, combo.mark_explode_coef, t.position, caster.id, {"kind": "marca"})
			world.emit("mark_detonated", {"target": t.id, "source": caster.id})
	if move.push_m > 0.0 and t.is_alive():
		world.push_away(t, origin, move.push_m, caster.id)
	if move.wet_s > 0.0:
		t.wet_left = maxf(t.wet_left, move.wet_s)
		world.emit("status", {"target": t.id, "status": "wet", "seconds": t.wet_left})
	if move.mark_s > 0.0:
		t.mark_left = move.mark_s
		t.mark_by = caster.id
		world.emit("status", {"target": t.id, "status": "mark", "seconds": move.mark_s})
	return true
