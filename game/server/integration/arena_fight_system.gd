class_name ArenaFightSystem
extends RefCounted
## Chefes de arena na sala de prova (só a cena de teste instala: MatchAssembler.install_arena_fights).
## Mesmo padrão do CervoSystem: um CombatWorld próprio, os golpes da IA passam pelo CombatWorld (guarda,
## esquiva, segunda chance) e o dano dos personagens chega à IA pela diferença de PV (a IA é a autoridade).
##   - Garça de Cinza: válvulas no chão e fumaça que bloqueia o dano até as duas estarem abertas.
##   - Guardião do Eclipse: espelho (repete o avanço), anel com placa dupla (pessoa e eco), sineiros na fase 3.
##     O campo "tecnica" do alvo vem de um golpe lançado (ability_*) desta sala.
##   - Derrota do chefe: sineiros caem junto e a luta termina. Queda sem chance de volta: sala recomeça.
##   - Garça (zero PV): para e sai da luta (boss_calmed), o objetivo vira "Limpar a cinza do peito". Segurar E
##     perto dela por CHEFE_RELEASE_HOLD_TIME completa a derrota (boss_defeated). O Guardião cai na hora.
## O cliente só apresenta: boss_state_changed, boss_moved, danger_warning, danger_cleared, room_retry.

const GARCA := "garca"
const GUARDIAO := "guardiao"
const ROOM := GameConst.PROOF_ROOM_ID
const SPAWN := Vector3(0.0, 0.0, 5.0)
const GARCA_START := Vector3(0.0, 0.0, -1.0)
const GARCA_VALVES := [Vector3(-7.0, 0.0, -4.0), Vector3(7.0, 0.0, 4.0)]
const GUARDIAO_START := Vector3(0.0, 0.0, -1.0)
const GUARDIAO_PLATES := [Vector3(-5.0, 0.0, 2.5), Vector3(5.0, 0.0, 2.5)]
const EV_RETRY := "room_retry"
const EV_MOVED := "boss_moved"
const EV_DEFEATED := "boss_defeated"
const EV_SUMMON := "boss_summoned"
const EV_VALVE := "boss_valve_opened"
const EV_SMOKE := "boss_smoke"
const SUMMON_KIND := "sineiro_vazio"
const EV_CALM := "boss_calmed"
const EV_OBJECTIVE := "objective_changed"
const RELEASE_ID := "garca_limpar_cinza"   # gesto final (segurar E) perto da Garça calma

var world := CombatWorld.new()
var _session: NetSession
var _proof: ProofRoomSystem
var _kind := ""
var _seed := 0
var _ai: AiEnemyBase = null
var _active := false
var _defeated := false
var _members: Dictionary = {}          # player_id -> true
var _summons: Dictionary = {}          # combatant id -> AiSineiroVazio
var _seen_hp: Dictionary = {}          # combatant id -> PV que a IA conhece (para achar o dano dos personagens)
var _casts: Dictionary = {}            # player_id -> Vector3 (direção do golpe lançado neste passo)
var _summon_seq := 0
var _moved_timer := 0.0
var _calming := false                  # Garça com zero PV, à espera do gesto final (segurar E)


func _init(session: NetSession, proof: ProofRoomSystem) -> void:
	_session = session
	_proof = proof


## Começa a luta (só a cena de teste chama). Os personagens da sala de prova entram na luta.
func start(kind: String, seed_value: int) -> void:
	_kind = kind
	_seed = seed_value
	_defeated = false
	_calming = false
	_active = true
	_ai = _new_ai()
	_add_boss()
	_broadcast_boss_state()


func is_active() -> bool:
	return _active


func is_defeated() -> bool:
	return _defeated


## Garça com zero PV, à espera do gesto final (segurar E). Sem dano e sem golpes enquanto isso.
func is_calming() -> bool:
	return _calming


func boss() -> AiEnemyBase:
	return _ai


func summon_count() -> int:
	return _summons.size()


func on_player_left(player_id: String) -> void:
	_drop_member(player_id)


