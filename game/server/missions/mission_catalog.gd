class_name MissionCatalog
extends RefCounted
## Catálogo das missões do capítulo 1. As definições vivem em
## res://shared/data/missions/*.tres; build_defs() é a fonte que gera esses arquivos
## e o reserva se algum arquivo faltar.

const DATA_DIR := "res://shared/data/missions"

var _defs: Dictionary = {}   # id -> MissionDef
var _order: Array[String] = []


static func load_all() -> MissionCatalog:
	var catalog := MissionCatalog.new()
	for built in build_defs():
		var path := "%s/%s.tres" % [DATA_DIR, built.id.to_lower()]
		var def: MissionDef = built
		if ResourceLoader.exists(path):
			var loaded := load(path) as MissionDef
			if loaded != null:
				def = loaded
			else:
				push_error("MissionCatalog: %s inválido, usando definição interna" % path)
		catalog.add(def)
	return catalog


func add(def: MissionDef) -> void:
	if not _defs.has(def.id):
		_order.append(def.id)
	_defs[def.id] = def


func get_def(id: String) -> MissionDef:
	return _defs.get(id) as MissionDef


func ids() -> Array[String]:
	return _order.duplicate()


func defs() -> Array[MissionDef]:
	var out: Array[MissionDef] = []
	for id in _order:
		out.append(_defs[id])
	return out


static func _bind(event: String, step: String, scope: String, extra: Dictionary = {}) -> Dictionary:
	var b := {"event": event, "step": step, "scope": scope}
	b.merge(extra, true)
	return b


static func _make(id: String, title: String, summary: String, prereq: Array[String],
		steps: Array[String], bindings: Array[Dictionary], on_complete: Dictionary,
		repeatable: bool = true) -> MissionDef:
	var d := MissionDef.new()
	d.id = id
	d.title = title
	d.summary = summary
	d.prerequisites = prereq
	d.steps = steps
	d.bindings = bindings
	d.on_complete = on_complete
	d.repeatable = repeatable
	return d


static func build_defs() -> Array[MissionDef]:
	var out: Array[MissionDef] = []
	out.append(_make(MissionIds.M00, "A tentativa", "Tocar o sino do prólogo, sem som.", [],
		["tocar_sino_mudo"],
		[_bind(MissionIds.EV_BELL_MUTE, "tocar_sino_mudo", "actor")],
		{}, false))
	out.append(_make(MissionIds.M01, "Bússola de Iara",
		"Falar com Iara no mapa azul e receber a bússola.", [], ["falar_iara"],
		[_bind(MissionIds.EV_TALK_NPC, "falar_iara", "actor", {"require": {"npc": ["iara"]}})],
		{"grants": [{"kind": MissionIds.KIND_ITEM, "id": MissionIds.ITEM_BUSSOLA, "amount": 1, "once": true}]},
		false))
	var m02 := _make(MissionIds.M02, "Treino do cais",
		"Desviar, acertar o alvo e gravar a placa. O treino pode ser repetido.",
		[MissionIds.M01], ["esquiva", "alvo", "placa"],
		[_bind(MissionIds.EV_DODGE, "esquiva", "actor"),
			_bind(MissionIds.EV_TARGET_HIT, "alvo", "actor"),
			_bind(MissionIds.EV_PLATE_ENGRAVED, "placa", "actor")],
		{"unlocks": [MissionIds.UNLOCK_GRID, MissionIds.UNLOCK_QUEUE]})
	m02.loop_in_run = true
	out.append(m02)
	out.append(_make(MissionIds.M03, "Templo das Marés",
		"Acender três altares distintos.", [MissionIds.M02], ["altares"],
		[_bind(MissionIds.EV_ALTAR_LIT, "altares", "all",
			{"distinct_key": "altar_id", "count": MissionIds.ALTARS_REQUIRED})],
		{"unlocks": [MissionIds.UNLOCK_BRIDGE]}))
	out.append(_make(MissionIds.M04, "A ponte e o Cervo",
		"Cruzar a ponte com o eco ou um parceiro e libertar o Cervo.", [MissionIds.M03],
		["travessia", "cervo"],
		[_bind(MissionIds.EV_BRIDGE_CROSSED, "travessia", "all", {"require": {"method": MissionIds.BRIDGE_METHODS}}),
			_bind(MissionIds.EV_DEER_FREED, "cervo", "all")],
		{"unlocks": [MissionIds.UNLOCK_BELL]}))
	out.append(_make(MissionIds.M05, "O primeiro sino",
		"Tocar o sino antes do tempo acabar.", [MissionIds.M04], ["sino"],
		[_bind(MissionIds.EV_BELL_RUNG, "sino", "all", {"requires_run": ["bell_unlocked"]})],
		{"grants": [{"kind": MissionIds.KIND_ITEM, "id": MissionIds.ITEM_LENCO, "amount": 1, "once": true}]}))
	out.append(_make(MissionIds.M06, "A luz do farol", "Acender a lente do farol e falar com Anil.",
		[MissionIds.M05], ["acender_farol", "falar_anil"],
		[_bind(MissionIds.EV_LIGHT_LIT, "acender_farol", "actor"),
			_bind(MissionIds.EV_TALK_NPC, "falar_anil", "actor", {"require": {"npc": ["anil"]}})],
		{"unlocks": [MissionIds.UNLOCK_BANCADA, MissionIds.UNLOCK_DIARIO, MissionIds.UNLOCK_VIAGEM]},
		false))
	var s01 := _make(MissionIds.S01, "O barqueiro", "Soltar Nilo antes do sino.",
		[MissionIds.M03], ["nilo"],
		[_bind(MissionIds.EV_NILO_FREED, "nilo", "all", {"forbids_run": ["bell_rung", "returned"]})],
		{"grants": [{"kind": MissionIds.KIND_STAMP, "id": MissionIds.STAMP_NILO, "amount": 1, "once": true}],
			"diary_flags": ["nilo_rescued"]})
	s01.optional = true
	out.append(s01)
	return out
