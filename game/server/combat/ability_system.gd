class_name AbilitySystem
extends RefCounted
## Técnicas (12 do lançamento). Valida TUDO antes de gastar: liberação, estado, recarga,
## mana, alvo, alcance e colisão. Técnica inválida não consome nada.
## Maré, Brasa e Vendaval implementadas a partir dos dados em shared/data/abilities/.
##
## aim = {dir: Vector3, point: Vector3, target_id: String}; tudo opcional (dir padrão = facing).
## Resultado de cast: {ok, reason, ability, cooldowns}. Motivos de recusa: "desconhecido",
## "desconhecida", "nao_implementada", "bloqueada", "slot_vazio", "caido", "esquivando", "recarga",
## "mana", "sem_alvo", "fora_de_alcance", "bloqueado_por_colisao".

const DEFS_DIR := "res://shared/data/abilities/"
const ABILITY_IDS: Array[String] = [
	"mare_arco", "mare_corrente", "mare_lago", "mare_cupula",
	"brasa_faisca", "brasa_rastro", "brasa_fornalha", "brasa_estopim",
	"vendaval_lamina", "vendaval_salto", "vendaval_vortice", "vendaval_moncao",
]
const SLOT_NAMES: Array[String] = ["Q", "R", "F", "C"]
const VAPOR_COEFFICIENT := 0.6
const VAPOR_RADIUS := 2.0
const VAPOR_LOCK := 4.0
const MARK_PICK_RADIUS := 1.5
const EPS := 0.000001

var defs: Dictionary = {}   # id -> AbilityDef

var _world_ref: WeakRef
var _timed: Array[Dictionary] = []


func _init(world: CombatWorld) -> void:
	_world_ref = weakref(world)
	for id in ABILITY_IDS:
		var def := load(DEFS_DIR + id + ".tres") as AbilityDef
		if def == null:
			push_error("AbilitySystem: técnica não carregou: %s" % id)
			continue
		defs[id] = def


func _world() -> CombatWorld:
	return _world_ref.get_ref() as CombatWorld


func get_def(id: String) -> AbilityDef:
	return defs.get(id) as AbilityDef


# --- Liberação e slots (a lista liberada vem da Progressão) ---

## Define técnicas liberadas e o mapa slot -> técnica. Retorna os slots recusados.
func set_loadout(caster_id: String, unlocked: Array, slots: Dictionary) -> Array[String]:
	var rejected: Array[String] = []
	var c := _world().get_combatant(caster_id)
	if c == null:
		return rejected
	c.unlocked.clear()
	for id in unlocked:
		c.unlocked.append(str(id))
	c.slots.clear()
	for slot in slots:
		var ability_id := str(slots[slot])
		if str(slot) in SLOT_NAMES and ability_id in c.unlocked and defs.has(ability_id):
			c.slots[str(slot)] = ability_id
		else:
			rejected.append(str(slot))
	return rejected


func cooldowns_by_slot(c: CombatantState) -> Dictionary:
	var out := {}
	for slot in c.slots:
		out[slot] = float(c.cooldowns.get(c.slots[slot], 0.0))
	return out


# --- Lançamento ---

func cast_slot(caster_id: String, slot: String, aim: Dictionary = {}) -> Dictionary:
	var c := _world().get_combatant(caster_id)
	if c == null:
		return {"ok": false, "reason": "desconhecido"}
	var ability_id: String = c.slots.get(slot, "")
	if ability_id == "":
		return _deny(caster_id, "", "slot_vazio")
	return cast(caster_id, ability_id, aim)