## Passo da sessão: entra/sai de membros, aplica intenções, avança o combate e os sineiros.
func step(dt: float, ctx: Dictionary) -> void:
	if not _active:
		return
	var players: Dictionary = ctx["players"]
	_sync_members(players)
	for pid in _member_ids():
		_sync_in(pid, players[pid])
	for item in ctx["intents"]:
		_apply_intent(item)
	world.step(dt)
	_sync_hp()
	_step_ai(dt)
	for pid in _member_ids():
		_sync_out(pid, players[pid])
	_casts.clear()
	_dispatch(world.drain_events())


## Reinício da luta: chefe com PV cheios, sineiros removidos, personagens de volta ao começo da sala.
func restart() -> void:
	if not _active:
		return
	_session.unregister_interactable(RELEASE_ID)
	_calming = false
	_clear_summons()
	_defeated = false
	_ai = _new_ai()
	_add_boss()
	for pid in _member_ids():
		var c := world.get_combatant(pid)
		if c != null:
			c.restore_full()
			c.cooldowns.clear()
		_session.reposition_player(pid, SPAWN, 0.0)
		(_session.players[pid] as SessionPlayer).sim.reset_combat()   # previsão do golpe junto do combate (Movimento)
	_broadcast_boss_state()
	_session.broadcast_event(EV_RETRY, {"clock_continues": true})


# --- Criação ---

func _new_ai() -> AiEnemyBase:
	if _kind == GARCA:
		return AiGarcaDeCinza.new(GARCA_START, _seed, GARCA_VALVES)
	return AiGuardiaoDoEclipse.new(GUARDIAO_START, _seed, GUARDIAO_PLATES, _participants())


func _participants() -> int:
	return maxi(_session.players.size(), 1)


func _add_boss() -> void:
	world.remove_combatant(_ai.id)
	var c := CombatantState.make_enemy(_ai.id, float(_ai.hp_max), 0.0, _ai.defense,
		CombatantState.SIZE_BOSS, _ai.position)
	world.add_combatant(c)
	_seen_hp[_ai.id] = c.hp


func _spawn_summon(pos: Vector3) -> void:
	_summon_seq += 1
	var id := "%s_%d" % [SUMMON_KIND, _summon_seq]
	var ai := AiEnemyRoster.create(SUMMON_KIND, pos, _seed + _summon_seq)
	var c := CombatantState.make_enemy(id, float(ai.hp_max), 0.0, ai.defense, CombatantState.SIZE_NORMAL, pos)
	world.add_combatant(c)
	_summons[id] = ai
	_seen_hp[id] = c.hp
	_session.broadcast_event(EV_SUMMON, {"boss_id": _ai.id, "summon_id": id, "pos": pos})


func _clear_summons() -> void:
	for id in _summons.keys():
		world.remove_combatant(str(id))
		_seen_hp.erase(str(id))
	_summons.clear()


# --- Passo da IA ---

func _step_ai(dt: float) -> void:
	if _ai == null or _defeated or _calming:
		return
	var targets := _targets()
	_dispatch_ai(_ai.step(dt, targets), _ai)
	var boss_c := world.get_combatant(_ai.id)
	if boss_c != null:
		boss_c.position = _ai.position
	for id in _summons.keys():
		_step_summon(str(id), dt, targets)
	_moved_timer -= dt
	if _moved_timer <= 0.0:
		_moved_timer = GameConst.CERVO_POSITION_SNAP
		_session.broadcast_event(EV_MOVED, {"boss_id": _ai.id, "pos": _ai.position, "facing": _ai.facing,
			"state": AiEnemyBase.State.keys()[_ai.state].to_lower()})


func _step_summon(id: String, dt: float, targets: Array) -> void:
	var ai: AiEnemyBase = _summons[id]
	_dispatch_ai(ai.step(dt, targets), ai)
	var c := world.get_combatant(id)
	if c != null:
		c.position = ai.position


func _targets() -> Array:
	var out: Array = []
	for c in world.players():
		var entry := {"id": c.id, "pos": c.position, "alive": c.is_alive(), "defense": c.defense}
		if _casts.has(c.id):
			entry["tecnica"] = _casts[c.id]
		out.append(entry)
	if _kind == GUARDIAO and _proof != null:
		var echoes := _proof.echo_positions()
		for i in echoes.size():
			out.append({"id": "eco_%d" % i, "pos": echoes[i], "alive": true, "defense": 0.0, "eco": true})
	return out


