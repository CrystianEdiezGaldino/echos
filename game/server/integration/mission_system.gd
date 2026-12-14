class_name MissionSystem
extends RefCounted
## Missões da partida (Integração). Um MissionRun com um participante por jogador.
## Entradas: intent "talk_npc" (Iara) ou "talk_npc:<npc>" (ex.: Anil, perto do seu ponto), e eventos
## empurrados pelo treino e pelos pontos do Ato I (sino mudo, lente do farol). Saídas: mission_state_changed,
## mission_context (contexto de diálogo do cliente),
## reward_summary, item_collected e, quando há Progressão, as entregas gravadas no PersistStore.
## O cliente nunca conclui missão: só pede (intent).

const NPC_ID := "iara"
const IARA_ID := "npc_iara"
const START_ID := "start_expedition"
const INTENT_TALK := "talk_npc"
const INTENT_TALK_PREFIX := "talk_npc:"
const CONTEXT_LEVEL := 1
const DEFAULT_RUN_ID := "cais"
const BOSS_ID := "cervo_da_mare"
const BOSS_NAME := "Cervo da Maré"
const BOSS_PHASE_OFF := 0
const BOSS_PHASE_COMBAT := 3
## Missão concluída -> etapa de Progressão (uma entrega por personagem e partida).
const STAGE_BY_MISSION := {"M03": "templo", "M04": "ponte", "M05": "sino"}

var _session: NetSession
var _run: MissionRun
var _progression: ProgressionService
var _run_id: String
var _queue: Array[Dictionary] = []
var _last_states: Dictionary = {}      # player_id -> {mission_id: state}
var _participants: Array[String] = []
var _expedition_started := false

## Expedição iniciada (uma vez): o templo liga os altares a partir daqui.
signal expedition_begun
## O relógio do eclipse zerou: o Retornante volta à ponte (ponte e arena reagem; nada se apaga).
signal run_expired
## Uma missão de um jogador mudou de estado (já enviado ao cliente). Usado pelos gatilhos de história (StoryCues).
signal mission_moved(player_id: String, mission_id: String, state: String)
## Uma missão que conclui uma ilha (GameConst.ISLAND_BY_MISSION) ficou concluída para um jogador. A barreira da ponte escuta.
signal island_completed(player_id: String, island_id: String)


func _init(session: NetSession, progression: ProgressionService = null, run_id: String = DEFAULT_RUN_ID) -> void:
	_session = session
	_run = MissionRun.new()
	_progression = progression
	_run_id = run_id
	session.register_interactable({"id": IARA_ID, "type": "npc", "room": GameConst.PROOF_ROOM_ID,
		"position": GameConst.IARA_POS, "name": "Iara", "label": "Conversar"})
	# Ato I: sino mudo (M00, prólogo), lente do farol (M06, acender) e Anil (M06, conversa).
	session.register_interactable({"id": GameConst.PROOF_MUTE_BELL_ID, "type": "objective",
		"room": GameConst.PROOF_ROOM_ID, "position": GameConst.PROOF_MUTE_BELL_POS, "name": "Sino mudo",
		"label": "Tocar o sino", "on_complete": Callable(self, "_on_mute_bell")})
	session.register_interactable({"id": GameConst.PROOF_LIGHT_ID, "type": "objective",
		"room": GameConst.PROOF_ROOM_ID, "position": GameConst.PROOF_LIGHT_POS, "name": "Lente do farol",
		"label": "Acender a lente", "duration": GameConst.LIGHT_HOLD_SECONDS,
		"on_complete": Callable(self, "_on_light_lit")})
	session.register_interactable({"id": GameConst.ANIL_ID, "type": "npc", "room": GameConst.PROOF_ROOM_ID,
		"position": GameConst.ANIL_POS, "name": "Anil", "label": "Conversar"})


func on_player_joined(player_id: String) -> void:
	if _run.tracker(player_id) == null:
		_participants.append(player_id)
		_run.add_participant(player_id, MissionProfile.new())
	_run.tracker(player_id).character_id = _character_of(player_id)
	if _progression != null:
		_progression.create_account(player_id)
		_progression.create_character(player_id, player_id, player_id)
	_last_states[player_id] = _run.tracker(player_id).states()
	_send_context(player_id)
	_send_affinity(player_id)


## Personagem da sessão (pelo retrato): dá a afinidade e a marca "personagem_<id>" nas falas.
func _character_of(player_id: String) -> String:
	return CharacterAffinity.character_for_portrait(str(_session.ack_for(player_id).get("portrait", "")))


