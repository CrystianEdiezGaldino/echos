class_name EncounterDirector
extends RefCounted
## Encontros de uma ilha (servidor, puro, determinístico). Monta os inimigos de um EncounterData quando o
## gatilho dispara; cada inimigo tem semente própria (semente do encontro + índice * SEED_STEP). Um inimigo
## a zero PV fica acalmado (is_dead) e sai do jogo sem morrer. O encontro conclui quando todos estão
## acalmados. Os inimigos vivos do mesmo ilha enxergam uns aos outros como aliados (o Musgo Vivo cura).
## Eventos próprios: encounter_started {encounter_id}, encounter_cleared {encounter_id}; o resto são os
## eventos dos próprios adversários (warning, warning_cleared, channel_*, hit, heal...).

const STATUS_WAITING := "espera"
const STATUS_ACTIVE := "ativo"
const STATUS_CLEARED := "concluido"
const SEED_STEP := 101

var island_id: String
var origin: Vector3
var _encounters: Array = []  # [{id, gatilho, semente, inimigos, status, enemies: [{key, ficha, enemy}]}]
var _fired: Dictionary = {}


func _init(data: Dictionary, p_origin: Vector3 = Vector3.ZERO) -> void:
	island_id = str(data.get("ilha", ""))
	origin = p_origin
	for enc: Dictionary in data.get("encontros", []):
		_encounters.append({"id": str(enc["id"]), "gatilho": str(enc["gatilho"]),
			"semente": int(enc.get("semente", EncounterData.DEFAULT_SEED)), "inimigos": enc["inimigos"],
			"status": STATUS_WAITING, "enemies": []})


## Dispara os encontros de gatilho "inicio" (e quaisquer outros já prontos). Chamar uma vez na montagem.
func start() -> Array[Dictionary]:
	return _activate_ready()


## Dispara "evento:<nome>". Devolve os eventos de quem entrou em cena.
func fire(event_name: String) -> Array[Dictionary]:
	_fired[event_name] = true
	return _activate_ready()


## players: [{id, pos:Vector3, alive:bool}]. Passo de simulação de todos os encontros ativos.
func step(dt: float, players: Array) -> Array[Dictionary]:
	var events := _activate_ready()
	for enc: Dictionary in _encounters:
		if enc["status"] != STATUS_ACTIVE:
			continue
		for entry: Dictionary in enc["enemies"]:
			var enemy: Variant = entry["enemy"]
			if enemy.is_dead():
				continue
			events.append_array(enemy.step(dt, _targets_for(str(entry["key"]), players)))
		events.append_array(_refresh(enc))
	events.append_array(_activate_ready())
	_apply_heals(events)
	return events


## Cura de aliado (AiEnemyBase.heal é aplicado por quem é dono do aliado: aqui, o diretor).
func _apply_heals(events: Array[Dictionary]) -> void:
	for ev in events:
		if ev.get("type", "") != "heal":
			continue
		var entry := _entry(str(ev.get("alvo", "")))
		if entry.is_empty() or not entry["enemy"].has_method("heal"):
			continue
		entry["enemy"].heal(int(ev.get("amount", 0)))


func _entry(key: String) -> Dictionary:
	for enc: Dictionary in _encounters:
		for entry: Dictionary in enc["enemies"]:
			if entry["key"] == key:
				return entry
	return {}


func status_of(encounter_id: String) -> String:
	for enc: Dictionary in _encounters:
		if enc["id"] == encounter_id:
			return str(enc["status"])
	return ""


func is_complete() -> bool:
	for enc: Dictionary in _encounters:
		if enc["status"] != STATUS_CLEARED:
			return false
	return not _encounters.is_empty()


func encounter_ids() -> Array[String]:
	var out: Array[String] = []
	for enc: Dictionary in _encounters:
		out.append(str(enc["id"]))
	return out


## Entradas para apresentação: [{encounter_id, key, ficha, enemy, dead}] de todos os encontros já montados.
func entries() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for enc: Dictionary in _encounters:
		for entry: Dictionary in enc["enemies"]:
			out.append({"encounter_id": enc["id"], "key": entry["key"], "ficha": entry["ficha"],
				"enemy": entry["enemy"], "dead": entry["enemy"].is_dead()})
	return out


func _activate_ready() -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	for enc: Dictionary in _encounters:
		if enc["status"] == STATUS_WAITING and _trigger_ready(str(enc["gatilho"])):
			events.append_array(_spawn_encounter(enc))
	return events


func _trigger_ready(trigger: String) -> bool:
	if trigger == EncounterData.TRIGGER_START:
		return true
	if trigger.begins_with(EncounterData.TRIGGER_EVENT_PREFIX):
		return _fired.has(trigger.substr(EncounterData.TRIGGER_EVENT_PREFIX.length()))
	if trigger.begins_with(EncounterData.TRIGGER_ENCOUNTER_PREFIX):
		return status_of(trigger.substr(EncounterData.TRIGGER_ENCOUNTER_PREFIX.length())) == STATUS_CLEARED
	return false


func _spawn_encounter(enc: Dictionary) -> Array[Dictionary]:
	var defs: Array = enc["inimigos"]
	for idx in defs.size():
		var d: Dictionary = defs[idx]
		var pos := origin + EncounterData.vector_of(d["pos"])
		var seed_value := int(enc["semente"]) + idx * SEED_STEP
		var enemy: Variant = _create(str(d["ficha"]), pos, seed_value)
		if enemy == null:
			continue
		enc["enemies"].append({"key": "%s/%d" % [enc["id"], idx], "ficha": str(d["ficha"]), "enemy": enemy})
	enc["status"] = STATUS_ACTIVE
	return [{"type": "encounter_started", "encounter_id": enc["id"]}]


func _create(ficha: String, pos: Vector3, seed_value: int) -> Variant:
	if ficha == EncounterData.SIRI_ID:
		return AiSiriDeSal.new(ficha, pos, _rng(seed_value))
	return AiEnemyRoster.create(ficha, pos, seed_value)


static func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func _refresh(enc: Dictionary) -> Array[Dictionary]:
	for entry: Dictionary in enc["enemies"]:
		if not entry["enemy"].is_dead():
			return []
	enc["status"] = STATUS_CLEARED
	return [{"type": "encounter_cleared", "encounter_id": enc["id"]}]


## Jogadores (vivos) + os outros inimigos vivos, marcados como aliados.
func _targets_for(own_key: String, players: Array) -> Array:
	var targets: Array = players.duplicate()
	for enc: Dictionary in _encounters:
		for entry: Dictionary in enc["enemies"]:
			if entry["key"] == own_key or entry["enemy"].is_dead():
				continue
			var other: Variant = entry["enemy"]
			targets.append({"id": entry["key"], "pos": other.position, "alive": true, "ally": true,
				"ferido": _wounded(other)})
	return targets


static func _wounded(enemy: Variant) -> bool:
	return enemy is AiEnemyBase and (enemy as AiEnemyBase).hp < (enemy as AiEnemyBase).hp_max
