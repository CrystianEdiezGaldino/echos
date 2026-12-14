extends CenaCenario
## Cenário "bestiario": arena simples (chão neutro da sala de prova). Os dez adversários do capítulo 05
## aparecem um por vez, perto do jogador, com o nome em cima; no fim vem o Siri de Sal (do cais).
## Quem já tem modelo (MobModelView.MODELS) aparece animado; os outros, em cápsula com a cor do tipo.
## Os avisos de perigo vão ao barramento (danger_warning / danger_cleared), como no jogo; a apresentação
## os desenha.

const SEED := 2026
const SPAWN_POS := Vector3(1.0, 0.0, 0.0)        # a 5 m do jogador
const PLAYER_STAND := Vector3(6.0, 0.0, 0.0)     # dentro da sala de prova
const PLAYER_ID := "jogador"
const SHOW_SECONDS := 9.0                         # s de cada adversário na arena
const LEAD_SECONDS := 3.0                         # s para o jogador chegar à sala antes do primeiro
const BODY_RADIUS := 0.35
const BODY_HEIGHT := 1.0
const BIG_SCALE := 2.0                            # Garça de Cinza
const BIG_ID := "garca_de_cinza"
const LABEL_SIZE := 40
const LABEL_GAP := 0.35                           # m acima da cápsula
const DEFAULT_COLOR := Color.WHITE
const WALK_WAIT_SECONDS := 120.0
const SIRI_ID := "siri_de_sal"                    # fora do roster: a IA dele é do encontro do cais
const SIRI_NAME := "Siri de Sal"
const COLORS := {
	"agua_viva": Color("#4FC3C7"),
	"enguia": Color("#2E6B57"),
	"vigia_oco": Color("#9A7B4F"),
	"eco_perdido": Color("#B9A6E0"),
	"musgo_vivo": Color("#6BAF4A"),
	"gaivota_de_vidro": Color("#DDEFF5"),
	"caramujo": Color("#D8B24A"),
	"caranguejo_coral": Color("#E8745A"),
	"sineiro_vazio": Color("#7F8FA6"),
	"garca_de_cinza": Color("#8C7FA8"),
}

var _cena: CenaTeste
var _driver: AiDemoEncounter
var _enemy = null                                 # AiEnemyBase ou AiSiriDeSal (mesma interface de passo)
var _enemy_index := -1
var _phase_start := 0.0
var _root: Node3D
var _body: Node3D = null
var _view: MobModelView = null
var _lift := 0.0
var _ids: Array = AiEnemyRoster.IDS + [SIRI_ID]
var _open_warnings: Dictionary = {}


func build(cena: CenaTeste) -> void:
	_cena = cena
	_root = Node3D.new()
	_root.name = "Bestiario"
	cena.add_child(_root)
	_driver = AiDemoEncounter.new()
	_driver.targets_provider = Callable(self, "_targets")
	_driver.events_emitted.connect(_on_events)
	_driver.ticked.connect(_on_ticked)
	cena.add_child(_driver)
	cena.run_script([
		{"log": "bestiario: dez adversários e o siri, um por vez"},
		{"walk": PLAYER_STAND},
		{"wait": WALK_WAIT_SECONDS},
	])


func _targets() -> Array:
	var pos := PLAYER_STAND
	if _cena != null and _cena._local != null:
		pos = _cena._local.prediction.sim.position
	return [{"id": PLAYER_ID, "pos": pos, "alive": true}]


func _on_ticked(sim_time: float) -> void:
	if sim_time < LEAD_SECONDS or _enemy_index >= _ids.size():
		return
	if _enemy == null or sim_time - _phase_start >= SHOW_SECONDS:
		_next_enemy(sim_time)
		return
	if _enemy is AiSiriDeSal:
		var events: Array = _enemy.step(GameConst.SIM_DT, _targets())
		if not events.is_empty():
			_on_events(events)
	if _view != null:
		_view.on_moved(_enemy.position, _enemy.facing)
	else:
		_body.position = _enemy.position + Vector3(0.0, _lift, 0.0)


