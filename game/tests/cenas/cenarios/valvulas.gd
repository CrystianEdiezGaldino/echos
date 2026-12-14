extends CenaCenario
## Cenário "valvulas": Garça de Cinza abaixo de metade da vida, com fumaça. O eco segura a válvula A a
## 6 m por 2 s e depois a válvula B; com as duas abertas, a fumaça se dissipa. Dano na fumaça é bloqueado
## (demonstrado com um golpe no início). Avisos vão ao barramento, como no bestiário.

const SEED := 2026
const GARCA_POS := Vector3(2.0, 0.0, 0.0)
const GARCA_HP := 2000                             # abaixo de metade de 4200: fumaça ativa
const GARCA_BLOCKED_DAMAGE := 60
const GARCA_BLOCK_AT := 0.5                        # s: golpe bloqueado pela fumaça
const VALVE_A := Vector3(-3.0, 0.0, -3.5)          # no enquadramento do jogador (x 6)
const VALVE_B := Vector3(-3.0, 0.0, 3.5)
const ECHO_A := Vector3(0.0, 0.0, -3.5)            # 3 m da válvula A (dentro dos 6 m)
const ECHO_B := Vector3(0.0, 0.0, 3.5)             # 3 m da válvula B
const ECHO_SWITCH_AT := 6.0                        # s: o eco vai para a válvula B
const ECHO_MOVE_SECONDS := 1.0
const PLAYER_STAND := Vector3(6.0, 0.0, 0.0)
const PLAYER_ID := "jogador"
const ECHO_ID := "eco"
const BODY_RADIUS := 0.8
const BODY_HEIGHT := 1.4
const VALVE_RADIUS := 0.5
const VALVE_HEIGHT := 0.3
const CLOSED_COLOR := Color("#7A6A5A")
const OPEN_COLOR := Color("#8FD6A0")
const GARCA_COLOR := Color("#8C7FA8")
const ECHO_COLOR := Color("#7FB6E8")
const SMOKE_COLOR := Color(0.75, 0.75, 0.78, 0.45)
const SMOKE_COUNT := 6
const SMOKE_RING := 1.6                            # m do centro da Garça
const SMOKE_RADIUS := 1.1
const SMOKE_SPIN := 0.6                            # rad/s
const SMOKE_PULSE := 0.15
const LABEL_SIZE := 40
const WALK_WAIT_SECONDS := 60.0

var _cena: CenaTeste
var _driver: AiDemoEncounter
var _garca: AiGarcaDeCinza
var _root: Node3D
var _garca_body: MeshInstance3D
var _echo_body: MeshInstance3D
var _valve_mats: Dictionary = {}
var _smoke: Array[MeshInstance3D] = []
var _open_warnings: Dictionary = {}
var _blocked_done := false


func build(cena: CenaTeste) -> void:
	_cena = cena
	_root = Node3D.new()
	_root.name = "Valvulas"
	cena.add_child(_root)
	_garca = AiGarcaDeCinza.new(GARCA_POS, SEED, [VALVE_A, VALVE_B])
	_garca.hp = GARCA_HP
	_build_meshes()
	_driver = AiDemoEncounter.new()
	_driver.enemies = [_garca]
	_driver.targets_provider = Callable(self, "_targets")
	_driver.events_emitted.connect(_on_events)
	_driver.ticked.connect(_on_ticked)
	cena.add_child(_driver)
	cena.run_script([
		{"log": "valvulas: eco segura a válvula A, depois a B"},
		{"walk": PLAYER_STAND},
		{"wait": WALK_WAIT_SECONDS},
	])


func _build_meshes() -> void:
	_garca_body = _capsule(BODY_RADIUS, BODY_HEIGHT, GARCA_COLOR, "Garca")
	_echo_body = _capsule(0.35, 1.0, ECHO_COLOR, "Eco")
	_add_label(_echo_body, "Eco", 1.0)
	_add_label(_garca_body, "Garça de Cinza", BODY_HEIGHT)
	for pair in [["valvula_1", VALVE_A], ["valvula_2", VALVE_B]]:
		var valve := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = VALVE_RADIUS
		cyl.bottom_radius = VALVE_RADIUS
		cyl.height = VALVE_HEIGHT
		valve.mesh = cyl
		valve.position = pair[1] + Vector3(0.0, VALVE_HEIGHT * 0.5, 0.0)
		var mat := _material(CLOSED_COLOR, 1.0)
		valve.material_override = mat
		_valve_mats[pair[0]] = mat
		_root.add_child(valve)
	for i in SMOKE_COUNT:
		var puff := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = SMOKE_RADIUS
		sphere.height = SMOKE_RADIUS * 2.0
		puff.mesh = sphere
		puff.material_override = _material(SMOKE_COLOR, SMOKE_COLOR.a)
		puff.visible = false
		_root.add_child(puff)
		_smoke.append(puff)


