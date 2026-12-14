class_name LocalPlayer
extends Node
const Enseada = preload("res://shared/enseada.gd")
## Controle do jogador local. Dono: Núcleo.
## A cada passo fixo: lê WASD relativo à câmera, mira no piso e intenção; gera um comando,
## prevê o movimento e envia a janela de comandos. Ao chegar confirmação do servidor,
## reconcilia. Nunca concede dano, recurso ou objetivo: só mostra o que o servidor disse.
##
## Movimento de combate (04-Combate): Espaço pula, Shift rola, Ctrl ou dois toques na mesma direção
## dão o dash. Apertado um pouco cedo (no ar, no meio do rolamento), espera ACTION_BUFFER_TICKS passos.
## motion_event avisa a apresentação (MovementPresenter) do que a previsão começou, recusou ou pousou:
##   "jump", "land", "dash", "dodge", "attack" {index}, "denied" {what: "dodge:vigor", "dash:cargas"...}

signal motion_event(kind: String, data: Dictionary)

const DEMO_LEG_SECONDS := 2.0
const INTENT_ACTIONS := ["interact", "echo", "ability_q", "ability_r", "ability_f", "ability_c", "awaken"]
const BUFFERED_ACTIONS := ["dodge", "dash", "jump"]   # prioridade nesta ordem, inclusive sobre a guarda
const MOVE_ACTIONS := ["move_up", "move_down", "move_left", "move_right"]

var view: PlayerView
var presenter: MovementPresenter
var player_id := ""
var camera: Camera3D                  # câmera ativa (fallback quando não há rig)
var camera_rig: CameraRig             # câmera definitiva (client/camera); tem prioridade
var demo_walk := false                # --demo-walk: anda sozinho para gravações
var demo: RefCounted                # roteiro de demonstração (DemoEchoScript ou DemoTrainingScript): só entradas
var double_tap_dash := true           # dois toques na mesma direção dão o dash
var frozen := false:
	set(value):
		if value and not frozen:
			_intents.clear()
			_clear_buffers()
			_guard_toggle = false
		frozen = value
var _guard_toggle := false
var _external: Array[String] = []
const BUFFER_TICKS := GameConst.ACTION_BUFFER_TICKS
var _dodge_buffer := 0
var _dash_buffer := 0
var _jump_buffer := 0
var _segurando_ataque := false
var _attack_buffer := 0               # clique de golpe dado durante a recuperação: sai quando ela acaba
var _input_clock := 0.0               # s de jogo (passos fixos), para o duplo toque
var _last_tap_action := ""
var _last_tap_time := -1.0
var _demo_ticks := 0
var prediction := PlayerPrediction.new()
var _net: NetClient
var _intents: Array[String] = []
var _announced := false
var _last_target := ""
var _last_progress := -1.0
var _last_stats: Dictionary = {}
var _last_position := Vector3.ZERO
var _speed := 0.0


func setup(net: NetClient, world_parent: Node3D, active_camera: Camera3D) -> void:
	_net = net
	camera = active_camera
	view = PlayerView.new()
	view.name = "LocalPlayerView"
	world_parent.add_child(view)
	presenter = MovementPresenter.new()
	presenter.name = "MovementPresenter"
	world_parent.add_child(presenter)
	presenter.setup(self)
	_net.welcomed.connect(_on_welcomed)
	_net.state_received.connect(_on_state)
	EventBus.room_changed.connect(_on_room_changed)
	EventBus.character_affinity_changed.connect(_on_affinity)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_released("attack"):
		_segurando_ataque = false
	if frozen or event.is_echo():
		return
	if event.is_action_pressed("guard") and Settings.get_value("hold_to_toggle"):
		_guard_toggle = not _guard_toggle
		return
	if not event.is_pressed():
		return
	if _buffer_pressed(event) or _check_double_tap(event):
		return
	for action in INTENT_ACTIONS:
		if event.is_action_pressed(action):
			if _intents.size() < 3 and not _intents.has(action):
				_intents.append(action)
			return
	if event.is_action_pressed("attack"):
		_segurando_ataque = true
		_attack_buffer = GameConst.ATTACK_BUFFER_TICKS


func _buffer_pressed(event: InputEvent) -> bool:
	if event.is_action_pressed("dodge"):
		_dodge_buffer = BUFFER_TICKS
	elif event.is_action_pressed("dash"):
		_dash_buffer = BUFFER_TICKS
	elif event.is_action_pressed("jump"):
		_jump_buffer = BUFFER_TICKS
	else:
		return false
	return true


## Dois toques na mesma direção dentro de DOUBLE_TAP_WINDOW: dash para lá (a tecla continua segurada).
## Não consome o evento: o toque também anda.
func _check_double_tap(event: InputEvent) -> bool:
	if not double_tap_dash:
		return false
	for action in MOVE_ACTIONS:
		if not event.is_action_pressed(action):
			continue
		if action == _last_tap_action and _input_clock - _last_tap_time <= GameConst.DOUBLE_TAP_WINDOW:
			_dash_buffer = BUFFER_TICKS
			_last_tap_action = ""
		else:
			_last_tap_action = action
			_last_tap_time = _input_clock
		return false
	return false