func cast(caster_id: String, ability_id: String, aim: Dictionary = {}) -> Dictionary:
	var w := _world()
	var c := w.get_combatant(caster_id)
	if c == null:
		return {"ok": false, "reason": "desconhecido"}
	var def := get_def(ability_id)
	var reason := _precheck(c, def, ability_id)
	if reason != "":
		return _deny(caster_id, ability_id, reason)
	var plan := _plan(c, def, aim)
	if not plan["ok"]:
		return _deny(caster_id, ability_id, str(plan["reason"]))
	# Tudo validado: só agora gasta.
	c.spend_mana(def.mana_cost)
	c.cooldowns[ability_id] = def.cooldown
	c.on_technique_cast()
	w.cancel_revive_of(c)
	var power := _consume_power(c, def)
	_execute(c, def, plan, power)
	var cds := cooldowns_by_slot(c)
	w.emit("ability_cast", {"caster": caster_id, "ability": ability_id, "shape": def.shape,
			"dir": plan.get("dir", Vector3.ZERO), "point": plan.get("point", c.position),
			"targets": plan.get("targets", [])})
	w.emit("cooldowns", {"id": caster_id, "cooldowns": cds})
	return {"ok": true, "reason": "", "ability": ability_id, "cooldowns": cds}


func _deny(caster_id: String, ability_id: String, reason: String) -> Dictionary:
	_world().emit("ability_denied", {"caster": caster_id, "ability": ability_id, "reason": reason})
	return {"ok": false, "reason": reason, "ability": ability_id}


func _precheck(c: CombatantState, def: AbilityDef, ability_id: String) -> String:
	if def == null:
		return "desconhecida"
	if not def.implemented:
		return "nao_implementada"
	if not ability_id in c.unlocked:
		return "bloqueada"
	if not c.is_alive():
		return "caido"
	if c.is_dodging():
		return "esquivando"
	if float(c.cooldowns.get(ability_id, 0.0)) > EPS:
		return "recarga"
	if c.mana + EPS < def.mana_cost:
		return "mana"
	return ""


func _consume_power(c: CombatantState, def: AbilityDef) -> float:
	var bonus := 0.0
	if def.empower_next <= 0.0 and c.empower_left > 0.0:
		bonus = c.empower_bonus
		c.empower_bonus = 0.0
		c.empower_left = 0.0
	return c.power * (1.0 + bonus)


# --- Planejamento (validação sem efeitos colaterais) ---

func _plan(c: CombatantState, def: AbilityDef, aim: Dictionary) -> Dictionary:
	var dir := _aim_dir(c, aim)
	match def.shape:
		"cone":
			return _need_targets(_cone_targets(c, def, c.position, dir), {"dir": dir})
		"line":
			return _need_targets(_line_targets(c, def, dir), {"dir": dir})
		"projectile":
			var first := _first_in_line(c, def, dir)
			return _need_targets(first, {"dir": dir})
		"circle":
			return _plan_circle(c, def, aim, dir)
		"aura":
			return _need_targets(_allies_in_circle(c, c.position, def.radius_m), {"dir": dir})
		"dash":
			return _plan_dash(c, def, dir)
		"mark":
			return _plan_mark(c, def, aim, dir)
	return {"ok": false, "reason": "desconhecida"}


func _need_targets(targets: Array[CombatantState], extra: Dictionary) -> Dictionary:
	if targets.is_empty():
		return {"ok": false, "reason": "sem_alvo"}
	var ids: Array[String] = []
	for t in targets:
		ids.append(t.id)
	var plan := {"ok": true, "reason": "", "targets": ids}
	plan.merge(extra)
	return plan


func _plan_circle(c: CombatantState, def: AbilityDef, aim: Dictionary, dir: Vector3) -> Dictionary:
	var point: Vector3 = aim.get("point", c.position + dir * def.range_m)
	if HitShapes.distance(c.position, point) > def.range_m + EPS:
		return {"ok": false, "reason": "fora_de_alcance"}
	if HitShapes.is_blocked(_world().blockers, c.position, point):
		return {"ok": false, "reason": "bloqueado_por_colisao"}
	var targets: Array[CombatantState]
	if def.heal_coef_per_sec > 0.0:
		targets = _allies_in_circle(c, point, def.radius_m)
	else:
		targets = _enemies_in_circle(c, point, def.radius_m)
	return _need_targets(targets, {"dir": dir, "point": point})


