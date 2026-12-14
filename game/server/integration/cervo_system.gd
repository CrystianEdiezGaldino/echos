class_name CervoSystem
extends RefCounted
## Ponte e arena do Cervo da Maré (Integração). Sala ao sul da sala de prova, ligada por porta.
##   - Ponte: a travessia conta com o eco ou com um parceiro (CervoBridge) e sai uma vez
##     (EV_BRIDGE_CROSSED). Sem travessia, a arena não começa.
##   - Arena: depois da ponte, o Cervo (AiCervoDaMare) age. Golpes e esquivas passam pelo CombatWorld
##     (guarda, esquiva, segunda chance). O dano dos personagens chega à IA pela diferença de PV.
##   - Zero PV: o Cervo para (boss_calmed), sai da luta e o objetivo vira "Soltar a máscara". Segurar E perto dele
##     por CHEFE_RELEASE_HOLD_TIME o libera (EV_DEER_FREED), desliga o chefe e habilita o sino no templo. Sair do alcance cancela.
##   - Segunda chance (solo ou grupo caído): reinicia a sala e o Cervo com PV cheios, e mantém o relógio.
##   - Campanha: cair sem chance de volta também reinicia a sala (sem limite e sem tela de derrota).
##   - Relógio zerado (MissionSystem.run_expired): todos voltam ao começo da ponte; a ponte segue atravessada.
## O cliente só apresenta: boss_state_changed, boss_moved, danger_warning, danger_cleared e room_retry.

const BOSS_ID := AiCervoDaMare.BOSS_ID
const PROOF_ROOM := GameConst.PROOF_ROOM_ID
const ROOM := GameConst.CERVO_ROOM_ID
const EV_RETRY := "room_retry"
const EV_LIBERATED := "cervo_liberated"
const TOPIC_MASK_FALLS := "cap3_cervo"   # queda da máscara do Cervo (anil.json)
const EV_MOVED := "boss_moved"
const EV_CALM := "boss_calmed"
const EV_OBJECTIVE := "objective_changed"
const RELEASE_ID := "cervo_soltar_mascara"   # gesto final (segurar E) perto do Cervo calmo
const GATE_ISLAND := GameConst.ISLAND_PORTO       # ilha que precisa estar concluída para atravessar
const GATE_RECT := Rect2(-2.0, 11.8, 4.0, 0.4)     # faixa da ponte (x -2..2, meia largura da ponte) logo após a entrada

## Liga o portão da ponte. Só o fluxo do Ato I (main.tscn) liga; testes e cenários seguem sem portão.
static var island_gate := false

var world := CombatWorld.new()
var _session: NetSession
var _missions: MissionSystem
var _temple: TempleSystem
var _proof: ProofRoomSystem
var _ai: AiCervoDaMare = null
var _participants := 0
var _crossed := false
var _engaged := false
var _freed := false                    # o Cervo já foi libertado: não volta mais à arena
var _members: Dictionary = {}          # player_id -> true (está na ponte ou na arena)
var _boss_hp_seen := 0.0
var _warnings: Dictionary = {}         # warning_id -> true
var _alert := false
var _moved_timer := 0.0
var _gate_open := false
var _nilo := PonteNilo.new()


func _init(session: NetSession, missions: MissionSystem, temple: TempleSystem, proof: ProofRoomSystem) -> void:
	_session = session
	_missions = missions
	_temple = temple
	_proof = proof
	session.define_room(ROOM, GameConst.CERVO_BOUNDS, _bridge_obstacles())
	missions.run_expired.connect(_on_run_expired)
	missions.island_completed.connect(_on_island_completed)
	_register_doors()


## Obstáculos da sala da ponte: as águas e, enquanto o portão não abre, a folha na faixa da entrada.
func _bridge_obstacles() -> Array[Rect2]:
	var lista: Array[Rect2] = CervoBridge.water_obstacles()
	if island_gate and not _gate_open:
		lista.append(GATE_RECT)
	return lista


## A ilha do portão ficou concluída para algum jogador: a folha sai da sala e da previsão de quem está nela.
func _on_island_completed(_player_id: String, island_id: String) -> void:
	if island_id != GATE_ISLAND or _gate_open:
		return
	_gate_open = true
	var obstacles := _bridge_obstacles()
	_session.set_room_obstacles(ROOM, obstacles)
	for pid in _session.players:
		var player := _session.players[pid] as SessionPlayer
		if player.room_id == ROOM:
			player.sim.obstacles = obstacles


