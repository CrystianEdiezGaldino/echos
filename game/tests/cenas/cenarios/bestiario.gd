extends CenaCenario
## Cenário "bestiario": arena simples (chão neutro da sala de prova). Os dez adversários do capítulo 05
## aparecem um por vez, perto do jogador, em cápsula com a cor do tipo e o nome. Os avisos de perigo
## vão ao barramento (danger_warning / danger_cleared), como no jogo; a apresentação os desenha.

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
var _enemy: AiEnemyBase = null
var _enemy_index := -1
var _phase_start := 0.0
var _root: Node3D
var _body: MeshInstance3D = null
var _lift := 0.0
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
		{"log": "bestiario: dez adversários um por vez"},
		{"walk": PLAYER_STAND},
		{"wait": WALK_WAIT_SECONDS},
	])


func _targets() -> Array:
	var pos := PLAYER_STAND
	if _cena != null and _cena._local != null:
		pos = _cena._local.prediction.sim.position
	return [{"id": PLAYER_ID, "pos": pos, "alive": true}]


func _on_ticked(sim_time: float) -> void:
	if sim_time < LEAD_SECONDS or _enemy_index >= AiEnemyRoster.IDS.size():
		return
	if _enemy == null or sim_time - _phase_start >= SHOW_SECONDS:
		_next_enemy(sim_time)
		return
	_body.position = _enemy.position + Vector3(0.0, _lift, 0.0)


func _next_enemy(sim_time: float) -> void:
	_clear_warnings()
	_enemy_index += 1
	if _body != null:
		_body.queue_free()
		_body = null
	if _enemy_index >= AiEnemyRoster.IDS.size():
		_enemy = null
		_driver.enemies = []
		print("[bestiario] fim: %d adversários" % AiEnemyRoster.IDS.size())
		return
	var def_id: String = AiEnemyRoster.IDS[_enemy_index]
	_enemy = AiEnemyRoster.create(def_id, SPAWN_POS, SEED)
	_driver.enemies = [_enemy]
	_phase_start = sim_time
	_build_body(def_id)
	print("[bestiario] t=%.1f adversario=%s" % [sim_time, def_id])


func _build_body(def_id: String) -> void:
	var scale := BIG_SCALE if def_id == BIG_ID else 1.0
	var capsule := CapsuleMesh.new()
	capsule.radius = BODY_RADIUS * scale
	capsule.height = BODY_HEIGHT * scale
	_lift = capsule.height * 0.5 + capsule.radius
	var mat := StandardMaterial3D.new()
	mat.albedo_color = COLORS.get(def_id, DEFAULT_COLOR)
	_body = MeshInstance3D.new()
	_body.mesh = capsule
	_body.material_override = mat
	var label := Label3D.new()
	label.text = str(AiEnemyData.load_def(def_id).get("nome", def_id))
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.font_size = LABEL_SIZE
	label.position = Vector3(0.0, _lift + LABEL_GAP, 0.0)
	_body.add_child(label)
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
			"warning_cleared":
				var cleared_id := str(ev["id"])
				_open_warnings.erase(cleared_id)
				print("[bestiario] fim do aviso %s motivo=%s" % [cleared_id, str(ev["reason"])])
				EventBus.danger_cleared.emit(cleared_id)


func _clear_warnings() -> void:
	for warning_id in _open_warnings.keys():
		EventBus.danger_cleared.emit(str(warning_id))
	_open_warnings.clear()