func _plan_dash(c: CombatantState, def: AbilityDef, dir: Vector3) -> Dictionary:
	var end := c.position + dir * def.range_m
	if HitShapes.is_blocked(_world().blockers, c.position, end):
		return {"ok": false, "reason": "bloqueado_por_colisao"}
	return {"ok": true, "reason": "", "dir": dir, "point": end, "targets": []}


func _plan_mark(c: CombatantState, def: AbilityDef, aim: Dictionary, dir: Vector3) -> Dictionary:
	var w := _world()
	var target: CombatantState = null
	var wanted := str(aim.get("target_id", ""))
	if wanted != "":
		var t := w.get_combatant(wanted)
		if t != null and t.team != c.team and t.is_alive():
			target = t
	else:
		var point: Vector3 = aim.get("point", c.position + dir * def.range_m)
		var best := MARK_PICK_RADIUS
		for t in w.enemies_of(c):
			var d := HitShapes.distance(t.position, point)
			if d <= best:
				best = d
				target = t
	if target == null:
		return {"ok": false, "reason": "sem_alvo"}
	if HitShapes.distance(c.position, target.position) > def.range_m + EPS:
		return {"ok": false, "reason": "fora_de_alcance"}
	if HitShapes.is_blocked(w.blockers, c.position, target.position):
		return {"ok": false, "reason": "bloqueado_por_colisao"}
	return {"ok": true, "reason": "", "dir": dir, "point": target.position, "targets": [target.id]}


func _aim_dir(c: CombatantState, aim: Dictionary) -> Vector3:
	var d: Vector3 = aim.get("dir", Vector3.ZERO)
	d = HitShapes.flat_dir(d)
	if d == Vector3.ZERO:
		d = HitShapes.flat_dir(c.facing)
	if d == Vector3.ZERO:
		d = Vector3(0.0, 0.0, -1.0)
	return d


# --- Seleção de alvos ---

func _visible(c: CombatantState, p: Vector3) -> bool:
	return not HitShapes.is_blocked(_world().blockers, c.position, p)


func _cone_targets(c: CombatantState, def: AbilityDef, origin: Vector3, dir: Vector3) -> Array[CombatantState]:
	var out: Array[CombatantState] = []
	for t in _world().enemies_of(c):
		if HitShapes.in_cone(origin, dir, def.range_m, def.arc_deg, t.position) and _visible(c, t.position):
			out.append(t)
	return out


func _line_targets(c: CombatantState, def: AbilityDef, dir: Vector3) -> Array[CombatantState]:
	var out: Array[CombatantState] = []
	for t in _world().enemies_of(c):
		if HitShapes.in_line(c.position, dir, def.range_m, def.width_m, t.position) and _visible(c, t.position):
			out.append(t)
	return out


func _first_in_line(c: CombatantState, def: AbilityDef, dir: Vector3) -> Array[CombatantState]:
	var best: CombatantState = null
	var best_d := INF
	for t in _line_targets(c, def, dir):
		var d := HitShapes.distance(c.position, t.position)
		if d < best_d:
			best_d = d
			best = t
	var out: Array[CombatantState] = []
	if best != null:
		out.append(best)
	return out


func _enemies_in_circle(c: CombatantState, point: Vector3, radius: float) -> Array[CombatantState]:
	var out: Array[CombatantState] = []
	for t in _world().enemies_of(c):
		if HitShapes.in_circle(point, radius, t.position):
			out.append(t)
	return out


func _allies_in_circle(c: CombatantState, point: Vector3, radius: float) -> Array[CombatantState]:
	var out: Array[CombatantState] = []
	for t in _world().allies_of(c):
		if HitShapes.in_circle(point, radius, t.position):
			out.append(t)
	return out


# --- Execução ---