## Eventos da IA. `owner` é a IA que os emitiu (chefe ou sineiro).
func _dispatch_ai(events: Array[Dictionary], owner: AiEnemyBase) -> void:
	for e in events:
		match str(e["type"]):
			"warning":
				_session.broadcast_event("danger_warning", {"warning_id": e["id"], "kind": e["kind"],
					"area": e["area"], "duration": e["duration"]})
			"warning_cleared":
				_session.broadcast_event("danger_cleared", {"warning_id": e["id"]})
			"hit":
				GroundStrikes.apply_hit(world, e, owner.position)
			"phase_changed":
				_broadcast_boss_state()
			"summon":
				for pos in e["positions"]:
					_spawn_summon(pos)
			"valve_opened", "smoke_started", "smoke_cleared", "smoke_blocked":
				if owner == _ai:
					_session.broadcast_event(EV_VALVE if str(e["type"]) == "valve_opened" else EV_SMOKE,
						{"boss_id": _ai.id, "type": str(e["type"])})
			"defeated":
				_on_defeated(owner)


func _on_defeated(owner: AiEnemyBase) -> void:
	if owner != _ai:
		var id := owner.id
		world.remove_combatant(id)
		_seen_hp.erase(id)
		_summons.erase(id)
		return
	if _kind == GARCA:
		_begin_calm()
		return
	_finish_boss()


## Garça com zero PV: sai da luta e espera o gesto final. O chefe só cai depois do E segurado.
func _begin_calm() -> void:
	_calming = true
	world.remove_combatant(_ai.id)
	_session.register_interactable({"id": RELEASE_ID, "type": "objective", "room": ROOM,
		"position": _ai.position, "radius": GameConst.CHEFE_RELEASE_RADIUS, "name": _display_name(),
		"label": GameConst.GARCA_RELEASE_TEXT, "duration": GameConst.CHEFE_RELEASE_HOLD_TIME,
		"enabled": Callable(self, "is_calming"), "on_complete": Callable(self, "_on_release_held")})
	_session.broadcast_event(EV_CALM, {"boss_id": _ai.id})
	_session.broadcast_event(EV_OBJECTIVE, {"text": GameConst.GARCA_RELEASE_TEXT})


func _on_release_held(_player_id: String, _target_id: String) -> void:
	_session.unregister_interactable(RELEASE_ID)
	_calming = false
	_session.broadcast_event(EV_OBJECTIVE, {"text": ""})
	_finish_boss()


func _finish_boss() -> void:
	_defeated = true
	_clear_summons()
	world.remove_combatant(_ai.id)
	_session.broadcast_event(EV_DEFEATED, {"boss_id": _ai.id})


## Dano dos personagens (feito no CombatWorld) vira dano na IA. A IA decide o que fica (smoke bloqueia).
func _sync_hp() -> void:
	if _ai == null or _defeated:
		return
	_sync_one(_ai)
	for id in _summons.keys():
		_sync_one(_summons[id])


func _sync_one(ai: AiEnemyBase) -> void:
	var c := world.get_combatant(ai.id)
	if c == null:
		return
	var seen: float = float(_seen_hp.get(ai.id, c.hp))
	var lost := int(round(seen - c.hp))
	if lost > 0:
		_dispatch_ai(ai.take_damage(lost), ai)
	c = world.get_combatant(ai.id)
	if c != null:
		c.hp = float(ai.hp)
		_seen_hp[ai.id] = c.hp


func _broadcast_boss_state() -> void:
	if _ai == null:
		return
	_session.broadcast_event("boss_state_changed", {"boss_id": _ai.id, "display_name": _display_name(),
		"hp": _ai.hp, "hp_max": _ai.hp_max, "phase": _phase()})


func _display_name() -> String:
	return "Guardião do Eclipse" if _kind == GUARDIAO else "Garça de Cinza"


## Fase para o cliente: a do Guardião (1 a 3). A Garça não tem fases: fica em 1.
func _phase() -> int:
	var guardiao := _ai as AiGuardiaoDoEclipse
	return guardiao.phase if guardiao != null else 1


# --- Personagens ---

func _sync_members(players: Dictionary) -> void:
	for pid in players.keys():
		var player: SessionPlayer = players[pid]
		if player.room_id == ROOM and not _members.has(pid):
			_add_member(pid, player)
		elif player.room_id != ROOM and _members.has(pid):
			_drop_member(pid)


