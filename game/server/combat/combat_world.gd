class_name CombatWorld
extends RefCounted
## Fachada do combate de uma sala: combatentes, dano, queda, reanimação, segunda chance
## e fila de eventos (Dictionary) para a rede repassar aos clientes.
##
## Uso pelo Núcleo/IA:
##   world.add_combatant(c); world.step(dt);
##   world.apply_damage("player_1", boss_power, 2.0, boss_pos, "boss_cervo")  # golpe de chefe
##   for e in world.drain_events(): rede.enviar(e)

const STATE_PLAYING := "playing"
const STATE_DEFEAT := "defeat"

const REVIVE_RANGE := 2.0
const BASIC_RANGE := 2.5
const BASIC_ARC_DEG := 120.0
const SECOND_CHANCES := 1
const PULL_MIN_DISTANCE := 1.0
const DIR_PULL := "pull"
const DIR_PUSH := "push"

var time: float = 0.0
var state: String = STATE_PLAYING
var second_chances_left: int = SECOND_CHANCES
var retries_used: int = 0
var combatants: Dictionary = {}   # id -> CombatantState
var blockers: Array[AABB] = []    # obstáculos para linha de visada/avanço
var abilities: AbilitySystem
var wave: TrainingWave

var _events: Array[Dictionary] = []


func _init() -> void:
	abilities = AbilitySystem.new(self)
	wave = TrainingWave.new(self)


# --- Registro ---

func add_combatant(c: CombatantState) -> void:
	combatants[c.id] = c


func remove_combatant(id: String) -> void:
	combatants.erase(id)


func get_combatant(id: String) -> CombatantState:
	return combatants.get(id) as CombatantState


func add_training_dummy(id: String, pos: Vector3, max_hp: float = 600.0, defense: float = 25.0) -> CombatantState:
	var d := CombatantState.make_enemy(id, max_hp, 0.0, defense, CombatantState.SIZE_NORMAL, pos)
	d.is_training_dummy = true
	add_combatant(d)
	return d


func players() -> Array[CombatantState]:
	return _by_team(CombatantState.TEAM_PLAYER)


func enemies_of(c: CombatantState) -> Array[CombatantState]:
	var other := CombatantState.TEAM_ENEMY if c.team == CombatantState.TEAM_PLAYER else CombatantState.TEAM_PLAYER
	var out: Array[CombatantState] = []
	for t in _by_team(other):
		if t.is_alive():
			out.append(t)
	return out


func allies_of(c: CombatantState) -> Array[CombatantState]:
	var out: Array[CombatantState] = []
	for t in _by_team(c.team):
		if t.is_alive():
			out.append(t)
	return out


func _by_team(team: String) -> Array[CombatantState]:
	var out: Array[CombatantState] = []
	for id in combatants:
		var c: CombatantState = combatants[id]
		if c.team == team:
			out.append(c)
	return out


# --- Eventos ---

func emit(type: String, data: Dictionary = {}) -> void:
	var e := data.duplicate()
	e["type"] = type
	e["t"] = time
	_events.append(e)


func drain_events() -> Array[Dictionary]:
	var out := _events
	_events = []
	return out


# --- Passo ---

func step(dt: float) -> void:
	time += dt
	for id in combatants.keys():
		var c: CombatantState = combatants[id]
		c.step(dt)
		_consume_notices(c)
	_step_revives(dt)
	abilities.step(dt)
	wave.step(dt)
	_check_group_fall()


func _consume_notices(c: CombatantState) -> void:
	for n in c.notices:
		match n:
			"dodge_ended":
				emit("dodge_ended", {"id": c.id})
			"guard_broken":
				emit("guard_broken", {"id": c.id})
			"downed_expired":
				emit("eliminated", {"id": c.id})
	c.notices.clear()


# --- Ações de combate ---

func try_dodge(id: String, dir: Vector3) -> Dictionary:
	var c := get_combatant(id)
	if c == null:
		return {"ok": false, "reason": "desconhecido"}
	var res := c.try_dodge(dir)
	if res["ok"]:
		cancel_revive_of(c)
		emit("dodge_started", {"id": id, "direction": res["direction"], "duration": GameConst.DODGE_TIME,
				"iframes": GameConst.DODGE_IFRAMES, "from": c.position})
	return res


func set_guard(id: String, on: bool) -> bool:
	var c := get_combatant(id)
	return c != null and c.set_guard(on)


## Pulso do básico: acerta inimigos no arco frontal curto. Retorna {ok, coefficient, hits}.
func basic_attack(id: String) -> Dictionary:
	var c := get_combatant(id)
	if c == null:
		return {"ok": false, "reason": "desconhecido"}
	if c.combo_sim != null and c.combo_sim.combo != null:
		return _combo_attack(c)
	var res := c.try_basic()
	if not res["ok"]:
		return res
	cancel_revive_of(c)
	var hits: Array[String] = []
	for t in enemies_of(c):
		if HitShapes.in_cone(c.position, c.facing, BASIC_RANGE, BASIC_ARC_DEG, t.position):
			apply_damage(t.id, c.power, res["coefficient"], c.position, c.id, {"kind": "basic"})
			hits.append(t.id)
	emit("basic", {"id": id, "index": res["index"], "coefficient": res["coefficient"], "hits": hits})
	res["hits"] = hits
	return res


