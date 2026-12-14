extends TestCase
## Ligações de apresentação: técnica do servidor até o cliente (rede real), roteador de som e efeito
## (dublês), troca de música pela situação e âncoras do RenderVfx na sala de prova e no treino.

const CONNECT_SECONDS := 5.0
const TIMEOUT_SECONDS := 20.0
const FACING_MINUS_X := -PI * 0.5
const NEAR_DUMMY := Vector3(27.6, 0.0, 0.0)


class FakeAudio extends RefCounted:
	var calls: Array[String] = []

	func play_ability(ability_id: String, phase: String) -> void:
		calls.append("%s:%s" % [ability_id, phase])


class FakeVfx extends RefCounted:
	var abilities: Array[String] = []
	var plays: Array[String] = []
	var attached: Array[String] = []
	var stopped: Array[int] = []
	var next_handle := 7

	func play_ability(ability_id: String, phase: String, _origin: Vector3, _direction: Vector3) -> int:
		abilities.append("%s:%s" % [ability_id, phase])
		return 1

	func play(nome: String, _pos: Vector3, _dir: Vector3 = Vector3.RIGHT, _opcoes: Dictionary = {}) -> int:
		plays.append(nome)
		return 1

	func attach(nome: String, _alvo: Node3D, _opcoes: Dictionary = {}) -> int:
		attached.append(nome)
		next_handle += 1
		return next_handle

	func stop(handle: int) -> void:
		stopped.append(handle)


func test_ability_from_server_reaches_client_bus_through_network() -> void:
	var rig := RoomRig.new()
	check_eq(rig.open(tree, 51), OK, "servidor de teste abre em porta livre")
	var ari := rig.add_client("Ari")
	check(await rig.wait_all_ready(CONNECT_SECONDS), "entrada na partida")
	var bridge := NetEventBridge.new()
	tree.root.add_child(bridge)
	bridge.setup(ari.net)
	bridge.set_local_id(ari.player_id())
	var seen := {"used": [], "impact": []}
	var on_used := func(_caster: String, ability_id: String, _o: Vector3, _d: Vector3) -> void:
		seen["used"].append(ability_id)
	var on_impact := func(ability_id: String, _p: Vector3, _d: Vector3) -> void:
		seen["impact"].append(ability_id)
	EventBus.ability_used.connect(on_used)
	EventBus.ability_impact.connect(on_impact)
	var pid := ari.player_id()
	rig.server.session.move_player_to_room(pid, GameConst.TRAINING_ROOM_ID, GameConst.TRAINING_SPAWN)
	var training: TrainingSystem = rig.chapter["training"]
	var s := {"placed": false, "cast": false}
	var drive := func(_step: int) -> bool:
		if not s["placed"] and training.is_member(pid):
			rig.server.session.reposition_player(pid, NEAR_DUMMY, FACING_MINUS_X)
			s["placed"] = true
		if s["placed"] and not s["cast"]:
			ari.queue_intent("ability_q")  # Aria (Vendaval): Q = vendaval_lamina, pela afinidade do treino
			s["cast"] = true
		return (seen["used"] as Array).has("vendaval_lamina") and (seen["impact"] as Array).has("vendaval_lamina")
	await rig.run(TIMEOUT_SECONDS, drive)
	check((seen["used"] as Array).has("vendaval_lamina"), "técnica Q chega ao cliente como ability_used")
	check((seen["impact"] as Array).has("vendaval_lamina"), "impacto da técnica chega ao cliente")
	EventBus.ability_used.disconnect(on_used)
	EventBus.ability_impact.disconnect(on_impact)
	bridge.queue_free()
	rig.close()


func test_router_sends_launch_and_impact_to_audio_and_vfx() -> void:
	var audio := FakeAudio.new()
	var vfx := FakeVfx.new()
	var router := FeedbackRouter.new()
	router.audio = audio
	router.vfx = vfx
	tree.root.add_child(router)
	EventBus.ability_used.emit("ari", "mare_arco", Vector3(1, 0, 0), Vector3(0, 0, -1))
	EventBus.ability_impact.emit("mare_arco", Vector3(3, 0, 0), Vector3(0, 0, -1))
	check_eq(audio.calls, ["mare_arco:lancar", "mare_arco:impacto"], "áudio recebe lançar e impacto")
	check_eq(vfx.abilities, ["mare_arco:lancar", "mare_arco:impacto"], "efeito recebe lançar e impacto")
	router.queue_free()


