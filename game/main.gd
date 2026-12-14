extends Node3D
## Ponto de entrada do jogo. Modos por argumento depois de "--":
##   -- --server                       dedicado, sem janela (rodar com --headless)
##   -- --client --host=127.0.0.1      cliente para um servidor existente
##   (sem modo)                        solo: servidor e cliente no mesmo processo, pelo mesmo caminho de rede
## Opções: --port=24680 --name=Jogador --lag=100 (ms por sentido) --loss=0.02 (perda não confiável)
##         --capture=caminho.png (salva uma captura após alguns segundos e sai)
##         --demo-walk (o personagem anda sozinho em quadrado, para gravações do histórico)
##         --demo-echo (placa, 4 s parado, V, corrida até a grade: gravação do histórico)
##         --demo-templo (Iara, Iniciar expedição, M02 curto, três altares e sino trancado)
##         --personagem=aria|bram|iris (solo: troca o primeiro retrato pelo personagem escolhido)

const ROOM_SCENE := "res://world/rooms/proof_room.tscn"
const ARI_SCENE := "res://art/models/ari/Ari.glb"
const LOCAL_HOST := "127.0.0.1"
const SOLO_FREE_PORT := 0          # solo sem --port: o sistema escolhe uma porta livre
const DEFAULT_NAME := "Jogador"
const CAPTURE_AFTER_SECONDS := 3.0
const CLOCK_LAYER := 6   # CanvasLayer do relógio do eclipse (acima do HUD)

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
var _chapter: Dictionary = {}
var _dialogue: DialogueController
var _vfx: RenderVfx
var _arena_visual: CervoPresenter
var _training: TrainingPresenter
var _temple: TemplePresenter
var _demo_training := false
var _demo_temple := false
var _reconnect_demo := false
var _demo_dropped := false
var _drop_in := 0.0
var _reconnect_in := 0.0
const DEMO_DROP_AFTER := 3.0
const RECONNECT_DELAY := 1.5
var _capture_path := ""
var _elapsed := 0.0
var _demo_walk := false
var _demo_echo := false


func _ready() -> void:
	InputSetup.ensure_actions()
	var opts := parse_options(OS.get_cmdline_user_args())
	CharacterAffinity.solo_character = str(opts["character"]) if opts["mode"] == "solo" else ""
	_capture_path = opts["capture"]
	_demo_walk = opts["demo_walk"]
	_demo_echo = opts["demo_echo"]
	_demo_training = opts["demo_training"]
	_demo_temple = opts["demo_temple"]
	if opts["mode"] == "server":
		_start_server(opts["port"], "*")
		if _server == null:
			get_tree().quit(1)
		return
	var host: String = opts["host"] if opts["mode"] == "client" else LOCAL_HOST
	if opts["mode"] == "solo":
		# Solo: porta livre do sistema, salvo --port explícito. Assim outra janela ou frente na porta padrão
		# não vira o servidor desta partida (o cliente entraria num servidor sem o roteiro montado).
		_start_server(_solo_port(opts), LOCAL_HOST)
		if _server == null:
			get_tree().quit(1)
			return
		opts["port"] = _server.bound_port
	_build_world()
	_start_client(host, opts)


## Porta do servidor solo: a pedida com --port, ou 0 (porta livre escolhida pelo sistema).
static func _solo_port(opts: Dictionary) -> int:
	return int(opts["port"]) if bool(opts["port_given"]) else SOLO_FREE_PORT


func _process(delta: float) -> void:
	_elapsed += delta
	_tick_reconnect(delta)
	if _capture_path != "" and _elapsed >= CAPTURE_AFTER_SECONDS:
		_save_capture()


