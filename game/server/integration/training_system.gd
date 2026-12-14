class_name TrainingSystem
extends RefCounted
## Sala de treino na sessão (Integração). CombatWorld com a onda sinalizada, um alvo de treino,
## queda e reanimação com E. Na sala de treino o combate é a autoridade de vida, mana e vigor:
## a cada passo o estado do combate volta para a simulação do jogador (ack e HUD leem dali).
## Eventos de esquiva e acerto vão para MissionSystem (missões M02).

const DUMMY_ID := "dummy_1"
const DOOR_TO_TRAINING := "door_training"
const DOOR_TO_PROOF := "door_proof"
const REVIVE_PREFIX := "revive:"
const PROOF_ROOM_ID := GameConst.PROOF_ROOM_ID
const FIRST_WAVE_DELAY := 2.0
const CAST_INTENT_PREFIX := "ability_"

var world := CombatWorld.new()
var _session: NetSession
var _missions: MissionSystem
var _members: Dictionary = {}          # player_id -> true (está na sala de treino)
var _revive_registered: Dictionary = {}
var _warnings: Dictionary = {}         # warning_id -> true
var _alert := false
var _wave_timer := FIRST_WAVE_DELAY
var _dummy_hp_sent := -1


func _init(session: NetSession, missions: MissionSystem) -> void:
	_session = session
	_missions = missions
	var no_obstacles: Array[Rect2] = []
	session.define_room(GameConst.TRAINING_ROOM_ID, GameConst.TRAINING_BOUNDS, no_obstacles)
	world.add_training_dummy(DUMMY_ID, GameConst.TRAINING_DUMMY_POS)
	world.wave.load_default(GameConst.TRAINING_WAVE_CENTER, Vector3.RIGHT)
	session.register_interactable({"id": DOOR_TO_TRAINING, "type": "npc", "room": PROOF_ROOM_ID,
		"position": GameConst.TRAINING_DOOR_IN, "name": "Porta", "label": "Entrar no treino",
		"on_complete": Callable(self, "_enter_training")})
	session.register_interactable({"id": DOOR_TO_PROOF, "type": "npc", "room": GameConst.TRAINING_ROOM_ID,
		"position": GameConst.TRAINING_DOOR_OUT, "name": "Porta", "label": "Voltar à sala de prova",
		"on_complete": Callable(self, "_leave_training")})


## Passo da sessão: entra/sai de membros, aplica intenções, avança o combate e devolve o estado.
func step(dt: float, ctx: Dictionary) -> void:
	var players: Dictionary = ctx["players"]
	_sync_members(players)
	for pid in _member_ids():
		_sync_in(pid, players[pid])
	for item in ctx["intents"]:
		_apply_intent(item)
	_tick_wave(dt)
	world.step(dt)
	for pid in _member_ids():
		_sync_out(pid, players[pid])
	_update_revive_targets()
	_dispatch(world.drain_events())
	_send_dummy_state("", false)


func is_member(player_id: String) -> bool:
	return _members.has(player_id)


func dummy_hp() -> float:
	return world.get_combatant(DUMMY_ID).hp


func on_player_left(player_id: String) -> void:
	_drop_member(player_id)


func _enter_training(player_id: String, _target_id: String) -> void:
	_session.move_player_to_room(player_id, GameConst.TRAINING_ROOM_ID, GameConst.TRAINING_SPAWN)


func _leave_training(player_id: String, _target_id: String) -> void:
	_session.move_player_to_room(player_id, PROOF_ROOM_ID, GameConst.PROOF_SPAWN_BACK)


func _sync_members(players: Dictionary) -> void:
	for pid in players.keys():
		var player: SessionPlayer = players[pid]
		if player.room_id == GameConst.TRAINING_ROOM_ID and not _members.has(pid):
			_add_member(pid, player)
		elif player.room_id != GameConst.TRAINING_ROOM_ID and _members.has(pid):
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
	_send_dummy_state(pid, true)


func _drop_member(pid: String) -> void:
	world.remove_combatant(pid)
	_members.erase(pid)
	_revive_unregister(pid)