func test_router_attaches_status_and_marks_guard_on_target() -> void:
	var vfx := FakeVfx.new()
	var router := FeedbackRouter.new()
	router.vfx = vfx
	var dummy := Node3D.new()
	tree.root.add_child(dummy)
	router.resolver = func(id: String) -> Node3D: return dummy if id == "dummy_1" else null
	tree.root.add_child(router)
	EventBus.combat_status.emit("dummy_1", "wet", 3.0)
	EventBus.combat_status.emit("dummy_1", "wet", 3.0)
	check_eq(vfx.attached, ["estado-molhado", "estado-molhado"], "status molhado vira laço no alvo")
	check_eq(vfx.stopped.size(), 1, "reaplicar o mesmo status troca o laço anterior")
	EventBus.combat_result.emit("guarded", "dummy_1", "ari")
	check_eq(vfx.plays, ["escudo"], "bloqueio mostra o escudo no alvo")
	EventBus.combat_status.emit("nowhere", "wet", 3.0)
	check_eq(vfx.attached.size(), 2, "alvo sem nó não recebe efeito")
	router.queue_free()
	dummy.queue_free()


func test_status_effects_use_new_flipbooks_and_stop_after_duration() -> void:
	var vfx := FakeVfx.new()
	var router := FeedbackRouter.new()
	router.vfx = vfx
	var dummy := Node3D.new()
	tree.root.add_child(dummy)
	router.resolver = func(id: String) -> Node3D: return dummy if id == "dummy_1" else null
	tree.root.add_child(router)
	EventBus.combat_status.emit("dummy_1", "empower", 1.0)
	EventBus.combat_status.emit("dummy_1", "mark", 2.0)
	check_eq(vfx.attached, ["estado-fortalecido", "estado-marcado"], "empower e mark ganham seus flipbooks")
	router._process(0.5)
	check_eq(vfx.stopped.size(), 0, "status ainda dentro da duração segue ativo")
	router._process(0.6)
	check_eq(vfx.stopped.size(), 1, "fortalecido para ao acabar a duração do servidor (1 s)")
	router._process(1.0)
	check_eq(vfx.stopped.size(), 2, "marcado para ao acabar a sua duração (2 s)")
	router._process(5.0)
	check_eq(vfx.stopped.size(), 2, "nada é parado duas vezes")
	EventBus.combat_status.emit("dummy_1", "wet", 3.0)
	check_eq(vfx.attached.back(), "estado-molhado", "molhado também ganha laço")
	router._process(3.5)
	check_eq(vfx.stopped.size(), 3, "molhado para depois da duração, e não fica em laço")
	router.queue_free()
	dummy.queue_free()


func test_music_follows_danger_and_local_combat() -> void:
	var requests: Array[String] = []
	var on_request := func(area: String, intensity: String) -> void:
		requests.append("%s:%s" % [area, intensity])
	EventBus.music_state_requested.connect(on_request)
	var music := MusicCues.new()
	tree.root.add_child(music)
	music.set_area("port")
	EventBus.danger_warning.emit("w1", "cone", {}, 1.0)
	EventBus.danger_cleared.emit("w1")
	var me := Node3D.new()
	tree.root.add_child(me)
	EventBus.local_player_ready.emit("ari", me)
	EventBus.ability_used.emit("ari", "mare_arco", Vector3.ZERO, Vector3.RIGHT)
	EventBus.ability_used.emit("bia", "mare_arco", Vector3.ZERO, Vector3.RIGHT)
	check_eq(requests, ["port:explore", "port:alert", "port:explore", "port:combat"],
		"música: explorar, alerta com perigo, volta a explorar e combate com técnica do jogador local")
	EventBus.music_state_requested.disconnect(on_request)
	music.queue_free()
	me.queue_free()


func test_vfx_anchors_for_plate_gate_and_training_dummy() -> void:
	var vfx := RenderVfx.new()
	vfx.bus = null
	tree.root.add_child(vfx)
	var room := (load("res://world/rooms/proof_room.tscn") as PackedScene).instantiate() as Node3D
	tree.root.add_child(room)
	var presenter := ProofRoomPresenter.new()
	presenter.vfx = vfx
	room.add_child(presenter)
	presenter.build(room)
	check(vfx._anchors.has(GameConst.PROOF_PLATE_ID), "placa tem âncora para os efeitos")
	check(vfx._anchors.has(GameConst.PROOF_GATE_ID), "grade tem âncora para os efeitos")
	var training := TrainingPresenter.new()
	training.vfx = vfx
	tree.root.add_child(training)
	check(vfx._anchors.has(TrainingPresenter.TRAINING_DUMMY_ID), "boneco de treino tem âncora")
	room.queue_free()
	training.queue_free()
	vfx.queue_free()