## Afinidade do personagem (pelo retrato da sessão): a barra de técnicas e o treino a usam.
func _send_affinity(player_id: String) -> void:
	var character := _character_of(player_id)
	var affinity := CharacterAffinity.affinity_of(character)
	_session.send_event(player_id, "character_affinity", {"character_id": character,
		"name": CharacterAffinity.name_of(character), "affinity": affinity})
	(_session.players[player_id] as SessionPlayer).sim.set_affinity(affinity)   # combos por afinidade (Movimento)


func push_event(event: Dictionary) -> void:
	_queue.append(event)


func step(_dt: float, ctx: Dictionary) -> void:
	var players: Dictionary = ctx["players"]
	for item in ctx["intents"]:
		var pid: String = item["player_id"]
		var intent := str(item["intent"])
		var npc := _talk_npc_of(intent)
		if npc != "" and players.has(pid) and _near_npc(players[pid], npc):
			push_event({"type": MissionIds.EV_TALK_NPC, "actor": pid, "npc": npc})
		elif intent.begins_with(MissionIds.STORY_CHOICE_PREFIX):
			_on_story_choice(pid, intent.trim_prefix(MissionIds.STORY_CHOICE_PREFIX))
	var events := _queue.duplicate()
	_queue.clear()
	for event in events:
		_apply(event)


## Estado de uma missão de um jogador (para testes e para a Progressão).
func state_of(player_id: String, mission_id: String) -> String:
	var t := _run.tracker(player_id)
	return t.state_of(mission_id) if t != null else ""


## Chefe ligado ou desligado. Passa pelo session.set_boss_active (Multiplayer) e avisa os clientes.
func set_boss_active(active: bool) -> void:
	_session.set_boss_active(active)
	_session.broadcast_event("boss_state_changed", {"boss_id": BOSS_ID, "display_name": BOSS_NAME,
		"hp": 0, "hp_max": 0, "phase": BOSS_PHASE_COMBAT if active else BOSS_PHASE_OFF})


## Interagível "Iniciar expedição": uma vez, abre o grupo (session.start_party).
func register_start(room_id: String, position: Vector3) -> void:
	_session.register_interactable({"id": START_ID, "type": "objective", "room": room_id,
		"position": position, "name": "Expedição", "label": "Iniciar expedição",
		"on_complete": Callable(self, "_on_start_expedition")})


func expedition_started() -> bool:
	return _expedition_started


func _on_start_expedition(_player_id: String, _target_id: String) -> void:
	if _expedition_started:
		return
	_expedition_started = true
	_session.start_party()
	expedition_begun.emit()


## Flag da instância (bell_unlocked, bell_rung, crossed, ...). Consulta para os sistemas de sala; nunca escreve.
func run_flag(flag: String) -> bool:
	return bool(_run.flags.get(flag, false))


## Marca de história gravada na conta do personagem (escolha de diálogo). Só consulta.
func has_story_flag(player_id: String, flag: String) -> bool:
	var t := _run.tracker(player_id)
	return t != null and t.profile.has_flag(flag)


## NPC de um intent de conversa: "talk_npc" é a Iara (como sempre); "talk_npc:anil" é o NPC pedido. Outro: "".
static func _talk_npc_of(intent: String) -> String:
	if intent == INTENT_TALK:
		return NPC_ID
	if intent.begins_with(INTENT_TALK_PREFIX):
		return intent.trim_prefix(INTENT_TALK_PREFIX)
	return ""


## Conversa só conta perto do NPC (distância plana, TALK_RANGE). NPC desconhecido: nunca conta.
static func _npc_position(npc: String) -> Vector3:
	if npc == NPC_ID:
		return GameConst.IARA_POS
	if npc == GameConst.ANIL_NPC:
		return GameConst.ANIL_POS
	return Vector3.INF


func _near_npc(player: SessionPlayer, npc: String) -> bool:
	var at := _npc_position(npc)
	if at == Vector3.INF:
		return false
	var p := player.sim.position
	var flat := Vector2(p.x - at.x, p.z - at.z)
	return flat.length() <= GameConst.TALK_RANGE


## Sino mudo (M00): o toque conclui o prólogo. Não repete: a missão é uma vez por personagem.
func _on_mute_bell(player_id: String, _target_id: String) -> void:
	push_event({"type": MissionIds.EV_BELL_MUTE, "actor": player_id})