## Lê os argumentos do usuário. Sem modo explícito, vale o solo.
static func parse_options(args: PackedStringArray) -> Dictionary:
	var opts := {
		"mode": "solo",
		"host": LOCAL_HOST,
		"port": GameConst.DEFAULT_PORT,
		"port_given": false,
		"name": DEFAULT_NAME,
		"lag": 0.0,
		"loss": 0.0,
		"capture": "",
		"demo_walk": false,
		"demo_echo": false,
		"demo_training": false,
		"demo_temple": false,
		"reconnect": false,
		"character": "",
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
			opts["port_given"] = true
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
		elif arg == "--reconnect":
			opts["reconnect"] = true
		elif arg == "--demo-training":
			opts["demo_training"] = true
		elif arg == "--demo-templo":
			opts["demo_temple"] = true
		elif arg == "--demo-echo":
			opts["demo_echo"] = true
		elif arg.begins_with("--personagem="):
			opts["character"] = arg.substr(13)
	return opts


## Relógio calmo da Acessibilidade (Configurações): define antes de a partida abrir.
static func calm_clock_from_settings() -> bool:
	return bool(Settings.get_value(GameConst.SETTING_CALM_CLOCK))


## Sobe o servidor. Sem sucesso, _server fica null (quem chama decide: solo e --server encerram).
func _start_server(port: int, bind_address: String) -> void:
	var server := NetServer.new()
	add_child(server)
	var err := server.start(port, bind_address, 1)
	if err != OK:
		push_error("Servidor não iniciou na porta %d" % port)
		server.queue_free()
		return
	_server = server
	var proof := MatchAssembler.install_proof_room(_server.session)
	TempleSystem.calm_clock = calm_clock_from_settings()
	StoryCues.prologue_on_join = scene_file_path == "res://main.tscn"
	StoryCues.linked = StoryCues.prologue_on_join
	if _capture_path != "" and "--vista-porto" in OS.get_cmdline_user_args():
		StoryCues.prologue_on_join = false
	CervoSystem.island_gate = StoryCues.linked
	_chapter = MatchAssembler.install_chapter(_server.session, null, proof)
	print("Servidor ouvindo em %s:%d (versão %s)" % [bind_address, _server.bound_port, GameConst.PROTOCOL_VERSION])


func _build_world() -> void:
	var room := (load(ROOM_SCENE) as PackedScene).instantiate() as Node3D
	add_child(room)
	var floor_mesh := room.get_node_or_null("Floor") as MeshInstance3D
	if floor_mesh != null:
		floor_mesh.material_override = RenderMaterials.load_material(RenderMaterials.HARBOR_FLOOR)
	_vfx = RenderVfx.new()
	_presenter = ProofRoomPresenter.new()
	_presenter.vfx = _vfx
	room.add_child(_presenter)
	_presenter.build(room)
	add_child(RenderWatercolorPost.new())
	var signals := RenderSignalFx.new()
	add_child(signals)
	signals.register_plate(GameConst.PROOF_PLATE_ID, _presenter.plate_position())
	_echo_fx = RenderEchoFx.new()
	_echo_fx.ghost_scene = load(ARI_SCENE) as PackedScene
	add_child(_echo_fx)
	add_child(_vfx)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55.0, 30.0, 0.0)
	add_child(sun)
	_rig = CameraRig.new()
	add_child(_rig)
	_camera = _rig.camera
	if scene_file_path == "res://main.tscn":
		var porto := preload("res://world/ilhas/porto_vivo.gd").new()
		room.add_child(porto)
		porto.montar(room, _rig, sun)
	_local = LocalPlayer.new()
	_local.camera_rig = _rig
	_local.demo_walk = _demo_walk
	if _demo_echo:
		_local.demo = DemoEchoScript.new(_presenter.plate_position(), _presenter.gate_position())
	add_child(_local)
	_remote = RemotePlayers.new()
	add_child(_remote)
	_hud = attach_hud(self, _camera)
	_build_chapter_presentation()
	_build_feedback()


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
	_client.disconnected.connect(_on_disconnected)
	_reconnect_demo = bool(opts["reconnect"])
	_local.setup(_client, self, _camera)
	var err := _client.connect_to(host, int(opts["port"]), str(opts["name"]))
	if err != OK:
		push_error("Cliente não conectou a %s:%d" % [host, int(opts["port"])])


func _on_welcomed(welcome: Dictionary) -> void:
	_bridge.set_local_id(str(welcome.get("player_id", "")))
	_echo_fx.local_player_id = str(welcome.get("player_id", ""))
	_remote.setup(str(welcome.get("player_id", "")))
	if bool(welcome.get("resumed",false)):
		EventBus.room_changed.emit(str(welcome.get("room_id",GameConst.PROOF_ROOM_ID)))
	print("Entrou na partida %s como %s (sala %s)" % [welcome.get("match_id", ""), welcome.get("player_id", ""), welcome.get("room_id", "")])
	if _reconnect_demo and not _demo_dropped:
		_drop_in = DEMO_DROP_AFTER


func _on_rejected(reason: String) -> void:
	push_error("Entrada recusada: %s" % reason)


func _save_capture() -> void:
	var image := get_viewport().get_texture().get_image()
	var err := image.save_png(_capture_path)
	if err != OK:
		push_error("Captura não salva em %s (%d)" % [_capture_path, err])
	print("Captura salva em %s" % _capture_path)
	get_tree().quit()