## Liga o jogador à simulação dele. Com o combo da afinidade na simulação, o golpe segue a corrente,
## as variações e as regras do arquivo (ver ComboSet).
func bind_player_sim(id: String, sim: CharacterSim) -> void:
	var c := get_combatant(id)
	if c != null:
		c.combo_sim = sim


## Golpe com combo: a simulação já decidiu qual golpe saiu neste passo; aqui só se resolve o acerto.
func _combo_attack(c: CombatantState) -> Dictionary:
	var sim := c.combo_sim
	if sim.started != "attack":
		return {"ok": false, "reason": sim.denied}
	if not c.is_alive():
		return {"ok": false, "reason": "caido"}
	cancel_revive_of(c)
	var move := sim.attack_move
	var hits := ComboCombat.resolve(self, c, move, sim.combo, sim.attack_bonus)
	var index := sim.swing_index
	emit("basic", {"id": c.id, "index": index, "coefficient": move.coef, "hits": hits, "kind": sim.attack_kind})
	return {"ok": true, "reason": "", "coefficient": move.coef, "index": index, "hits": hits, "kind": sim.attack_kind}


## Dano de um atacante registrado (usa o poder dele).
func apply_hit(attacker_id: String, target_id: String, coefficient: float, opts: Dictionary = {}) -> Dictionary:
	var a := get_combatant(attacker_id)
	if a == null:
		push_error("CombatWorld.apply_hit: atacante desconhecido %s" % attacker_id)
		return {"result": "ignored", "dealt": 0}
	return apply_damage(target_id, a.power, coefficient, a.position, attacker_id, opts)


## Dano geral. `attacker_power` e `coefficient` entram em GameConst.damage; `from` é a origem
## do golpe (guarda frontal). opts: {kind: String, ignore_guard: bool}.
## Retorna {result: "hit"/"dodged"/"ignored", dealt, guarded, absorbed, downed}.
func apply_damage(target_id: String, attacker_power: float, coefficient: float, from: Vector3,
		source_id: String = "", opts: Dictionary = {}) -> Dictionary:
	var t := get_combatant(target_id)
	if t == null:
		push_error("CombatWorld.apply_damage: alvo desconhecido %s" % target_id)
		return {"result": "ignored", "dealt": 0, "guarded": false, "absorbed": 0, "downed": false}
	var was_downed := t.downed
	var res := t.take_hit(attacker_power, coefficient, from, bool(opts.get("ignore_guard", false)))
	if res["result"] == "ignored" and was_downed:
		_interrupt_revive_on(t, "dano")
	if res["result"] == "hit":
		_after_hit(t, source_id, res, opts)
	elif res["result"] == "dodged":
		t.on_dodged_hit()
		emit("dodged", {"target": target_id, "source": source_id})
	return res


func _after_hit(t: CombatantState, source_id: String, res: Dictionary, opts: Dictionary) -> void:
	emit("damage", {"target": t.id, "source": source_id, "amount": res["dealt"], "guarded": res["guarded"],
			"absorbed": res["absorbed"], "kind": str(opts.get("kind", "")), "hp": int(t.hp)})
	if int(res["dealt"]) > 0:
		cancel_revive_of(t)
		_interrupt_revive_on(t, "dano")
	if res["downed"]:
		emit("downed", {"id": t.id, "seconds_left": t.downed_left})
		_check_group_fall()
	elif t.dead:
		emit("defeated", {"id": t.id})
	elif t.is_training_dummy and t.hp <= 0.0:
		emit("dummy_defeated", {"id": t.id})
		t.hp = t.hp_max


func apply_heal(target_id: String, amount: float, source_id: String = "") -> float:
	var t := get_combatant(target_id)
	if t == null:
		return 0.0
	var healed := t.heal(amount)
	if healed > 0.0:
		emit("heal", {"target": target_id, "source": source_id, "amount": int(round(healed)), "hp": int(t.hp)})
	return healed


## Deslocamento forçado (puxar). Chefes resistem; só pequenos são movidos.
func displace_toward(t: CombatantState, point: Vector3, distance: float, source_id: String) -> bool:
	return _displace(t, point, distance, source_id, DIR_PULL)


## Empurrão: afasta `t` de `point` pela distância inteira. Mesma regra de chefe do puxão.
func push_away(t: CombatantState, point: Vector3, distance: float, source_id: String) -> bool:
	return _displace(t, point, distance, source_id, DIR_PUSH)


