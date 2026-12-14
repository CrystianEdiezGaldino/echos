class_name LocalPlayer
extends Node
## Controle do jogador local. Dono: Núcleo.
## A cada passo fixo: lê WASD relativo à câmera, mira no piso e intenção; gera um comando,
## prevê o movimento e envia a janela de comandos. Ao chegar confirmação do servidor,
## reconcilia. Nunca concede dano, recurso ou objetivo: só mostra o que o servidor disse.

const DEMO_LEG_SECONDS := 2.0
const INTENT_ACTIONS := ["dodge", "interact", "echo", "ability_q", "ability_r", "ability_f", "ability_c", "awaken"]

var view: PlayerView
var player_id := ""
var camera: Camera3D                  # câmera ativa (fallback quando não há rig)
var camera_rig: CameraRig             # câmera definitiva (client/camera); tem prioridade
var demo_walk := false                # --demo-walk: anda sozinho para gravações
var demo: RefCounted                # roteiro de demonstração (DemoEchoScript ou DemoTrainingScript): só entradas
var frozen := false:
	set(value):
		if value and not frozen:
			_intents.clear()
			_dodge_buffer = 0
			_guard_toggle = false
		frozen = value
var _guard_toggle := false
var _external: Array[String] = []
const BUFFER_TICKS := 4
var _dodge_buffer := 0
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
	_net.welcomed.connect(_on_welcomed)
	_net.state_received.connect(_on_state)
	EventBus.room_changed.connect(_on_room_changed)


func _unhandled_input(event: InputEvent) -> void:
	if frozen or event.is_echo():
		return
	if event.is_action_pressed("guard") and Settings.get_value("hold_to_toggle"):
		_guard_toggle = not _guard_toggle
		return
	if event.is_pressed():
		for action in INTENT_ACTIONS:
			if event.is_action_pressed(action):
				if action == "dodge":
					_dodge_buffer = BUFFER_TICKS
				elif _intents.size() < 3 and not _intents.has(action):
					_intents.append(action)
				return
	if event.is_action_pressed("attack") and _intents.size() < 3 and not _intents.has("attack"):
		_intents.append("attack")


func _physics_process(_delta: float) -> void:
	if player_id == "":
		return
	_demo_ticks += 1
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
	prediction.make_command(dir, aim, intent)
	_net.send_commands(prediction.window())
	_update_view()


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


func _next_intent() -> String:
	if not _external.is_empty():
		return _external.pop_front()
	if frozen:
		_dodge_buffer = 0
		return ""
	if _dodge_buffer > 0:
		_dodge_buffer -= 1
		if prediction.sim.dodge_time_left <= 0.0:
			_dodge_buffer = 0
			return "dodge"
	var toggle := bool(Settings.get_value("hold_to_toggle"))
	if not toggle:
		_guard_toggle = false
	if _guard_toggle or (not toggle and Input.is_action_pressed("guard")):
		if _intents.has("interact"):
			_intents.clear()
			return "interact"
		_intents.clear()
		return "guard"
	if _intents.is_empty():
		return ""
	return _intents.pop_front()


func _update_view() -> void:
	var pos := prediction.sim.position
	_speed = pos.distance_to(_last_position) / GameConst.SIM_DT
	_last_position = pos
	view.set_pose(pos, prediction.sim.yaw, _speed)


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


## Troca de sala: a previsão precisa dos mesmos limites do servidor, senão o personagem fica
## preso na parede da sala anterior depois que o servidor já o levou para a nova.
func _on_room_changed(room_id: String) -> void:
	_intents.clear()
	_guard_toggle = false
	_dodge_buffer = 0
	prediction.sim.bounds = room_bounds(room_id)
	if camera_rig != null and view != null:
		camera_rig.set_target(view)


## Limites (xz) de cada sala, como o servidor define em session.gd, training_system.gd, temple_system.gd e cervo_system.gd.
static func room_bounds(room_id: String) -> Rect2:
	if room_id == GameConst.TRAINING_ROOM_ID:
		return GameConst.TRAINING_BOUNDS
	if room_id == GameConst.TEMPLE_ROOM_ID:
		return GameConst.TEMPLE_BOUNDS
	if room_id == GameConst.CERVO_ROOM_ID:
		return GameConst.CERVO_BOUNDS
	return Rect2(-GameConst.PROOF_ROOM_SIZE * 0.5, GameConst.PROOF_ROOM_SIZE)