## Passo da sessão: entra/sai de membros, pontua a travessia, aplica intenções e avança a arena.
func step(dt: float, ctx: Dictionary) -> void:
	var players: Dictionary = ctx["players"]
	_sync_members(players)
	for pid in _member_ids():
		_sync_in(pid, players[pid])
	_check_crossing(players)
	_engage_if_ready()
	for item in ctx["intents"]:
		_apply_intent(item)
	world.step(dt)
	_sync_boss_hp()
	_step_boss(dt)
	for pid in _member_ids():
		_sync_out(pid, players[pid])
	_dispatch(world.drain_events())


func is_member(player_id: String) -> bool:
	return _members.has(player_id)


func crossed() -> bool:
	return _crossed


func engaged() -> bool:
	return _engaged


func boss() -> AiCervoDaMare:
	return _ai


func on_player_left(player_id: String) -> void:
	_drop_member(player_id)


func _register_doors() -> void:
	_session.register_interactable({"id": GameConst.CERVO_DOOR_IN_ID, "type": "npc", "room": PROOF_ROOM,
		"position": GameConst.CERVO_DOOR_IN, "name": "Porta", "label": "Ir à ponte",
		"on_complete": Callable(self, "_enter_bridge")})
	_session.register_interactable({"id": GameConst.CERVO_DOOR_OUT_ID, "type": "npc", "room": ROOM,
		"position": GameConst.CERVO_DOOR_OUT, "name": "Porta", "label": "Voltar à sala de prova",
		"on_complete": Callable(self, "_leave_bridge")})


func _enter_bridge(player_id: String, _target_id: String) -> void:
	_session.move_player_to_room(player_id, ROOM, GameConst.CERVO_SPAWN)


func _leave_bridge(player_id: String, _target_id: String) -> void:
	_session.move_player_to_room(player_id, PROOF_ROOM, GameConst.CERVO_PROOF_RETURN)


# --- Travessia e início da arena ---

func _check_crossing(players: Dictionary) -> void:
	if _crossed:
		return
	var people: Array = []
	for pid in _sorted_keys(players):
		var player: SessionPlayer = players[pid]
		if player.room_id == ROOM:
			people.append(player.sim.position)
	var method := CervoBridge.method(people, _proof.echo_positions())
	if method == "":
		return
	_crossed = true
	_missions.push_event({"type": MissionIds.EV_BRIDGE_CROSSED, "method": method})


## A arena começa quando a travessia aconteceu e alguém (pessoa) já está do outro lado.
func _engage_if_ready() -> void:
	if _engaged or not _crossed:
		return
	for pid in _member_ids():
		if world.get_combatant(pid).position.z >= GameConst.CERVO_BRIDGE_FAR_Z:
			_engage()
			return


func _engage() -> void:
	_engaged = true
	_participants = maxi(_session.players.size(), 1)
	_ai = _new_ai()
	_add_boss()
	_missions.set_boss_active(true)
	_broadcast_boss_state()


func _new_ai() -> AiCervoDaMare:
	return AiCervoDaMare.new(_participants, _session.match_seed, GameConst.CERVO_BOSS_START, GameConst.CERVO_PLATE_POS)


func _add_boss() -> void:
	world.remove_combatant(BOSS_ID)
	var c := CombatantState.make_enemy(BOSS_ID, float(_ai.hp_max), 0.0, _ai.defense,
		CombatantState.SIZE_BOSS, _ai.position)
	world.add_combatant(c)
	_boss_hp_seen = c.hp


## Reinício da arena (segunda chance ou derrota): Cervo de volta com os PV de início.
func _reset_boss() -> void:
	if not _engaged or _freed or _is_calming():
		return
	_ai = _new_ai()
	_add_boss()
	_broadcast_boss_state()


# --- Passo do Cervo ---

## Dano dos personagens (feito no CombatWorld) vira dano na IA. A IA é a autoridade dos PV.
func _sync_boss_hp() -> void:
	if _ai == null or _ai.is_defeated():
		return
	var c := world.get_combatant(BOSS_ID)
	if c == null:
		return
	var lost := int(round(_boss_hp_seen - c.hp))
	if lost > 0:
		_dispatch_ai(_ai.take_damage(lost, ""))
	c = world.get_combatant(BOSS_ID)
	if c != null and _ai != null:
		c.hp = float(_ai.hp)
		_boss_hp_seen = c.hp