func _next_enemy(sim_time: float) -> void:
	_clear_warnings()
	_enemy_index += 1
	if _body != null:
		_body.queue_free()
		_body = null
		_view = null
	if _enemy_index >= _ids.size():
		_enemy = null
		_driver.enemies = []
		print("[bestiario] fim: %d adversários" % _ids.size())
		return
	var def_id: String = _ids[_enemy_index]
	_enemy = _create_enemy(def_id)
	_driver.enemies = [] if def_id == SIRI_ID else [_enemy]
	_phase_start = sim_time
	if MobModelView.has_model(def_id):
		_build_model(def_id)
	else:
		_build_capsule(def_id)
	print("[bestiario] t=%.1f adversario=%s modelo=%s" % [sim_time, def_id, _view != null])


## O Siri não está no roster (é do cais) e anda sozinho: o cenário dá o passo dele.
func _create_enemy(def_id: String):
	if def_id != SIRI_ID:
		return AiEnemyRoster.create(def_id, SPAWN_POS, SEED)
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	return AiSiriDeSal.new(SIRI_ID, SPAWN_POS, rng)


func _display_name(def_id: String) -> String:
	if def_id == SIRI_ID:
		return SIRI_NAME
	return str(AiEnemyData.load_def(def_id).get("nome", def_id))


func _move_speed(def_id: String) -> float:
	if def_id == SIRI_ID:
		return AiSiriDeSal.MOVE_SPEED
	return float(AiEnemyData.load_def(def_id).get("velocidade", 1.0))


## Modelo animado: o MobModelView anda o corpo até a posição da IA e troca os clipes pelos eventos.
func _build_model(def_id: String) -> void:
	_body = Node3D.new()
	_body.name = def_id
	_body.position = _enemy.position
	_root.add_child(_body)
	var model := MobModelView.instantiate_model(def_id)
	_body.add_child(model)
	_view = MobModelView.new()
	_body.add_child(_view)
	_view.setup(_body, model, _move_speed(def_id))
	_add_label(def_id, float(MobModelView.HEIGHTS[def_id]) + LABEL_GAP)


func _add_label(def_id: String, height: float) -> void:
	var label := Label3D.new()
	label.text = _display_name(def_id)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.font_size = LABEL_SIZE
	label.position = Vector3(0.0, height, 0.0)
	_body.add_child(label)


func _build_capsule(def_id: String) -> void:
	var scale := BIG_SCALE if def_id == BIG_ID else 1.0
	var capsule := CapsuleMesh.new()
	capsule.radius = BODY_RADIUS * scale
	capsule.height = BODY_HEIGHT * scale
	_lift = capsule.height * 0.5 + capsule.radius
	var mat := StandardMaterial3D.new()
	mat.albedo_color = COLORS.get(def_id, DEFAULT_COLOR)
	var mesh := MeshInstance3D.new()
	mesh.mesh = capsule
	mesh.material_override = mat
	_body = mesh
	_add_label(def_id, _lift + LABEL_GAP)
	_root.add_child(_body)


## Avisos de perigo viram sinais do barramento (o cliente desenha; o servidor não é tocado).
func _on_events(events: Array) -> void:
	for ev in events:
		match str(ev.get("type", "")):
			"warning":
				var warning_id := str(ev["id"])
				_open_warnings[warning_id] = true
				print("[bestiario] aviso %s t=%.2f execucao=%.2f" % [str(ev["kind"]), float(ev["start_time"]), float(ev["execute_time"])])
				EventBus.danger_warning.emit(warning_id, str(ev["kind"]), ev["area"], float(ev["duration"]))
				if _view != null:
					_view.on_warning(float(ev["duration"]), str(ev["kind"]))
			"channel_warning":
				print("[bestiario] canalização %s duracao=%.2f" % [str(ev["kind"]), float(ev["duration"])])
				if _view != null:
					_view.on_channel(float(ev["duration"]))
			"defeated":
				if _view != null:
					_view.on_defeated()
			"warning_cleared":
				var cleared_id := str(ev["id"])
				_open_warnings.erase(cleared_id)
				print("[bestiario] fim do aviso %s motivo=%s" % [cleared_id, str(ev["reason"])])
				EventBus.danger_cleared.emit(cleared_id)


func _clear_warnings() -> void:
	for warning_id in _open_warnings.keys():
		EventBus.danger_cleared.emit(str(warning_id))
	_open_warnings.clear()