## Lente do farol (M06): segurar E acende. Só conta depois de M05 (a regra é da missão).
func _on_light_lit(player_id: String, _target_id: String) -> void:
	push_event({"type": MissionIds.EV_LIGHT_LIT, "actor": player_id})


func _apply(event: Dictionary) -> void:
	var res := _run.apply_event(event)
	if not bool(res.get("accepted", false)):
		return
	var participants: Dictionary = res.get("participants", {})
	for pid in participants:
		_deliver_rewards(pid, participants[pid])
	if str(event.get("type", "")) == MissionIds.EV_TIME_EXPIRED:
		run_expired.emit()
	_announce_changes()


## Escolha de diálogo que grava uma marca (pedido "story_choice:<marca>"). Marca recusada não muda nada.
func _on_story_choice(player_id: String, flag: String) -> void:
	var res := _run.story_choice(player_id, flag)
	if not bool(res.get("ok", false)):
		push_warning("MissionSystem: marca recusada '%s' (%s)" % [flag, str(res.get("reason", ""))])
		return
	_send_context(player_id)


## Concessões de missão (itens) e etapas concluídas vão à Progressão; o cliente recebe o resumo.
func _deliver_rewards(pid: String, result: Dictionary) -> void:
	var rewards: Array = []
	var stages: Array = []
	for g in result.get("grants", []):
		var grant: Dictionary = g
		if grant.get("kind", "") != MissionIds.KIND_ITEM:
			continue
		var item := _grant_item(pid, String(grant["id"]))
		if not item.is_empty():
			rewards.append(item)
	for ch in result.get("changes", []):
		var change: Dictionary = ch
		var stage := String(STAGE_BY_MISSION.get(change.get("mission_id", ""), ""))
		if stage != "" and change.get("state", "") == MissionIds.STATE_COMPLETED:
			stages.append(_deliver_stage(pid, stage))
	if rewards.is_empty() and stages.is_empty() and (result.get("grants", []) as Array).is_empty():
		return
	_session.send_event(pid, "reward_summary", {"grants": result.get("grants", []),
		"rewards": rewards, "stages": stages})


func _grant_item(pid: String, item_id: String) -> Dictionary:
	if _progression == null:
		return {}
	var res := _progression.grant_item(pid, item_id, _run_id)
	if not bool(res.get("ok", false)):
		return {}
	if bool(res.get("created", false)):
		_session.send_event(pid, "item_collected", {"item_id": item_id, "character_id": pid, "run_id": _run_id})
	return {"kind": MissionIds.KIND_ITEM, "id": item_id, "character_id": pid, "rarity": "",
		"new": bool(res.get("created", false))}


func _deliver_stage(pid: String, stage: String) -> Dictionary:
	if _progression == null:
		return {}
	var res := _progression.deliver_stage({"run_id": _run_id, "stage": stage, "character_id": pid,
		"contribution": 1.0, "connected": true})
	return {"stage": stage, "character_id": pid, "ok": bool(res.get("ok", false)),
		"status": res.get("status", ""), "result": res.get("result", {})}


func _announce_changes() -> void:
	for pid in _participants:
		var now: Dictionary = _run.tracker(pid).states()
		var before: Dictionary = _last_states.get(pid, {})
		for mission_id in now:
			if before.get(mission_id, "") != now[mission_id]:
				_session.send_event(pid, "mission_state_changed", {"mission_id": mission_id, "state": now[mission_id]})
				mission_moved.emit(pid, mission_id, str(now[mission_id]))
				if str(now[mission_id]) == MissionIds.STATE_COMPLETED and GameConst.ISLAND_BY_MISSION.has(mission_id):
					island_completed.emit(pid, GameConst.ISLAND_BY_MISSION[mission_id])
		_last_states[pid] = now
		_send_context(pid)


func _send_context(player_id: String) -> void:
	var t := _run.tracker(player_id)
	if t == null:
		return
	_session.send_event(player_id, "mission_context", {"context": t.dialogue_context(_run.flags, CONTEXT_LEVEL)})


## Gravar a placa (E, segurado): conta para a etapa "placa" da M02.
func _on_plate_engraved(player_id: String, _target_id: String) -> void:
	push_event({"type": MissionIds.EV_PLATE_ENGRAVED, "actor": player_id, "plate_id": GameConst.PROOF_PLATE_ID})