func _step_boss(dt: float) -> void:
	if _ai == null or _ai.is_defeated():
		return
	_dispatch_ai(_ai.step(dt, _targets(), _proof.echo_positions()))
	var c := world.get_combatant(BOSS_ID)
	if c != null and _ai != null:
		c.position = _ai.position
	_moved_timer -= dt
	if _moved_timer <= 0.0 and _ai != null:
		_moved_timer = GameConst.CERVO_POSITION_SNAP
		_session.broadcast_event(EV_MOVED, {"boss_id": BOSS_ID, "pos": _ai.position, "facing": _ai.facing,
			"state": AiCervoDaMare.State.keys()[_ai.state].to_lower()})


func _targets() -> Array:
	var out: Array = []
	for c in world.players():
		out.append({"id": c.id, "pos": c.position, "alive": c.is_alive(), "defense": c.defense})
	return out


func _dispatch_ai(events: Array[Dictionary]) -> void:
	for e in events:
		match str(e["type"]):
			"warning":
				_warnings[e["id"]] = true
				_session.broadcast_event("danger_warning", {"warning_id": e["id"], "kind": e["kind"],
					"area": e["area"], "duration": e["duration"]})
			"warning_cleared":
				_warnings.erase(e["id"])
				_session.broadcast_event("danger_cleared", {"warning_id": e["id"]})
			"hit":
				_boss_hit(e)
			"phase_changed":
				_broadcast_boss_state()
			"stunned":
				_session.broadcast_event("boss_stunned", {"boss_id": BOSS_ID, "duration": e["duration"]})
			"calm_ready":
				_on_calm_ready()
			"liberation":
				_on_liberated(e)
	_update_alert()


## O golpe chega ao CombatWorld com a base; a defesa do alvo entra lá (sem contar duas vezes).
func _boss_hit(e: Dictionary) -> void:
	GroundStrikes.apply_hit(world, e, _ai.position)


## Zero PV: o Cervo sai da luta (o combatente some, então dano nenhum chega a ele) e o E segurado libera.
func _on_calm_ready() -> void:
	world.remove_combatant(BOSS_ID)
	_session.register_interactable({"id": RELEASE_ID, "type": "objective", "room": ROOM,
		"position": _ai.position, "radius": GameConst.CHEFE_RELEASE_RADIUS, "name": AiCervoDaMare.DISPLAY_NAME,
		"label": GameConst.CERVO_RELEASE_TEXT, "duration": GameConst.CHEFE_RELEASE_HOLD_TIME,
		"enabled": Callable(self, "_is_calming"), "on_complete": Callable(self, "_on_release_held")})
	_session.broadcast_event(EV_CALM, {"boss_id": BOSS_ID})
	_session.broadcast_event(EV_OBJECTIVE, {"text": GameConst.CERVO_RELEASE_TEXT})


## Gesto final concluído: o Cervo é libertado uma vez; o objetivo some.
func _on_release_held(_player_id: String, _target_id: String) -> void:
	_session.unregister_interactable(RELEASE_ID)
	_session.broadcast_event(EV_OBJECTIVE, {"text": ""})
	_dispatch_ai(_ai.release())


func _is_calming() -> bool:
	return _ai != null and _ai.is_calming()


func released() -> bool:
	return _freed


func _on_liberated(e: Dictionary) -> void:
	_freed = true
	world.remove_combatant(BOSS_ID)
	_missions.push_event({"type": MissionIds.EV_DEER_FREED})
	_temple.free_guardian()
	_missions.set_boss_active(false)
	_session.broadcast_event(EV_LIBERATED, {"boss_id": BOSS_ID, "antlers": str(e["antlers"]),
		"head_lowered": bool(e["head_lowered"])})
	if StoryCues.linked:
		_session.broadcast_event("narration_requested", {"topic_id": TOPIC_MASK_FALLS})


func _broadcast_boss_state() -> void:
	if _ai == null:
		return
	_session.broadcast_event("boss_state_changed", {"boss_id": BOSS_ID, "display_name": AiCervoDaMare.DISPLAY_NAME,
		"hp": _ai.hp, "hp_max": _ai.hp_max, "phase": _ai.phase})


func _update_alert() -> void:
	var active := not _warnings.is_empty()
	if active != _alert:
		_alert = active
		_session.broadcast_event("combat_alert", {"active": active})


# --- Personagens na sala (espelha a sala de treino) ---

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
	_nilo_line(pid)


