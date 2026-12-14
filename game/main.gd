extends Node3D
## Ponto de entrada do jogo. Modos por argumento depois de "--":
##   -- --server                       dedicado, sem janela (rodar com --headless)
##   -- --client --host=127.0.0.1      cliente para um servidor existente
##   (sem modo)                        solo: servidor e cliente no mesmo processo, pelo mesmo caminho de rede
## Opções: --port=24680 --name=Jogador --lag=100 (ms por sentido) --loss=0.02 (perda não confiável)
##         --capture=caminho.png (salva uma captura após alguns segundos e sai)
##         --demo-walk (o personagem anda sozinho em quadrado, para gravações do histórico)
##         --demo-echo (placa, 4 s parado, V, corrida até a grade: gravação do histórico)

const ROOM_SCENE := "res://world/rooms/proof_room.tscn"
const ARI_SCENE := "res://art/models/ari/Ari.glb"
const LOCAL_HOST := "127.0.0.1"
const DEFAULT_NAME := "Jogador"
const CAPTURE_AFTER_SECONDS := 3.0

var _server: NetServer
var _client: NetClient
var _local: LocalPlayer
var _remote: RemotePlayers
var _rig: CameraRig
var _camera: Camera3D
var _bridge: NetEventBridge
var _presenter: ProofRoomPresenter
var _hud: UiHud
var _echo_fx: RenderEchoFx
var _capture_path := ""
var _elapsed := 0.0
var _demo_walk := false
var _demo_echo := false


func _ready() -> void:
	InputSetup.ensure_actions()
	var opts := parse_options(OS.get_cmdline_user_args())
	_capture_path = opts["capture"]
	_demo_walk = opts["demo_walk"]
	_demo_echo = opts["demo_echo"]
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
		"demo_walk": false,
		"demo_echo": false,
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
		elif arg == "--demo-walk":
			opts["demo_walk"] = true
		elif arg == "--demo-echo":
			opts["demo_echo"] = true
	return opts


func _start_server(port: int, bind_address: String) -> void:
	_server = NetServer.new()
	add_child(_server)
	var err := _server.start(port, bind_address, 1)
	if err != OK:
		push_error("Servidor não iniciou na porta %d" % port)
		return
	MatchAssembler.install_proof_room(_server.session)
	print("Servidor ouvindo em %s:%d (versão %s)" % [bind_address, _server.bound_port, GameConst.PROTOCOL_VERSION])


func _build_world() -> void:
	var room := (load(ROOM_SCENE) as PackedScene).instantiate() as Node3D
	add_child(room)
	var floor_mesh := room.get_node_or_null("Floor") as MeshInstance3D
	if floor_mesh != null:
		floor_mesh.material_override = RenderMaterials.load_material(RenderMaterials.HARBOR_FLOOR)
	_presenter = ProofRoomPresenter.new()
	room.add_child(_presenter)
	_presenter.build(room)
	add_child(RenderWatercolorPost.new())
	var signals := RenderSignalFx.new()
	add_child(signals)
	signals.register_plate(GameConst.PROOF_PLATE_ID, _presenter.plate_position())
	_echo_fx = RenderEchoFx.new()
	_echo_fx.ghost_scene = load(ARI_SCENE) as PackedScene
	add_child(_echo_fx)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55.0, 30.0, 0.0)
	add_child(sun)
	_rig = CameraRig.new()
	add_child(_rig)
	_camera = _rig.camera
	_local = LocalPlayer.new()
	_local.camera_rig = _rig
	_local.demo_walk = _demo_walk
	if _demo_echo:
		_local.demo = DemoEchoScript.new(_presenter.plate_position(), _presenter.gate_position())
	add_child(_local)
	_remote = RemotePlayers.new()
	add_child(_remote)
	_hud = attach_hud(self, _camera)


## Monta o HUD num CanvasLayer próprio sob `parent` e liga a animação de interface (UiMotionBinder).
static func attach_hud(parent: Node, camera: Camera3D) -> UiHud:
	var layer := CanvasLayer.new()
	parent.add_child(layer)
	var hud := UiHud.new()
	layer.add_child(hud)
	hud.set_camera(camera)
	hud.add_child(UiMotionBinder.new())
	return hud


func _start_client(host: String, opts: Dictionary) -> void:
	_client = NetClient.new()
	add_child(_client)
	_client.configure_impairment(float(opts["lag"]), float(opts["loss"]))
	_client.welcomed.connect(_on_welcomed)
	_client.rejected.connect(_on_rejected)
	_client.state_received.connect(_remote.on_state)
	_bridge = NetEventBridge.new()
	add_child(_bridge)
	_bridge.setup(_client)
	_local.setup(_client, self, _camera)
	var err := _client.connect_to(host, int(opts["port"]), str(opts["name"]))
	if err != OK:
		push_error("Cliente não conectou a %s:%d" % [host, int(opts["port"])])


func _on_welcomed(welcome: Dictionary) -> void:
	_bridge.set_local_id(str(welcome.get("player_id", "")))
	_echo_fx.local_player_id = str(welcome.get("player_id", ""))
	_remote.setup(str(welcome.get("player_id", "")))
	print("Entrou na partida %s como %s (sala %s)" % [welcome.get("match_id", ""), welcome.get("player_id", ""), welcome.get("room_id", "")])


func _on_rejected(reason: String) -> void:
	push_error("Entrada recusada: %s" % reason)


func _save_capture() -> void:
	var image := get_viewport().get_texture().get_image()
	var err := image.save_png(_capture_path)
	if err != OK:
		push_error("Captura não salva em %s (%d)" % [_capture_path, err])
	print("Captura salva em %s" % _capture_path)
	get_tree().quit()