## Apresentação da partida: sala de treino, Iara com a conversa, fantasma do eco com o clipe Run,
## caixa de diálogo e o roteiro de demonstração (--demo-training). Só liga nós; nenhuma regra aqui.
func _build_chapter_presentation() -> void:
	var training := TrainingPresenter.new()
	training.vfx = _vfx
	_training = training
	add_child(training)
	_dialogue = DialogueController.new()
	_dialogue.local = _local
	add_child(_dialogue)
	var dialogue_layer := CanvasLayer.new()
	add_child(dialogue_layer)
	var dialogue_box := DialogueBox.new()
	dialogue_layer.add_child(dialogue_box)
	var ghost := EchoGhostAnimator.new()
	add_child(ghost)
	ghost.setup(_echo_fx)
	var temple := TemplePresenter.new()
	temple.vfx = _vfx
	_temple = temple
	add_child(temple)
	var arena := CervoPresenter.new()
	_arena_visual = arena
	add_child(arena)
	if scene_file_path == "res://main.tscn":
		var enseada := preload("res://world/ilhas/enseada_viva.gd").new()
		add_child(enseada)
		var salas := {enseada.Dados.ID:enseada,GameConst.PROOF_ROOM_ID: _presenter.get_parent(), GameConst.TRAINING_ROOM_ID: training,
			GameConst.TEMPLE_ROOM_ID: temple, GameConst.CERVO_ROOM_ID: arena}
		var mostrar := func(id: String) -> void:
			if salas.has(id):
				for sala_id in salas:
					salas[sala_id].visible = id == sala_id
		EventBus.room_changed.connect(mostrar)
		mostrar.call(GameConst.PROOF_ROOM_ID)
		training.get_child(0).material_override = RenderMaterials.load_material(RenderMaterials.HARBOR_PIER)
		temple.get_child(0).material_override = RenderMaterials.load_material(RenderMaterials.TEMPLE_FLOOR)
		arena.get_child(0).material_override = RenderMaterials.load_material(RenderMaterials.HARBOR_GRASS)
		for grupo in salas:
			if grupo == enseada.Dados.ID:
				continue
			var costa := preload("res://world/ilhas/costas.gd").new()
			salas[grupo].add_child(costa)
			match grupo:
				GameConst.PROOF_ROOM_ID: costa.porto()
				GameConst.TRAINING_ROOM_ID: costa.treino()
				GameConst.TEMPLE_ROOM_ID: costa.templo()
				GameConst.CERVO_ROOM_ID: costa.clareira(arena)
		var guia := preload("res://client/player/guia_passagens.gd").new()
		guia.jogador = _local
		guia.prova = _presenter
		add_child(guia)
		arena.use_model(load(CervoModelView.MODEL_PATH) as PackedScene)
		arena.montar_mare()
	add_child(RewardSummaryBridge.new())
	# --- Integração do Ato I: relógio do eclipse, ordem dos capítulos e céu (estados do eclipse) ---
	add_child(Ato1StoryDirector.new())
	var clock_layer := CanvasLayer.new()
	clock_layer.layer = CLOCK_LAYER
	add_child(clock_layer)
	clock_layer.add_child(ExpeditionClock.new())
	add_child(CeuCiclo.new())
	var affinity := AffinityPresenter.new()
	affinity.hud = _hud
	add_child(affinity)
	if _demo_training:
		_local.demo = DemoTrainingScript.new(_dialogue, _local, _presenter.plate_position(), _presenter.gate_position())
	if _demo_temple:
		_local.demo = DemoTempleScript.new(_dialogue, _local, _presenter.plate_position(), _presenter.gate_position())


## Queda de rede e volta (reconnect). Sem R, o cliente tenta sozinho depois de RECONNECT_DELAY.
## --reconnect: o cliente cai de propósito uma vez (demonstração e teste de reentrada com eco).
func _on_disconnected() -> void:
	EventBus.subtitle.emit("Conexão caiu. Reconectando...", Vector3.ZERO, RECONNECT_DELAY)
	_reconnect_in = RECONNECT_DELAY


func _tick_reconnect(delta: float) -> void:
	if _client == null:
		return
	if _drop_in > 0.0:
		_drop_in -= delta
		if _drop_in <= 0.0:
			_demo_dropped = true
			_client.drop_connection()
			_on_disconnected()
	if _reconnect_in > 0.0:
		_reconnect_in -= delta
		if _reconnect_in <= 0.0:
			_reconnect_in = 0.0
			_try_reconnect()


func _try_reconnect() -> void:
	var err := _client.reconnect()
	if err != OK:
		EventBus.subtitle.emit("Não foi possível reconectar. Pressione R para tentar de novo.", Vector3.ZERO, 4.0)


func _unhandled_input(event: InputEvent) -> void:
	if _client != null and not _client.connected and event is InputEventKey and event.pressed \
			and event.keycode == KEY_R:
		_try_reconnect()



## Liga a apresentação de técnicas e estados (FeedbackRouter) e a troca de música (MusicCues).
## Só liga nós e sinais; nenhuma regra de combate ou de missão mora aqui.
func _build_feedback() -> void:
	var feedback := FeedbackRouter.new()
	feedback.audio = AudioDirector
	feedback.vfx = _vfx
	feedback.resolver = Callable(self, "_node_for_id")
	add_child(feedback)
	var music := MusicCues.new()
	add_child(music)
	music.set_area("entrada")
	EventBus.room_changed.connect(func(room_id: String) -> void:
		music.set_area("port" if room_id in [GameConst.TRAINING_ROOM_ID,preload("res://shared/enseada.gd").ID] else "entrada"))


## Nó 3D de um id que os sinais citam: o boneco de treino ou o próprio jogador. Outros: null.
func _node_for_id(id: String) -> Node3D:
	if id == AiCervoDaMare.BOSS_ID and is_instance_valid(_arena_visual):
		return _arena_visual.corpo()
	if id == TrainingPresenter.TRAINING_DUMMY_ID and _training != null:
		return _training.dummy_node()
	if _local != null and id == _local.player_id:
		return _local.view
	return null