func _capsule(radius: float, height: float, color: Color, node_name: String) -> MeshInstance3D:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	var body := MeshInstance3D.new()
	body.name = node_name
	body.mesh = mesh
	body.material_override = _material(color, color.a)
	_root.add_child(body)
	return body


func _add_label(body: MeshInstance3D, text: String, height: float) -> void:
	var label := Label3D.new()
	label.text = text
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.font_size = LABEL_SIZE
	label.position = Vector3(0.0, height + 0.5, 0.0)
	body.add_child(label)


static func _material(color: Color, alpha: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color.r, color.g, color.b, alpha)
	if alpha < 1.0:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return mat


## Posição do eco no instante `t`: na válvula A, depois desliza até a B.
func _echo_pos(t: float) -> Vector3:
	if t < ECHO_SWITCH_AT:
		return ECHO_A
	var k := clampf((t - ECHO_SWITCH_AT) / ECHO_MOVE_SECONDS, 0.0, 1.0)
	return ECHO_A.lerp(ECHO_B, k)


func _targets() -> Array:
	var player_pos := PLAYER_STAND
	if _cena != null and _cena._local != null:
		player_pos = _cena._local.prediction.sim.position
	return [
		{"id": PLAYER_ID, "pos": player_pos, "alive": true},
		{"id": ECHO_ID, "pos": _echo_pos(_driver.sim_time), "alive": true},
	]


func _on_ticked(sim_time: float) -> void:
	if not _blocked_done and sim_time >= GARCA_BLOCK_AT:
		_blocked_done = true
		_on_events(_garca.take_damage(GARCA_BLOCKED_DAMAGE))
	_garca_body.position = _garca.position + Vector3(0.0, BODY_HEIGHT * 0.5 + BODY_RADIUS, 0.0)
	_echo_body.position = _echo_pos(sim_time) + Vector3(0.0, 0.5, 0.0)
	_update_smoke(sim_time)


func _update_smoke(sim_time: float) -> void:
	for i in _smoke.size():
		var angle := SMOKE_SPIN * sim_time + TAU * float(i) / float(SMOKE_COUNT)
		var pulse := 1.0 + SMOKE_PULSE * sin(sim_time * 2.0 + float(i))
		_smoke[i].position = _garca.position + Vector3(cos(angle) * SMOKE_RING, BODY_HEIGHT * 0.5, sin(angle) * SMOKE_RING)
		_smoke[i].scale = Vector3.ONE * pulse


func _on_events(events: Array) -> void:
	for ev in events:
		match str(ev.get("type", "")):
			"warning":
				_open_warnings[str(ev["id"])] = true
				print("[valvulas] aviso %s t=%.2f execucao=%.2f" % [str(ev["kind"]), float(ev["start_time"]), float(ev["execute_time"])])
				EventBus.danger_warning.emit(str(ev["id"]), str(ev["kind"]), ev["area"], float(ev["duration"]))
			"warning_cleared":
				_open_warnings.erase(str(ev["id"]))
				EventBus.danger_cleared.emit(str(ev["id"]))
			"valve_opened":
				print("[valvulas] %s aberta t=%.2f" % [str(ev["id"]), float(ev["time"])])
				(_valve_mats[str(ev["id"])] as StandardMaterial3D).albedo_color = OPEN_COLOR
			"smoke_started":
				print("[valvulas] fumaça começa t=%.2f" % float(ev["time"]))
				_set_smoke(true)
			"smoke_cleared":
				print("[valvulas] fumaça dissipa t=%.2f" % float(ev["time"]))
				_set_smoke(false)
			"smoke_blocked":
				print("[valvulas] dano %d bloqueado pela fumaça" % int(ev["amount"]))


func _set_smoke(on: bool) -> void:
	for puff in _smoke:
		puff.visible = on
