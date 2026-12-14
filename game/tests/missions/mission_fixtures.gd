class_name MissionFixtures
extends RefCounted
## Auxiliares dos testes de missões (não é um teste: sem prefixo test_).


static func ev(type: String, fields: Dictionary = {}) -> Dictionary:
	var e := {"type": type}
	e.merge(fields, true)
	return e


## Perfil com as missões dadas já concluídas.
static func profile_with(done: Array) -> MissionProfile:
	var p := MissionProfile.new()
	for id in done:
		p.record_completion(String(id))
	return p


static func run_with(chars: Dictionary) -> MissionRun:
	## chars: char_id -> MissionProfile
	var run := MissionRun.new()
	for id in chars:
		run.add_participant(String(id), chars[id])
	return run


static func train(run: MissionRun, actor: String) -> void:
	run.apply_event(ev(MissionIds.EV_DODGE, {"actor": actor}))
	run.apply_event(ev(MissionIds.EV_TARGET_HIT, {"actor": actor, "target_id": "alvo1"}))
	run.apply_event(ev(MissionIds.EV_PLATE_ENGRAVED, {"actor": actor, "plate_id": "placa1"}))


static func light_altars(run: MissionRun) -> void:
	for a in ["altar_a", "altar_b", "altar_c"]:
		run.apply_event(ev(MissionIds.EV_ALTAR_LIT, {"altar_id": a}))


static func finish_bridge(run: MissionRun) -> void:
	run.apply_event(ev(MissionIds.EV_BRIDGE_CROSSED, {"method": "echo"}))
	run.apply_event(ev(MissionIds.EV_DEER_FREED))


## Veterano pronto para o sino (M01-M04 concluídas).
static func veteran() -> MissionProfile:
	return profile_with(["M01", "M02", "M03", "M04"])