func _physics_process(_delta: float) -> void:
	if player_id == "":
		return
	_demo_ticks += 1
	_input_clock += GameConst.SIM_DT
	var dir := Vector2.ZERO if frozen else read_move_dir()
	var intent := _next_intent()
	var aim := read_aim()
	if demo != null:
		var step: Dictionary = demo.next_input(prediction.sim.position)
		dir = step["dir"]
		if step.has("aim"):
			aim = step["aim"]
		if str(step["intent"]) != "":
			intent = str(step["intent"])
	simulate(dir, aim, intent)
	_net.send_commands(prediction.window())
	_update_view()


## Prevê um passo e avisa a apresentação do que começou, foi recusado ou pousou.
## Só a previsão do passo novo gera aviso; a reconciliação reaplica em silêncio.
func simulate(dir: Vector2, aim: Vector3, intent: String) -> Dictionary:
	var cmd := prediction.make_command(dir, aim, intent)
	var sim := prediction.sim
	if sim.started != "":
		var data := {"index": sim.swing_index} if sim.started == "attack" else {}
		motion_event.emit(sim.started, data)
	if sim.denied != "":
		motion_event.emit("denied", {"what": sim.denied})
	if sim.landed:
		motion_event.emit("land", {})
	return cmd


## WASD em coordenadas do mundo, relativo à tela. Com CameraRig usa a direção dele;
## sem rig, projeta a base da Camera3D no piso. Demonstração (--demo-walk) troca a entrada.
func read_move_dir() -> Vector2:
	var raw := _demo_input() if demo_walk else Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if raw == Vector2.ZERO:
		return Vector2.ZERO
	if camera_rig != null:
		var rig_dir := camera_rig.screen_relative_direction(raw)
		return Vector2(rig_dir.x, rig_dir.z).limit_length(1.0)
	var cam_basis := camera.global_transform.basis if camera != null else Basis.IDENTITY
	var forward := Vector2(-cam_basis.z.x, -cam_basis.z.z).normalized()
	var right := Vector2(cam_basis.x.x, cam_basis.x.z).normalized()
	return (right * raw.x - forward * raw.y).limit_length(1.0)


## Trajetória de demonstração: quatro pernas de DEMO_LEG_SECONDS (frente, direita, trás, esquerda),
## na mesma convenção de Input.get_vector (y positivo = para baixo na tela).
func _demo_input() -> Vector2:
	var legs := [Vector2(0.0, -1.0), Vector2(1.0, 0.0), Vector2(0.0, 1.0), Vector2(-1.0, 0.0)]
	var leg := int(float(_demo_ticks) * GameConst.SIM_DT / DEMO_LEG_SECONDS) % legs.size()
	return legs[leg]


## Ponto de mira: raio da câmera até o plano do piso (y = 0). Sem câmera ou sem interseção,
## usa a própria posição (sem rotação forçada).
func read_aim() -> Vector3:
	var here := prediction.sim.position
	if camera == null or not camera.is_inside_tree():
		return here
	var mouse := camera.get_viewport().get_mouse_position()
	var origin := camera.project_ray_origin(mouse)
	var normal := camera.project_ray_normal(mouse)
	if absf(normal.y) < 0.0001:
		return here
	var t := -origin.y / normal.y
	if t < 0.0:
		return here
	return origin + normal * t


## Intenção do passo. Ordem: externa, rolamento, dash, pulo (estes três esperam o momento certo
## por alguns passos e ganham da guarda), guarda segurada, fila (golpe, técnicas, eco...).
func _next_intent() -> String:
	if not _external.is_empty():
		return _external.pop_front()
	if frozen:
		_clear_buffers()
		return ""
	var buffered := _next_buffered()
	if buffered != "":
		return buffered
	var toggle := bool(Settings.get_value("hold_to_toggle"))
	if not toggle:
		_guard_toggle = false
	if _guard_toggle or (not toggle and Input.is_action_pressed("guard")):
		_segurando_ataque = false
		_attack_buffer = 0
		if _intents.has("interact"):
			_intents.clear()
			return "interact"
		_intents.clear()
		return "guard"
	if not _intents.is_empty():
		return _intents.pop_front()
	return "attack" if _attack_ready() else ""


## Golpe clicado: sai no primeiro passo sem recuperação nem rolamento, dentro de ATTACK_BUFFER_TICKS.
func _attack_ready() -> bool:
	var repetir := _segurando_ataque and Input.is_action_pressed("attack")
	if _attack_buffer <= 0 and not repetir:
		return false
	_attack_buffer = maxi(0, _attack_buffer - 1)
	var sim := prediction.sim
	# A recuperação desconta um passo no começo do próximo comando, antes de decidir o golpe.
	if sim.basic_lock - GameConst.SIM_DT > CombatantState.TIME_EPS or sim.dodge_time_left > 0.0 or sim.dash_time_left > 0.0:
		return false
	_attack_buffer = 0
	return true