func _execute(c: CombatantState, def: AbilityDef, plan: Dictionary, power: float) -> void:
	var dir: Vector3 = plan.get("dir", Vector3.ZERO)
	var point: Vector3 = plan.get("point", c.position)
	match def.shape:
		"cone":
			_hit_all(c, def, _cone_targets(c, def, c.position, dir), power, c.position)
			if def.waves > 1:
				_timed.append({"kind": "wave", "left": def.wave_interval, "caster": c.id, "def": def.id,
						"power": power, "origin": c.position, "dir": dir, "waves_left": def.waves - 1})
		"line":
			_hit_all(c, def, _line_targets(c, def, dir), power, c.position, c.position)
		"projectile":
			_hit_all(c, def, _first_in_line(c, def, dir), power, c.position)
		"circle":
			_execute_circle(c, def, point, power)
		"aura":
			_execute_aura(c, def, power)
		"dash":
			_execute_dash(c, def, dir, power)
		"mark":
			_execute_mark(c, def, plan, power)


func _hit_all(c: CombatantState, def: AbilityDef, targets: Array[CombatantState], power: float,
		from: Vector3, pull_point: Variant = null) -> void:
	for t in targets:
		_hit(c, t, def, power, def.coefficient, from)
		if def.pull_m > 0.0 and pull_point != null and t.is_alive():
			_world().displace_toward(t, pull_point, def.pull_m, c.id)


func _hit(c: CombatantState, t: CombatantState, def: AbilityDef, power: float, coefficient: float,
		from: Vector3) -> void:
	var w := _world()
	var res := w.apply_damage(t.id, power, coefficient, from, c.id, {"kind": def.id})
	if res["result"] != "hit":
		return
	if def.wet_seconds > 0.0:
		t.wet_left = maxf(t.wet_left, def.wet_seconds)
		w.emit("status", {"target": t.id, "status": "wet", "seconds": t.wet_left})
	if def.affinity == "brasa":
		_try_vapor(c, t, power)


## Brasa em alvo molhado consome o molhado e gera vapor (uma vez por alvo a cada 4 s).
func _try_vapor(c: CombatantState, t: CombatantState, power: float) -> void:
	if t.wet_left <= 0.0 or t.vapor_lock > 0.0:
		return
	var w := _world()
	t.wet_left = 0.0
	t.vapor_lock = VAPOR_LOCK
	w.emit("vapor", {"center": t.position, "radius": VAPOR_RADIUS, "source": c.id, "target": t.id})
	for e in w.enemies_of(c):
		if HitShapes.in_circle(t.position, VAPOR_RADIUS, e.position):
			w.apply_damage(e.id, power, VAPOR_COEFFICIENT, t.position, c.id, {"kind": "vapor"})


func _execute_circle(c: CombatantState, def: AbilityDef, point: Vector3, power: float) -> void:
	if def.heal_coef_per_sec > 0.0:
		_timed.append({"kind": "heal_zone", "left": def.tick_interval, "caster": c.id, "def": def.id,
				"power": power, "point": point, "ticks_left": int(round(def.duration / def.tick_interval))})
		_world().emit("zone", {"kind": "heal", "center": point, "radius": def.radius_m, "seconds": def.duration})
	elif def.delay > 0.0:
		_timed.append({"kind": "delayed_circle", "left": def.delay, "caster": c.id, "def": def.id,
				"power": power, "point": point})
		_world().emit("telegraph", {"center": point, "radius": def.radius_m, "seconds": def.delay, "source": c.id})
	else:
		_hit_all(c, def, _enemies_in_circle(c, point, def.radius_m), power, point, point)


func _execute_aura(c: CombatantState, def: AbilityDef, power: float) -> void:
	for t in _allies_in_circle(c, c.position, def.radius_m):
		var amount := float(int(round(power * def.shield_coef)))
		t.add_shield(def.id, amount, def.duration)
		_world().emit("shield", {"target": t.id, "amount": int(t.shield_total()), "seconds": def.duration, "source": c.id})


func _execute_dash(c: CombatantState, def: AbilityDef, dir: Vector3, power: float) -> void:
	var from := c.position
	var to := from + dir * def.range_m
	c.position = to
	_world().emit("dash", {"id": c.id, "from": from, "to": to})
	if def.ground_fire_coef > 0.0:
		_timed.append({"kind": "fire_zone", "left": def.tick_interval, "caster": c.id, "def": def.id,
				"power": power, "a": from, "b": to, "ticks_left": int(round(def.duration / def.tick_interval))})
	if def.empower_next > 0.0:
		c.empower_bonus = def.empower_next
		c.empower_left = def.empower_window
		_world().emit("status", {"target": c.id, "status": "empower", "seconds": def.empower_window})