func _displace(t: CombatantState, point: Vector3, distance: float, source_id: String, kind: String) -> bool:
	if t.is_boss():
		emit("displace_resisted", {"target": t.id, "source": source_id, "kind": kind})
		return false
	if t.size_class != CombatantState.SIZE_SMALL:
		return false
	var to := HitShapes.flat(point) - HitShapes.flat(t.position)
	var gap := to.length()
	if gap <= HitShapes.EPSILON:
		return false
	var move := distance
	var along := -1.0
	if kind == DIR_PULL:
		move = minf(distance, maxf(0.0, gap - PULL_MIN_DISTANCE))
		along = 1.0
	if move <= 0.0:
		return false
	t.position += to / gap * move * along
	emit("displaced", {"target": t.id, "source": source_id, "to": t.position, "kind": kind})
	return true


# --- Reanimação ---

## O aliado `reviver_id` passa a segurar E sobre `target_id` ("" cancela).
func set_reviving(reviver_id: String, target_id: String) -> Dictionary:
	var r := get_combatant(reviver_id)
	if r == null:
		return {"ok": false, "reason": "desconhecido"}
	if target_id == "":
		_stop_reviving(r, "soltou")
		return {"ok": true, "reason": ""}
	var t := get_combatant(target_id)
	if t == null or not t.downed or t.team != r.team or t.id == r.id:
		return {"ok": false, "reason": "alvo_invalido"}
	if not r.is_alive() or r.is_dodging():
		return {"ok": false, "reason": "indisponivel"}
	if HitShapes.distance(r.position, t.position) > REVIVE_RANGE:
		return {"ok": false, "reason": "fora_de_alcance"}
	r.reviving_target = target_id
	emit("revive_started", {"reviver": reviver_id, "target": target_id})
	return {"ok": true, "reason": ""}


func cancel_revive_of(reviver: CombatantState) -> void:
	if reviver.reviving_target != "":
		_stop_reviving(reviver, "interrompido")


func _stop_reviving(r: CombatantState, reason: String) -> void:
	if r.reviving_target == "":
		return
	var t := get_combatant(r.reviving_target)
	if t != null:
		t.revive_progress = 0.0
	emit("revive_interrupted", {"reviver": r.id, "target": r.reviving_target, "reason": reason})
	r.reviving_target = ""


## Golpe que atinge um caído zera o progresso de quem o segura.
func _interrupt_revive_on(t: CombatantState, reason: String) -> void:
	for id in combatants:
		var r: CombatantState = combatants[id]
		if r.reviving_target == t.id:
			_stop_reviving(r, reason)


func _step_revives(dt: float) -> void:
	for id in combatants.keys():
		var r: CombatantState = combatants[id]
		if r.reviving_target == "":
			continue
		var t := get_combatant(r.reviving_target)
		if t == null or not t.downed or not r.is_alive() or r.is_dodging() \
				or HitShapes.distance(r.position, t.position) > REVIVE_RANGE:
			_stop_reviving(r, "invalido")
			continue
		t.revive_progress += dt
		if t.revive_progress >= GameConst.REVIVE_TIME - 0.000001:
			t.revive()
			r.reviving_target = ""
			emit("revived", {"id": t.id, "by": r.id, "hp": int(t.hp)})


# --- Segunda chance compartilhada ---

func set_connected(id: String, on: bool) -> void:
	var c := get_combatant(id)
	if c != null:
		c.connected = on


## Tempo da expedição esgotado: derrota sem nova retomada.
func notify_time_expired() -> void:
	_defeat("tempo")


func _check_group_fall() -> void:
	if state != STATE_PLAYING:
		return
	var present := 0
	for p in players():
		if not p.connected:
			continue
		present += 1
		if p.is_alive():
			return
	if present == 0:
		return
	if second_chances_left > 0:
		_retry_room()
	else:
		_defeat("queda")


func _retry_room() -> void:
	second_chances_left -= 1
	retries_used += 1
	abilities.clear_effects()
	wave.reset()
	for id in combatants:
		var c: CombatantState = combatants[id]
		c.restore_full()
		c.cooldowns.clear()
	emit("room_retry", {"clock_continues": true, "retries_left": second_chances_left})


func _defeat(reason: String) -> void:
	if state == STATE_DEFEAT:
		return
	state = STATE_DEFEAT
	emit("defeat", {"reason": reason, "retries_used": retries_used})


# --- Leitura de estado ---

func snapshot(id: String) -> Dictionary:
	var c := get_combatant(id)
	if c == null:
		return {}
	return {"id": id, "hp": int(round(c.hp)), "hp_max": int(c.hp_max), "mana": c.mana, "mana_max": c.mana_max,
			"stamina": c.stamina, "stamina_max": c.stamina_max, "shield": c.shield_total(),
			"downed": c.downed, "downed_left": c.downed_left, "eliminated": c.eliminated, "dead": c.dead,
			"guarding": c.guarding, "dodging": c.is_dodging(), "wet": c.wet_left > 0.0,
			"cooldowns": c.cooldowns.duplicate(), "position": c.position}