## Pulo, dash e rolamento apertados: saem no primeiro passo em que a previsão permite, dentro do buffer.
func _next_buffered() -> String:
	var sim := prediction.sim
	var busy := sim.dodge_time_left > 0.0 or sim.dash_time_left > 0.0
	if _dodge_buffer > 0:
		_dodge_buffer -= 1
		if sim.dodge_time_left <= 0.0:
			_attack_buffer = 0
			_dodge_buffer = 0
			return "dodge"
	if _dash_buffer > 0:
		_dash_buffer -= 1
		if not busy:
			_dash_buffer = 0
			return "dash"
	if _jump_buffer > 0:
		_jump_buffer -= 1
		if not busy and not sim.is_airborne():
			_jump_buffer = 0
			return "jump"
	return ""


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_clear_buffers()
		_intents.clear()
		_guard_toggle = false


func _clear_buffers() -> void:
	_segurando_ataque = false
	_last_tap_action = ""
	_dodge_buffer = 0
	_dash_buffer = 0
	_jump_buffer = 0
	_attack_buffer = 0


func _update_view() -> void:
	var pos := prediction.sim.position
	_speed = pos.distance_to(_last_position) / GameConst.SIM_DT
	_last_position = pos
	view.set_pose(pos, prediction.sim.yaw, _speed)
	view.apply_sim(prediction.sim)
	if prediction.sim.started == "attack":
		view.show_attack(prediction.sim)


func _on_welcomed(welcome: Dictionary) -> void:
	player_id = str(welcome.get("player_id", ""))
	prediction.sim.position = welcome.get("spawn", Vector3.ZERO)
	_last_position = prediction.sim.position
	if not _announced:
		_announced = true
		EventBus.local_player_ready.emit(player_id, view)


func _on_state(state: Dictionary) -> void:
	if player_id == "" or not state.has("ack"):
		return
	prediction.reconcile(state["ack"])
	_emit_stats(state["ack"])
	_emit_target(state["ack"])


## Stats para o HUD; nome e retrato vêm no topo da confirmação (session.ack_for).
func _emit_stats(ack: Dictionary) -> void:
	var sim: Dictionary = ack.get("sim", {})
	var stats := {
		"name": str(ack.get("name", "")),
		"portrait": str(ack.get("portrait", "")),
		"hp": sim.get("hp", GameConst.BASE_HP),
		"hp_max": GameConst.BASE_HP,
		"mana": sim.get("mana", GameConst.BASE_MANA),
		"mana_max": GameConst.BASE_MANA,
		"stamina": sim.get("stamina", GameConst.BASE_STAMINA),
		"stamina_max": GameConst.BASE_STAMINA,
	}
	if stats == _last_stats:
		return
	_last_stats = stats
	EventBus.player_stats_changed.emit(player_id, stats)


func _emit_target(ack: Dictionary) -> void:
	var target: Dictionary = ack.get("target", {})
	var target_id: String = target.get("id", "")
	if target_id != _last_target:
		_last_target = target_id
		EventBus.interact_target_changed.emit(target_id, target.get("label", ""), target.get("name", ""))
	var channel: Dictionary = ack.get("channel", {})
	var progress := float(channel.get("progress", -1.0)) if not channel.is_empty() else -1.0
	if progress != _last_progress:
		_last_progress = progress
		EventBus.interact_progress.emit(str(channel.get("target_id", "")), progress)


## Intenção que não vem da tecla (fim de conversa, pedido de interação): entra na fila de comandos.
func queue_external_intent(intent: String) -> void:
	_external.append(intent)


## Afinidade do personagem (sessão): a previsão e a apresentação leem o mesmo combo (shared/data/combos).
func _on_affinity(_character_id: String, affinity: String) -> void:
	prediction.sim.set_affinity(affinity)
	if view != null:
		view.affinity = affinity


## Troca de sala: a previsão precisa dos mesmos limites do servidor, senão o personagem fica
## preso na parede da sala anterior depois que o servidor já o levou para a nova.
func _on_room_changed(room_id: String) -> void:
	_intents.clear()
	_guard_toggle = false
	_clear_buffers()
	prediction.sim.bounds = room_bounds(room_id)
	prediction.sim.obstacles.clear()
	if room_id == Enseada.ID:
		prediction.sim.obstacles = Enseada.barreiras()
	elif room_id == GameConst.CERVO_ROOM_ID:
		prediction.sim.obstacles.assign(CervoBridge.water_obstacles())
	if camera_rig != null and view != null:
		camera_rig.set_target(view)


## Limites (xz) de cada sala, como o servidor define em session.gd, training_system.gd, temple_system.gd e cervo_system.gd.
static func room_bounds(room_id: String) -> Rect2:
	if room_id == Enseada.ID:
		return Enseada.AREA
	if room_id == GameConst.TRAINING_ROOM_ID:
		return GameConst.TRAINING_BOUNDS
	if room_id == GameConst.TEMPLE_ROOM_ID:
		return GameConst.TEMPLE_BOUNDS
	if room_id == GameConst.CERVO_ROOM_ID:
		return GameConst.CERVO_BOUNDS
	return Rect2(-GameConst.PROOF_ROOM_SIZE * 0.5, GameConst.PROOF_ROOM_SIZE)
