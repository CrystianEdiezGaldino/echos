class_name MissionSystem
extends RefCounted
## Missões da partida (Integração). Um MissionRun com um participante por jogador.
## Entradas: intent "talk_npc" (só conta perto da Iara) e eventos empurrados pelo treino
## (push_event). Saídas: mission_state_changed, mission_context (contexto de diálogo do cliente)
## e reward_summary quando há recompensa. O cliente nunca conclui missão: só pede (intent).
## Perfis ficam em memória até a Progressão entrar (ponto de extensão: attach_profile).

const NPC_ID := "iara"
const IARA_ID := "npc_iara"
const INTENT_TALK := "talk_npc"
const CONTEXT_LEVEL := 1

var _session: NetSession
var _run: MissionRun
var _queue: Array[Dictionary] = []
var _last_states: Dictionary = {}      # player_id -> {mission_id: state}
var _participants: Array[String] = []


func _init(session: NetSession) -> void:
	_session = session
	_run = MissionRun.new()
	session.register_interactable({"id": IARA_ID, "type": "npc", "room": GameConst.PROOF_ROOM_ID,
		"position": GameConst.IARA_POS, "name": "Iara", "label": "Conversar"})


func on_player_joined(player_id: String) -> void:
	if _run.tracker(player_id) == null:
		_participants.append(player_id)
		_run.add_participant(player_id, MissionProfile.new())
	_last_states[player_id] = _run.tracker(player_id).states()
	_send_context(player_id)


func push_event(event: Dictionary) -> void:
	_queue.append(event)


func step(_dt: float, ctx: Dictionary) -> void:
	var players: Dictionary = ctx["players"]
	for item in ctx["intents"]:
		var pid: String = item["player_id"]
		if str(item["intent"]) == INTENT_TALK and players.has(pid) and _near_iara(players[pid]):
			push_event({"type": MissionIds.EV_TALK_NPC, "actor": pid, "npc": NPC_ID})
	var events := _queue.duplicate()
	_queue.clear()
	for event in events:
		_apply(event)


## Estado de uma missão de um jogador (para testes e para a Progressão).
func state_of(player_id: String, mission_id: String) -> String:
	var t := _run.tracker(player_id)
	return t.state_of(mission_id) if t != null else ""


func _near_iara(player: SessionPlayer) -> bool:
	var p := player.sim.position
	var flat := Vector2(p.x - GameConst.IARA_POS.x, p.z - GameConst.IARA_POS.z)
	return flat.length() <= GameConst.TALK_RANGE


func _apply(event: Dictionary) -> void:
	var res := _run.apply_event(event)
	if not bool(res.get("accepted", false)):
		return
	var participants: Dictionary = res.get("participants", {})
	for pid in participants:
		var result: Dictionary = participants[pid]
		var grants: Array = result.get("grants", [])
		if not grants.is_empty():
			_session.send_event(pid, "reward_summary", {"grants": grants})
	_announce_changes()


func _announce_changes() -> void:
	for pid in _participants:
		var now: Dictionary = _run.tracker(pid).states()
		var before: Dictionary = _last_states.get(pid, {})
		for mission_id in now:
			if before.get(mission_id, "") != now[mission_id]:
				_session.send_event(pid, "mission_state_changed", {"mission_id": mission_id, "state": now[mission_id]})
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
