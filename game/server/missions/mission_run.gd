class_name MissionRun
extends RefCounted
## Missões de uma instância (ou do cais público, com um participante só).
## Entrada: eventos confirmados pelo servidor, Dictionary com "type" e ids.
## Saída: Dictionary por chamada; sem nós nem rede. Ver MissionIds.EV_* para os tipos.
##
## apply_event(event) -> {
##   accepted: bool, reason: String,
##   participants: {char_id: {changes, grants, unlocks, repeat_rewards, blocked}},
##   run: {flags: {...}, ended: bool, outcome: String, final: String, victory_pending: bool}
## }
## Progressão grava profile.to_dict() de cada participante e entrega "grants".

const OUTCOME_ACTIVE := "active"
const OUTCOME_DAWN := "dawn"
const OUTCOME_EXPIRED := "expired"
const REJECT_UNKNOWN := "evento_desconhecido"
const REJECT_ACTOR := "ator_desconhecido"
const REJECT_METHOD := "metodo_invalido"
const REJECT_LOCKED_BELL := "sino_bloqueado"
const REJECT_ENDED := "instancia_encerrada"
const REJECT_STORY_FLAG := "marca_desconhecida"

const KNOWN_EVENTS: Array[String] = [
	MissionIds.EV_TALK_NPC, MissionIds.EV_DODGE, MissionIds.EV_TARGET_HIT,
	MissionIds.EV_PLATE_ENGRAVED, MissionIds.EV_ALTAR_LIT, MissionIds.EV_BRIDGE_CROSSED,
	MissionIds.EV_DEER_FREED, MissionIds.EV_NILO_FREED, MissionIds.EV_BELL_RUNG,
	MissionIds.EV_TIME_EXPIRED, MissionIds.EV_BELL_MUTE, MissionIds.EV_LIGHT_LIT]
const ACTOR_EVENTS: Array[String] = [
	MissionIds.EV_TALK_NPC, MissionIds.EV_DODGE, MissionIds.EV_TARGET_HIT,
	MissionIds.EV_PLATE_ENGRAVED, MissionIds.EV_BELL_MUTE, MissionIds.EV_LIGHT_LIT]

## "expired": o relógio zerou nesta instância. "returned": o Retornante voltou à ponte por isso,
## e a cela do Nilo (S01) fica fechada até o fim da instância. Nenhum dos dois encerra a instância.
var catalog: MissionCatalog
var flags: Dictionary = {
	"crossed": false, "deer_freed": false, "nilo_freed": false,
	"bell_unlocked": false, "bell_rung": false, "expired": false, "returned": false, "ended": false}
var outcome: String = OUTCOME_ACTIVE
var final_id: String = ""
var _trackers: Dictionary = {}


func _init(p_catalog: MissionCatalog = null) -> void:
	catalog = p_catalog if p_catalog != null else MissionCatalog.load_all()


func add_participant(char_id: String, profile: MissionProfile) -> MissionTracker:
	var t := MissionTracker.new(char_id, profile, catalog)
	_trackers[char_id] = t
	return t


func tracker(char_id: String) -> MissionTracker:
	return _trackers.get(char_id) as MissionTracker


func apply_event(event: Dictionary) -> Dictionary:
	var type := String(event.get("type", ""))
	var reason := _validate(type, event)
	if reason != "":
		return _response(false, reason, {})
	_update_run_flags(type)
	var results := {}
	for char_id in _trackers:
		var is_actor: bool = String(event.get("actor", "")) == char_id
		results[char_id] = (_trackers[char_id] as MissionTracker).apply(event, flags, is_actor)
	if type == MissionIds.EV_BELL_RUNG:
		_record_finals(results)
	return _response(true, "", results)


## Pedido "story_choice": grava uma marca de história na conta de quem escolheu. Só por inserção:
## marca fora de MissionIds.STORY_FLAGS é recusada, e nada que já foi gravado sai.
func story_choice(char_id: String, flag: String) -> Dictionary:
	var t := tracker(char_id)
	if t == null:
		return {"ok": false, "reason": REJECT_ACTOR}
	if not MissionIds.STORY_FLAGS.has(flag):
		return {"ok": false, "reason": REJECT_STORY_FLAG}
	var is_new: bool = t.profile.add_story_flag(flag)
	return {"ok": true, "reason": "", "flag": flag, "new": is_new}