func _member_ids() -> Array:
	var ids := _members.keys()
	ids.sort()
	return ids


## Posição e guarda da simulação para o combate. Quem está caído fica onde caiu.
func _sync_in(pid: String, player: SessionPlayer) -> void:
	var c := world.get_combatant(pid)
	if not c.downed:
		c.position = player.sim.position
		c.facing = Vector3(sin(player.sim.yaw), 0.0, cos(player.sim.yaw))
	c.air_height = player.sim.height   # pulo: perigos rasteiros passam por baixo (Movimento)
	world.set_guard(pid, player.sim.guarding)


func _apply_intent(item: Dictionary) -> void:
	var pid: String = item["player_id"]
	if not _members.has(pid):
		return
	var intent: String = item["intent"]
	if intent == "dodge":
		var sim := _session.players[pid].sim as CharacterSim
		var res := world.try_dodge(pid, Vector3(sim.dodge_dir.x, 0.0, sim.dodge_dir.y))
		if res["ok"]:
			_missions.push_event({"type": MissionIds.EV_DODGE, "actor": pid})
	elif intent == "attack":
		var res := world.basic_attack(pid)
		if res["ok"] and (res.get("hits", []) as Array).has(DUMMY_ID):
			_missions.push_event({"type": MissionIds.EV_TARGET_HIT, "actor": pid, "target_id": DUMMY_ID})
	elif intent.begins_with(CAST_INTENT_PREFIX):
		_cast_slot(pid, intent.trim_prefix(CAST_INTENT_PREFIX).to_upper(), item.get("aim", Vector3.ZERO))


## Técnica pelo slot (Q/R/F/C). A mira vira direção plana a partir do personagem.
func _cast_slot(pid: String, slot: String, aim: Vector3) -> void:
	var c := world.get_combatant(pid)
	var dir := aim - c.position
	world.abilities.cast_slot(pid, slot, {"dir": Vector3(dir.x, 0.0, dir.z)})


## Vida, mana e vigor voltam para a simulação do jogador (autoridade da sala: combate).
func _sync_out(pid: String, player: SessionPlayer) -> void:
	var c := world.get_combatant(pid)
	player.sim.hp = c.hp
	player.sim.mana = c.mana
	player.sim.stamina = c.stamina
	if c.downed:
		_session.reposition_player(pid, c.position, player.sim.yaw)


func _tick_wave(dt: float) -> void:
	if world.wave.running or _members.is_empty():
		return
	_wave_timer -= dt
	if _wave_timer <= 0.0:
		world.wave.start()


func _dispatch(events: Array[Dictionary]) -> void:
	for e in events:
		match str(e["type"]):
			"danger_warning":
				_warnings[e["warning_id"]] = true
				_session.broadcast_event("danger_warning", {"warning_id": e["warning_id"], "kind": e["kind"],
					"area": e["area"], "duration": e["duration"]})
			"danger_cleared":
				_warnings.erase(e["warning_id"])
				_session.broadcast_event("danger_cleared", {"warning_id": e["warning_id"]})
			"damage":
				_damage_event(e)
			"downed":
				_session.broadcast_event("player_downed", {"player_id": e["id"], "seconds_left": e["seconds_left"]})
			"revived":
				_session.broadcast_event("player_revived", {"player_id": e["id"]})
			"ability_cast":
				_ability_event(e)
			"status":
				_session.broadcast_event("combat_status", {"target_id": e["target"], "status": e["status"],
					"seconds": e["seconds"]})
			"dodged":
				_session.broadcast_event("combat_result", {"result": "dodged", "target_id": e["target"],
					"source_id": e["source"]})
			"wave_finished":
				_wave_timer = GameConst.TRAINING_WAVE_RESTART
			"room_retry":
				_retry_room()
			"defeat":
				_end_attempt()
	_update_alert()


## Segunda chance compartilhada (solo ou grupo caído): a sala recomeça na entrada, relógio segue.
func _retry_room() -> void:
	for pid in _member_ids():
		_session.reposition_player(pid, GameConst.TRAINING_SPAWN, 0.0)
		(_session.players[pid] as SessionPlayer).sim.reset_combat()   # previsão do golpe junto do combate (Movimento)
	_session.broadcast_event("room_retry", {"clock_continues": true})


