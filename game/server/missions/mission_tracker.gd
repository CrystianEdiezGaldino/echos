class_name MissionTracker
extends RefCounted
## Rastreador de um participante numa instância. Aplica eventos confirmados pelo
## servidor sobre o MissionProfile da conta e devolve o que mudou.
## Elegibilidade (pré-requisitos cumpridos na conta) é separada de participação:
## quem participa sem ser elegível não avança etapas, só recebe recompensa de ajuda.

var char_id: String
var profile: MissionProfile
var catalog: MissionCatalog
var progress: Dictionary = {}      # mission_id -> {step: Array de valores distintos}
var _done_in_run: Dictionary = {}  # mission_id -> true
var failed: Dictionary = {}        # mission_id -> true (falhou nesta instância; não é conta)
var log: Dictionary = _new_log()


static func _new_log() -> Dictionary:
	return {"completed": [], "first_time": [], "grants": [], "unlocks": [],
		"repeat_rewards": [], "blocked": []}


func _init(p_char_id: String, p_profile: MissionProfile, p_catalog: MissionCatalog) -> void:
	char_id = p_char_id
	profile = p_profile
	catalog = p_catalog


func is_eligible(def: MissionDef) -> bool:
	for pre in def.prerequisites:
		if not profile.is_completed(pre):
			return false
	return true


func state_of(mission_id: String) -> String:
	var def := catalog.get_def(mission_id)
	if def == null:
		return MissionIds.STATE_LOCKED
	if profile.is_completed(mission_id):
		return MissionIds.STATE_COMPLETED
	if failed.has(mission_id):
		return MissionIds.STATE_FAILED
	if progress.has(mission_id):
		return MissionIds.STATE_ACTIVE
	return MissionIds.STATE_AVAILABLE if is_eligible(def) else MissionIds.STATE_LOCKED


func states() -> Dictionary:
	var out := {}
	for id in catalog.ids():
		out[id] = state_of(id)
	return out


## Aplica um evento. is_actor: este participante é quem agiu (eventos "actor").
## Devolve {changes, grants, unlocks, repeat_rewards, blocked} só desta chamada.
func apply(event: Dictionary, run_flags: Dictionary, is_actor: bool) -> Dictionary:
	var result := {"changes": [], "grants": [], "unlocks": [], "repeat_rewards": [], "blocked": []}
	for def in catalog.defs():
		if _done_in_run.has(def.id) and not def.loop_in_run:
			continue
		if not _matches_any(def, event, run_flags, is_actor):
			continue
		if not is_eligible(def) or (profile.is_completed(def.id) and not def.repeatable):
			_note_blocked(def, result)
			continue
		_advance(def, event, run_flags, is_actor, result)
	return result


func _matches_any(def: MissionDef, event: Dictionary, run_flags: Dictionary, is_actor: bool) -> bool:
	for b in def.bindings:
		if _binding_matches(b, event, run_flags, is_actor):
			return true
	return false


func _binding_matches(b: Dictionary, event: Dictionary, run_flags: Dictionary, is_actor: bool) -> bool:
	if b.get("event", "") != event.get("type", ""):
		return false
	if b.get("scope", "actor") == "actor" and not is_actor:
		return false
	for flag in b.get("requires_run", []):
		if not bool(run_flags.get(flag, false)):
			return false
	for flag in b.get("forbids_run", []):
		if bool(run_flags.get(flag, false)):
			return false
	var require: Dictionary = b.get("require", {})
	for key in require:
		if not (require[key] as Array).has(event.get(key)):
			return false
	return true


func _note_blocked(def: MissionDef, result: Dictionary) -> void:
	if def.prerequisites.is_empty() or is_eligible(def):
		return  # missão não repetível já concluída: silêncio, sem recompensa de ajuda
	if not (result["blocked"] as Array).has(def.id):
		(result["blocked"] as Array).append(def.id)
		(result["repeat_rewards"] as Array).append(def.id)
	if not (log["blocked"] as Array).has(def.id):
		(log["blocked"] as Array).append(def.id)
		(log["repeat_rewards"] as Array).append(def.id)


