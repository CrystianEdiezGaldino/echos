extends Node3D
## Ponto de entrada do jogo. Modos por argumento depois de "--":
##   -- --server                       dedicado, sem janela (rodar com --headless)
##   -- --client --host=127.0.0.1      cliente para um servidor existente
##   (sem modo)                        solo: servidor e cliente no mesmo processo, pelo mesmo caminho de rede
## Opções: --port=24680 --name=Jogador --lag=100 (ms por sentido) --loss=0.02 (perda não confiável)
##         --capture=caminho.png (salva uma captura após alguns segundos e sai)

const ROOM_SCENE := "res://world/rooms/proof_room.tscn"
const LOCAL_HOST := "127.0.0.1"
const DEFAULT_NAME := "Jogador"
const CAPTURE_AFTER_SECONDS := 3.0
# TROCA: a câmera definitiva vem de client/camera/. Até lá, esta vista de cima é provisória.
const PROVISIONAL_CAMERA_NAME := "CameraProvisoria"

var _server: NetServer
var _client: NetClient
var _local: LocalPlayer
var _remote: RemotePlayers
var _camera: Camera3D
var _capture_path := ""
var _elapsed := 0.0


func _ready() -> void:
	InputSetup.ensure_actions()
	var opts := parse_options(OS.get_cmdline_user_args())
	_capture_path = opts["capture"]
	if opts["mode"] == "server":
		_start_server(opts["port"], "*")
		return
	var host: String = opts["host"] if opts["mode"] == "client" else LOCAL_HOST
	if opts["mode"] == "solo":
		_start_server(opts["port"], LOCAL_HOST)
	_build_world()
	_start_client(host, opts)


func _process(delta: float) -> void:
	_elapsed += delta
	if _local != null and _local.view != null and _camera != null:
		_place_camera(_local.view.global_position)
	if _capture_path != "" and _elapsed >= CAPTURE_AFTER_SECONDS:
		_save_capture()


## Lê os argumentos do usuário. Sem modo explícito, vale o solo.
static func parse_options(args: PackedStringArray) -> Dictionary:
	var opts := {
		"mode": "solo",
		"host": LOCAL_HOST,
		"port": GameConst.DEFAULT_PORT,
		"name": DEFAULT_NAME,
		"lag": 0.0,
		"loss": 0.0,
		"capture": "",
	}
	for arg in args:
		if arg == "--server":
			opts["mode"] = "server"
		elif arg == "--client":
			opts["mode"] = "client"
		elif arg.begins_with("--host="):
			opts["host"] = arg.substr(7)
		elif arg.begins_with("--port="):
			opts["port"] = int(arg.substr(7))
		elif arg.begins_with("--name="):
			opts["name"] = arg.substr(7)
		elif arg.begins_with("--lag="):
			opts["lag"] = float(arg.substr(6))
		elif arg.begins_with("--loss="):
			opts["loss"] = float(arg.substr(7))
		elif arg.begins_with("--capture="):
			opts["capture"] = arg.substr(10)
	return opts


func _start_server(port: int, bind_address: String) -> void:
	_server = NetServer.new()
	add_child(_server)
	var err := _server.start(port, bind_address, 1)
	if err != OK:
		push_error("Servidor não iniciou na porta %d" % port)
		return
	print("Servidor ouvindo em %s:%d (versão %s)" % [bind_address, port, GameConst.PROTOCOL_VERSION])


func _build_world() -> void:
	var room := (load(ROOM_SCENE) as PackedScene).instantiate()
	add_child(room)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55.0, 30.0, 0.0)
	add_child(sun)
	_camera = Camera3D.new()
	_camera.name = PROVISIONAL_CAMERA_NAME
	add_child(_camera)
	_camera.current = true
	_place_camera(Vector3.ZERO)
	_local = LocalPlayer.new()
	add_child(_local)
	_remote = RemotePlayers.new()
	add_child(_remote)


func _start_client(host: String, opts: Dictionary) -> void:
	_client = NetClient.new()
	add_child(_client)
	_client.configure_impairment(float(opts["lag"]), float(opts["loss"]))
	_client.welcomed.connect(_on_welcomed)
	_client.rejected.connect(_on_rejected)
	_client.state_received.connect(_remote.on_state)
	_client.event_received.connect(_on_event)
	_local.setup(_client, self, _camera)
	var err := _client.connect_to(host, int(opts["port"]), str(opts["name"]))
	if err != OK:
		push_error("Cliente não conectou a %s:%d" % [host, int(opts["port"])])


func _on_welcomed(welcome: Dictionary) -> void:
	_remote.setup(str(welcome.get("player_id", "")))
	print("Entrou na partida %s como %s (sala %s)" % [welcome.get("match_id", ""), welcome.get("player_id", ""), welcome.get("room_id", "")])


func _on_rejected(reason: String) -> void:
	push_error("Entrada recusada: %s" % reason)


func _on_event(kind: String, data: Dictionary) -> void:
	if kind == "room_changed":
		EventBus.room_changed.emit(str(data.get("room_id", "")))


## Vista de cima provisória: inclinação e distância de GameConst, centrada no alvo.
func _place_camera(target: Vector3) -> void:
	var pitch := deg_to_rad(GameConst.TOP_CAMERA_PITCH_DEG)
	var offset := Vector3(0.0, sin(pitch), cos(pitch)) * GameConst.TOP_CAMERA_DISTANCE
	_camera.global_position = target + offset
	_camera.look_at(target, Vector3.UP)


func _save_capture() -> void:
	var image := get_viewport().get_texture().get_image()
	var err := image.save_png(_capture_path)
	if err != OK:
		push_error("Captura não salva em %s (%d)" % [_capture_path, err])
	print("Captura salva em %s" % _capture_path)
	get_tree().quit()