## Campanha: cair sem chance de volta recomeça a sala de treino, sem limite. Personagens inteiros
## na entrada, dummies e onda de volta ao começo. Sem tela de derrota.
func _end_attempt() -> void:
	world.state = CombatWorld.STATE_PLAYING
	world.second_chances_left = CombatWorld.SECOND_CHANCES
	world.abilities.clear_effects()
	world.wave.reset()
	for pid in _member_ids():
		var c := world.get_combatant(pid)
		if c != null:
			c.restore_full()
			c.cooldowns.clear()
		_session.reposition_player(pid, GameConst.TRAINING_SPAWN, 0.0)
		(_session.players[pid] as SessionPlayer).sim.reset_combat()   # previsão do golpe junto do combate (Movimento)
	_session.broadcast_event("room_retry", {"clock_continues": true})


func _damage_event(e: Dictionary) -> void:
	var result := "guarded" if bool(e.get("guarded", false)) else "hit"
	_session.broadcast_event("combat_result", {"result": result, "target_id": e["target"], "source_id": e["source"]})
	var target := world.get_combatant(str(e["target"]))
	if target == null or target.team != CombatantState.TEAM_PLAYER or int(e["amount"]) <= 0:
		return
	_session.broadcast_event("player_damaged", {"player_id": e["target"], "amount": e["amount"],
		"source_id": e["source"]})


func _update_alert() -> void:
	var active := not _warnings.is_empty()
	if active != _alert:
		_alert = active
		_session.broadcast_event("combat_alert", {"active": active})


func _send_dummy_state(to: String, force: bool) -> void:
	var dummy := world.get_combatant(DUMMY_ID)
	var hp := int(round(dummy.hp))
	if not force and hp == _dummy_hp_sent:
		return
	_dummy_hp_sent = hp
	var data := {"dummy_id": DUMMY_ID, "pos": dummy.position, "hp": hp, "hp_max": int(dummy.hp_max)}
	if to == "":
		_session.broadcast_event("training_dummy", data)
	else:
		_session.send_event(to, "training_dummy", data)


# --- Reanimação com E: alvo caído vira interagível na posição de queda ---

func _update_revive_targets() -> void:
	for pid in _member_ids():
		var c := world.get_combatant(pid)
		if c.downed:
			if not _revive_registered.has(pid):
				_session.register_interactable({"id": REVIVE_PREFIX + pid, "type": "revive",
					"room": GameConst.TRAINING_ROOM_ID, "position": c.position, "radius": CombatWorld.REVIVE_RANGE,
					"name": "Caído", "label": "Reanimar",
					"enabled": Callable(self, "_is_downed").bind(pid),
					"on_complete": Callable(self, "_revive_pressed")})
				_revive_registered[pid] = true
		else:
			_revive_unregister(pid)


func _revive_unregister(pid: String) -> void:
	if _revive_registered.has(pid):
		_session.unregister_interactable(REVIVE_PREFIX + pid)
		_revive_registered.erase(pid)


func _is_downed(pid: String) -> bool:
	var c := world.get_combatant(pid)
	return c != null and c.downed


func _revive_pressed(reviver_id: String, target_id: String) -> void:
	world.set_reviving(reviver_id, target_id.trim_prefix(REVIVE_PREFIX))


## Técnica usada: o cliente toca o lançamento na origem e o impacto no ponto escolhido pelo servidor.
func _ability_event(e: Dictionary) -> void:
	var caster := world.get_combatant(str(e["caster"]))
	var origin: Vector3 = caster.position if caster != null else Vector3.ZERO
	var dir: Vector3 = e.get("dir", Vector3.ZERO)
	_session.broadcast_event("ability_used", {"caster_id": e["caster"], "ability_id": e["ability"],
		"origin": origin, "direction": dir})
	_session.broadcast_event("ability_impact", {"ability_id": e["ability"],
		"pos": e.get("point", origin), "direction": dir})