func _advance(def: MissionDef, event: Dictionary, run_flags: Dictionary, is_actor: bool,
		result: Dictionary) -> void:
	var was_started := progress.has(def.id)
	var steps: Dictionary = progress.get(def.id, {})
	for b in def.bindings:
		if _binding_matches(b, event, run_flags, is_actor):
			_record_step(steps, b, event)
	progress[def.id] = steps
	if _is_complete(def, steps):
		_complete(def, result)
	elif not was_started and not profile.is_completed(def.id):
		(result["changes"] as Array).append(
			{"mission_id": def.id, "state": MissionIds.STATE_ACTIVE, "first_time": false})


func _record_step(steps: Dictionary, b: Dictionary, event: Dictionary) -> void:
	var step: String = b["step"]
	var values: Array = steps.get(step, [])
	var key: String = b.get("distinct_key", "")
	if key == "":
		if values.is_empty():
			values.append(true)
	else:
		var v: Variant = event.get(key, "")
		if String(v) != "" and not values.has(v):
			values.append(v)
	steps[step] = values


func _is_complete(def: MissionDef, steps: Dictionary) -> bool:
	for step in def.steps:
		var needed := 1
		for b in def.bindings:
			if b["step"] == step:
				needed = int(b.get("count", 1))
		if (steps.get(step, []) as Array).size() < needed:
			return false
	return true


func _complete(def: MissionDef, result: Dictionary) -> void:
	var first := profile.record_completion(def.id)
	(result["changes"] as Array).append(
		{"mission_id": def.id, "state": MissionIds.STATE_COMPLETED, "first_time": first})
	(log["completed"] as Array).append(def.id)
	if first:
		(log["first_time"] as Array).append(def.id)
	else:
		(result["repeat_rewards"] as Array).append(def.id)
		(log["repeat_rewards"] as Array).append(def.id)
	_apply_rewards(def, result)
	if def.loop_in_run:
		progress.erase(def.id)
	else:
		_done_in_run[def.id] = true


func _apply_rewards(def: MissionDef, result: Dictionary) -> void:
	for g in def.on_complete.get("grants", []):
		var grant := g as Dictionary
		if bool(grant.get("once", false)) and not profile.try_grant_once(grant["kind"], grant["id"]):
			continue
		if grant["kind"] == MissionIds.KIND_STAMP:
			profile.add_stamp(grant["id"])
		(result["grants"] as Array).append(grant.duplicate())
		(log["grants"] as Array).append(grant.duplicate())
	for u in def.on_complete.get("unlocks", []):
		if u == MissionIds.UNLOCK_BRIDGE:
			profile.access[u] = true
		(result["unlocks"] as Array).append(u)
		if not (log["unlocks"] as Array).has(u):
			(log["unlocks"] as Array).append(u)
	for flag in def.on_complete.get("diary_flags", []):
		profile.diary[flag] = true


## Contexto de diálogo da conta: dados simples que o servidor envia ao cliente.
## O cliente avalia condições de fala sobre isto; nunca altera missão.
func dialogue_context(run_flags: Dictionary = {}, level: int = 1) -> Dictionary:
	return {
		"missions": states(),
		"flags": {
			"nilo_rescued": profile.has_flag("nilo_rescued"),
			"bridge_access": profile.has_flag("bridge_access"),
			"compass_given": profile.has_flag("compass_given"),
		},
		"run": run_flags.duplicate(),
		"level": level,
	}


## Relógio zerou ou a expedição falhou: as missões iniciadas e não concluídas viram "failed".
## A conta não muda: a conclusão anterior continua valendo e a próxima instância recomeça.
func mark_failed() -> Array:
	var marked: Array = []
	for mission_id in progress:
		if not profile.is_completed(mission_id) and not failed.has(mission_id):
			failed[mission_id] = true
			marked.append(mission_id)
	return marked