func _validate(type: String, event: Dictionary) -> String:
	if not KNOWN_EVENTS.has(type):
		return REJECT_UNKNOWN
	if ACTOR_EVENTS.has(type) and not _trackers.has(String(event.get("actor", ""))):
		return REJECT_ACTOR
	if bool(flags["ended"]) and not MissionIds.POST_END_EVENTS.has(type):
		return REJECT_ENDED
	match type:
		MissionIds.EV_BRIDGE_CROSSED:
			if not MissionIds.BRIDGE_METHODS.has(event.get("method", "")):
				return REJECT_METHOD
		MissionIds.EV_BELL_RUNG:
			if not bool(flags["bell_unlocked"]):
				return REJECT_LOCKED_BELL
	return ""


func _update_run_flags(type: String) -> void:
	match type:
		MissionIds.EV_BRIDGE_CROSSED:
			flags["crossed"] = true
		MissionIds.EV_DEER_FREED:
			flags["deer_freed"] = true
		MissionIds.EV_NILO_FREED:
			flags["nilo_freed"] = true
		MissionIds.EV_BELL_RUNG:
			flags["bell_rung"] = true
			flags["ended"] = true
			outcome = OUTCOME_DAWN
			final_id = MissionIds.FINAL_NILO_LIVRE if bool(flags["nilo_freed"]) else MissionIds.FINAL_SEM_NILO
		MissionIds.EV_TIME_EXPIRED:
			# Sem derrota: o Retornante volta à ponte com o que já fez (M04, altares, marcas).
			flags["expired"] = true
			flags["returned"] = true
			outcome = OUTCOME_EXPIRED
	if bool(flags["crossed"]) and bool(flags["deer_freed"]):
		flags["bell_unlocked"] = true


func _record_finals(results: Dictionary) -> void:
	## O final entra no diário só de quem concluiu M05 agora (elegível).
	for char_id in results:
		for ch in results[char_id]["changes"]:
			if ch["mission_id"] == MissionIds.M05 and ch["state"] == MissionIds.STATE_COMPLETED:
				(_trackers[char_id] as MissionTracker).profile.record_final(final_id)


func _response(accepted: bool, reason: String, results: Dictionary) -> Dictionary:
	return {
		"accepted": accepted, "reason": reason, "participants": results,
		"run": {"flags": flags.duplicate(), "ended": bool(flags["ended"]), "outcome": outcome,
			"final": final_id, "dawn": outcome == OUTCOME_DAWN,
			"victory_pending": bool(flags["bell_unlocked"]) and not bool(flags["ended"])},
	}


## Resumo do participante: "current" é esta partida; "history" é o acumulado da conta.
func summary(char_id: String) -> Dictionary:
	var t := tracker(char_id)
	if t == null:
		push_error("MissionRun.summary: participante desconhecido %s" % char_id)
		return {}
	var d := t.profile.diary
	return {
		"char_id": char_id,
		"current": {
			"outcome": outcome,
			"final": final_id if t.log["completed"].has(MissionIds.M05) else "",
			"nilo_freed": bool(flags["nilo_freed"]),
			"nilo_in_epilogue": bool(flags["nilo_freed"]) and outcome == OUTCOME_DAWN,
			"completed": (t.log["completed"] as Array).duplicate(),
			"first_time": (t.log["first_time"] as Array).duplicate(),
			"grants": (t.log["grants"] as Array).duplicate(true),
			"repeat_rewards": (t.log["repeat_rewards"] as Array).duplicate(),
			"blocked": (t.log["blocked"] as Array).duplicate(),
			"unlocks": (t.log["unlocks"] as Array).duplicate(),
		},
		"history": {
			"first_final": d["first_final"], "finals": (d["finals"] as Dictionary).duplicate(),
			"nilo_rescued": d["nilo_rescued"], "stamps": (d["stamps"] as Array).duplicate(),
			"completed": t.profile.completed.duplicate(),
		},
		"states": t.states(),
	}