## Nilo pela bússola na entrada da ponte, antes da travessia: só o problema, em legenda (PonteNilo).
func _nilo_line(pid: String) -> void:
	if not StoryCues.linked or _crossed:
		return
	var line := _nilo.take_for(pid)
	if not line.is_empty():
		_session.send_event(pid, PonteNilo.EVENT, line)


func _drop_member(pid: String) -> void:
	world.remove_combatant(pid)
	_members.erase(pid)


func _member_ids() -> Array:
	var ids := _members.keys()
	ids.sort()
	return ids


func _sorted_keys(players: Dictionary) -> Array:
	var ids := players.keys()
	ids.sort()
	return ids


func _sync_in(pid: String, player: SessionPlayer) -> void:
	var c := world.get_combatant(pid)
	if not c.downed:
		c.position = player.sim.position
		c.facing = Vector3(sin(player.sim.yaw), 0.0, cos(player.sim.yaw))
	c.air_height = player.sim.height   # pulo: o anel rasteiro passa por baixo (Movimento)
	world.set_guard(pid, player.sim.guarding)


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
		var slot := intent.trim_prefix(TrainingSystem.CAST_INTENT_PREFIX).to_upper()
		var c := world.get_combatant(pid)
		var aim: Vector3 = item.get("aim", Vector3.ZERO)
		var dir := aim - c.position
		world.abilities.cast_slot(pid, slot, {"dir": Vector3(dir.x, 0.0, dir.z)})


func _sync_out(pid: String, player: SessionPlayer) -> void:
	var c := world.get_combatant(pid)
	player.sim.hp = c.hp
	player.sim.mana = c.mana
	player.sim.stamina = c.stamina
	if c.downed:
		_session.reposition_player(pid, c.position, player.sim.yaw)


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
				_on_room_retry()
			"defeat":
				_on_arena_defeat(str(e.get("reason", "")))


func _damage_event(e: Dictionary) -> void:
	var result := "guarded" if bool(e.get("guarded", false)) else "hit"
	_session.broadcast_event("combat_result", {"result": result, "target_id": e["target"], "source_id": e["source"]})
	var target := world.get_combatant(str(e["target"]))
	if target != null and target.team == CombatantState.TEAM_PLAYER and int(e["amount"]) > 0:
		_session.broadcast_event("player_damaged", {"player_id": e["target"], "amount": e["amount"],
			"source_id": e["source"]})


## Segunda chance: sala e Cervo voltam ao começo, personagens na entrada da ponte, relógio segue.
func _on_room_retry() -> void:
	_reset_boss()
	for pid in _member_ids():
		_session.reposition_player(pid, GameConst.CERVO_SPAWN, 0.0)
	_reset_sims()
	_session.broadcast_event(EV_RETRY, {"clock_continues": true})


## Previsão do golpe dos personagens volta ao começo junto do combate (Movimento).
func _reset_sims() -> void:
	for pid in _member_ids():
		(_session.players[pid] as SessionPlayer).sim.reset_combat()


## Campanha: cair sem chance de volta recomeça a sala, sem limite. Sem tela de derrota e sem voltar
## à sala de prova; o relógio segue.
func _on_arena_defeat(_reason: String) -> void:
	_restart_arena()
	_session.broadcast_event(EV_RETRY, {"clock_continues": true})


## Relógio do eclipse zerou: todos voltam ao começo da ponte com o que já fizeram.
## A travessia continua valendo; a arena recomeça (Cervo com PV cheios, se ainda não foi libertado).
func _on_run_expired() -> void:
	for pid in _sorted_keys(_session.players):
		var player: SessionPlayer = _session.players[pid]
		if player.room_id == ROOM:
			_session.reposition_player(pid, GameConst.CERVO_SPAWN, 0.0)
		else:
			_session.move_player_to_room(pid, ROOM, GameConst.CERVO_SPAWN)
	_restart_arena()


## Sala da arena do zero: personagens inteiros na entrada da ponte, chances de volta restauradas e o Cervo no começo.
func _restart_arena() -> void:
	world.state = CombatWorld.STATE_PLAYING
	world.second_chances_left = CombatWorld.SECOND_CHANCES
	world.abilities.clear_effects()
	for pid in _member_ids():
		var c := world.get_combatant(pid)
		if c != null:
			c.restore_full()
			c.cooldowns.clear()
		_session.reposition_player(pid, GameConst.CERVO_SPAWN, 0.0)
	_reset_sims()
	_reset_boss()