func _add_member(pid: String, player: SessionPlayer) -> void:
	var c := CombatantState.make_player(pid, player.sim.position)
	c.hp = player.sim.hp
	c.mana = player.sim.mana
	c.stamina = player.sim.stamina
	world.add_combatant(c)
	var affinity := CharacterAffinity.affinity_of(CharacterAffinity.for_player(_session, pid))
	world.abilities.set_loadout(pid, CharacterAffinity.unlocked_for(affinity), CharacterAffinity.slots_for(affinity))
	world.bind_player_sim(pid, player.sim)   # golpes seguem o combo da afinidade (Movimento)
	_members[pid] = true


func _drop_member(pid: String) -> void:
	world.remove_combatant(pid)
	_members.erase(pid)


func _member_ids() -> Array:
	var ids := _members.keys()
	ids.sort()
	return ids


func _sync_in(pid: String, player: SessionPlayer) -> void:
	var c := world.get_combatant(pid)
	if c == null:
		return
	if not c.downed:
		c.position = player.sim.position
		c.facing = Vector3(sin(player.sim.yaw), 0.0, cos(player.sim.yaw))
	c.air_height = player.sim.height   # pulo: golpes rasteiros passam por baixo (Movimento)
	world.set_guard(pid, player.sim.guarding)


func _sync_out(pid: String, player: SessionPlayer) -> void:
	var c := world.get_combatant(pid)
	if c == null:
		return
	player.sim.hp = c.hp
	player.sim.mana = c.mana
	player.sim.stamina = c.stamina
	if c.downed:
		_session.reposition_player(pid, c.position, player.sim.yaw)


func _apply_intent(item: Dictionary) -> void:
	var pid: String = item["player_id"]
	if not _members.has(pid):
		return
	var intent: String = item["intent"]
	if intent == "dodge":
		var sim := _session.players[pid].sim as CharacterSim
		world.try_dodge(pid, Vector3(sim.dodge_dir.x, 0.0, sim.dodge_dir.y))
	elif intent == "attack":
		world.basic_attack(pid)
	elif intent.begins_with(TrainingSystem.CAST_INTENT_PREFIX):
		_cast(pid, intent.trim_prefix(TrainingSystem.CAST_INTENT_PREFIX).to_upper(), item.get("aim", Vector3.ZERO))


## Golpe lançado: o alvo da técnica carrega a direção, e o Guardião pode espelhá-la.
func _cast(pid: String, slot: String, aim: Vector3) -> void:
	var c := world.get_combatant(pid)
	if c == null:
		return
	var dir := Vector3(aim.x - c.position.x, 0.0, aim.z - c.position.z)
	var res := world.abilities.cast_slot(pid, slot, {"dir": dir})
	if bool(res.get("ok", false)):
		_casts[pid] = dir


# --- Eventos do combate ---

func _dispatch(events: Array[Dictionary]) -> void:
	for e in events:
		match str(e["type"]):
			"damage":
				_damage_event(e)
			"downed":
				_session.broadcast_event("player_downed", {"player_id": e["id"], "seconds_left": e["seconds_left"]})
			"revived":
				_session.broadcast_event("player_revived", {"player_id": e["id"]})
			"dodged":
				_session.broadcast_event("combat_result", {"result": "dodged", "target_id": e["target"],
					"source_id": e["source"]})
			"room_retry":
				restart()
			"defeat":
				_reopen_world()
				restart()


## Campanha: a queda sem chance de volta reabre o CombatWorld (o mesmo que o Cervo faz) e a sala recomeça.
func _reopen_world() -> void:
	world.state = CombatWorld.STATE_PLAYING
	world.second_chances_left = CombatWorld.SECOND_CHANCES
	world.abilities.clear_effects()


func _damage_event(e: Dictionary) -> void:
	var result := "guarded" if bool(e.get("guarded", false)) else "hit"
	_session.broadcast_event("combat_result", {"result": result, "target_id": e["target"], "source_id": e["source"]})
	var target := world.get_combatant(str(e["target"]))
	if target != null and target.team == CombatantState.TEAM_PLAYER and int(e["amount"]) > 0:
		_session.broadcast_event("player_damaged", {"player_id": e["target"], "amount": e["amount"],
			"source_id": e["source"]})