func _execute_mark(c: CombatantState, def: AbilityDef, plan: Dictionary, power: float) -> void:
	var t := _world().get_combatant(str(plan["targets"][0]))
	t.marks.append({"caster_id": c.id, "left": def.delay})
	_timed.append({"kind": "detonate_mark", "left": def.delay, "caster": c.id, "def": def.id,
			"power": power, "target": t.id})
	_world().emit("status", {"target": t.id, "status": "mark", "seconds": def.delay})


# --- Efeitos com tempo ---

func step(dt: float) -> void:
	var remaining: Array[Dictionary] = []
	for fx in _timed:
		fx["left"] = float(fx["left"]) - dt
		var keep := true
		while keep and float(fx["left"]) <= EPS:
			keep = _fire(fx)
		if keep:
			remaining.append(fx)
	_timed = remaining


func clear_effects() -> void:
	_timed.clear()


## Dispara um efeito. Retorna true se ele continua (reagendado em fx["left"]).
func _fire(fx: Dictionary) -> bool:
	var w := _world()
	var c := w.get_combatant(str(fx["caster"]))
	var def := get_def(str(fx["def"]))
	if c == null or def == null:
		return false
	var power: float = fx["power"]
	match str(fx["kind"]):
		"delayed_circle":
			var point: Vector3 = fx["point"]
			_hit_all(c, def, _enemies_in_circle(c, point, def.radius_m), power, point, point)
			return false
		"detonate_mark":
			_detonate(c, def, fx)
			return false
		"wave":
			return _fire_wave(c, def, fx)
		"heal_zone":
			return _fire_heal(c, def, fx)
		"fire_zone":
			return _fire_ground(c, def, fx)
	return false


func _detonate(c: CombatantState, def: AbilityDef, fx: Dictionary) -> void:
	var t := _world().get_combatant(str(fx["target"]))
	if t == null:
		return
	t.marks.assign(t.marks.filter(func(m: Dictionary) -> bool: return m["caster_id"] != c.id))
	if t.is_alive():
		_world().emit("mark_detonated", {"target": t.id, "source": c.id})
		_hit(c, t, def, float(fx["power"]), def.coefficient, t.position)


func _fire_wave(c: CombatantState, def: AbilityDef, fx: Dictionary) -> bool:
	var origin: Vector3 = fx["origin"]
	var dir: Vector3 = fx["dir"]
	_hit_all(c, def, _cone_targets(c, def, origin, dir), float(fx["power"]), origin)
	fx["waves_left"] = int(fx["waves_left"]) - 1
	if int(fx["waves_left"]) <= 0:
		return false
	fx["left"] = float(fx["left"]) + def.wave_interval
	return true


func _fire_heal(c: CombatantState, def: AbilityDef, fx: Dictionary) -> bool:
	var w := _world()
	var amount := float(fx["power"]) * def.heal_coef_per_sec * def.tick_interval
	for t in _allies_in_circle(c, fx["point"], def.radius_m):
		w.apply_heal(t.id, amount, c.id)
	fx["ticks_left"] = int(fx["ticks_left"]) - 1
	if int(fx["ticks_left"]) <= 0:
		return false
	fx["left"] = float(fx["left"]) + def.tick_interval
	return true


func _fire_ground(c: CombatantState, def: AbilityDef, fx: Dictionary) -> bool:
	var a: Vector3 = fx["a"]
	var b: Vector3 = fx["b"]
	for t in _world().enemies_of(c):
		if HitShapes.distance_to_segment(a, b, t.position) <= def.radius_m + EPS:
			_hit(c, t, def, float(fx["power"]), def.ground_fire_coef, a)
	fx["ticks_left"] = int(fx["ticks_left"]) - 1
	if int(fx["ticks_left"]) <= 0:
		return false
	fx["left"] = float(fx["left"]) + def.tick_interval
	return true
