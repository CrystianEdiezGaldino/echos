extends TestCase
## Apresentação do movimento de combate: pose por código (pulo, rolamento, golpe), pausa no impacto,
## tremor suave com opção de desligar, recuo do alvo, anel de vigor e cargas, rastros e sons macios.


class FakeRig:
	extends RefCounted
	var shakes: Array[float] = []

	func add_shake(amount: float) -> void:
		shakes.append(amount)


class FakeAudio:
	extends RefCounted
	var cues: Array[String] = []

	func play_sfx(cue: String, _pos: Vector3 = Vector3.INF) -> void:
		cues.append(cue)


func _view() -> PlayerView:
	var view := PlayerView.new()
	tree.root.add_child(view)
	return view


func _rig(view: PlayerView, target: Node3D) -> Dictionary:
	var local := LocalPlayer.new()
	local.view = view
	local.player_id = "p1"
	var presenter := MovementPresenter.new()
	var rig := FakeRig.new()
	var audio := FakeAudio.new()
	presenter.camera_rig = rig
	presenter.audio = audio
	presenter.resolver = func(id: String) -> Node3D: return target if id == "alvo" else null
	tree.root.add_child(presenter)
	presenter.setup(local)
	return {"local": local, "presenter": presenter, "rig": rig, "audio": audio}


func _free(parts: Dictionary) -> void:
	(parts["presenter"] as Node).free()
	(parts["local"] as Node).free()


func test_jump_lifts_the_body_and_the_shadow_shrinks() -> void:
	var view := _view()
	var sim := CharacterSim.new()
	sim.apply_command({"intent": "jump"})
	for i in 7:
		sim.apply_command({})
	view.apply_sim(sim)
	view._process(0.0)
	check_near(view.body_transform().origin.y, PlayerView.PIVOT_HEIGHT + sim.height, 0.001, "corpo na altura do pulo")
	var shadow := view.get_node("Sombra") as Node3D
	check(shadow.scale.x < 0.9, "sombra encolhe no ar")
	check_near(shadow.position.y, PlayerView.SHADOW_LIFT, 0.001, "sombra fica no piso")
	view.free()


func test_roll_flips_and_tucks_the_body_with_glow() -> void:
	var view := _view()
	var sim := CharacterSim.new()
	sim.apply_command({"intent": "dodge", "dir": Vector2(0.0, 1.0)})
	for i in 2:
		sim.apply_command({})
	view.apply_sim(sim)
	view._process(0.0)
	check_eq(view.current_clip, "rolamento", "rolar toca o clipe rolamento (a cambalhota é do clipe)")
	var up := view.body_transform().basis.y
	check(up.normalized().y > 0.9, "corpo não gira por código por cima do clipe")
	check((view.get_node("Corpo/BrilhoEsquiva") as Node3D).visible, "brilho durante a invulnerabilidade")
	for i in 6:
		sim.apply_command({})
	view.apply_sim(sim)
	view._process(0.0)
	check(not (view.get_node("Corpo/BrilhoEsquiva") as Node3D).visible, "sem brilho depois")
	view.free()


func test_finisher_spins_the_whole_body() -> void:
	var view := _view()
	var sim := CharacterSim.new()
	for i in 3:
		sim.apply_command({"intent": "attack", "aim": Vector3(0.0, 0.0, 5.0)})
		for k in 11:
			sim.apply_command({"aim": Vector3(0.0, 0.0, 5.0)})
	sim.apply_command({"intent": "attack", "aim": Vector3(0.0, 0.0, 5.0)})
	check_eq(sim.swing_index, 0, "quarto golpe volta ao primeiro")
	var spin := CharacterSim.new()
	spin.swing_index = 2
	spin.swing_left = GameConst.BASIC_SWING_TIME * 0.5
	view.apply_sim(spin)
	view._process(0.0)
	check(absf(view.body_transform().origin.y - PlayerView.PIVOT_HEIGHT) < 0.01, "sem pulinho por código: o clipe do golpe faz o giro")
	view.free()


func test_hit_stop_freezes_the_pose() -> void:
	var view := _view()
	var sim := CharacterSim.new()
	sim.apply_command({"intent": "attack", "aim": Vector3(0.0, 0.0, 5.0)})
	view.apply_sim(sim)
	view._process(0.0)
	var before := view.body_transform()
	view.hold(GameConst.HITSTOP_TIME)
	sim.apply_command({"aim": Vector3(0.0, 0.0, 5.0)})
	sim.apply_command({"aim": Vector3(0.0, 0.0, 5.0)})
	view.apply_sim(sim)
	view._process(GameConst.HITSTOP_TIME * 0.5)
	check(view.body_transform().is_equal_approx(before), "pose parada na pausa")
	view._process(GameConst.HITSTOP_TIME)
	view._process(1.0 / 60.0)
	check(not view.body_transform().is_equal_approx(before), "volta a andar depois")
	view.free()


func test_local_hit_gives_hitstop_shake_sound_and_recoil() -> void:
	var view := _view()
	var target := Node3D.new()
	tree.root.add_child(target)
	target.global_position = Vector3(0.0, 0.0, 2.0)
	var parts := _rig(view, target)
	var presenter: MovementPresenter = parts["presenter"]
	presenter.on_motion("attack", {"index": 0})
	EventBus.combat_result.emit("hit", "alvo", "p1")
	check_near(presenter.last_hitstop, GameConst.HITSTOP_TIME, 0.0001, "pausa do golpe comum")
	check(view.is_held(), "personagem parado no impacto")
	check_eq((parts["rig"] as FakeRig).shakes, [GameConst.HIT_SHAKE] as Array[float], "tremor suave")
	check((parts["audio"] as FakeAudio).cues.has("acerto"), "som de acerto")
	check((parts["audio"] as FakeAudio).cues.has("basico-pulso"), "som do golpe")
	presenter._process(MovementPresenter.RECOIL_TIME * 0.4)
	check(not target.basis.is_equal_approx(Basis.IDENTITY), "alvo inclina para trás")
	presenter._process(MovementPresenter.RECOIL_TIME)
	check(target.basis.is_equal_approx(Basis.IDENTITY), "e volta ao lugar")
	presenter.on_motion("attack", {"index": 2})
	EventBus.combat_result.emit("hit", "alvo", "p1")
	check_near(presenter.last_hitstop, GameConst.HITSTOP_FINISH_TIME, 0.0001, "terceiro golpe pesa mais")
	check((parts["audio"] as FakeAudio).cues.has("basico-final"), "som do golpe final")
	_free(parts)
	target.free()
	view.free()


func test_hits_from_others_do_nothing() -> void:
	var view := _view()
	var parts := _rig(view, null)
	EventBus.combat_result.emit("hit", "p1", "onda")
	check_eq((parts["rig"] as FakeRig).shakes.size(), 0, "golpe no jogador não usa este tremor")
	check(not view.is_held(), "sem pausa")
	_free(parts)
	view.free()


func test_camera_shake_setting_zero_means_no_shake() -> void:
	var rig := CameraRig.new()
	rig.auto_process = false
	tree.root.add_child(rig)
	rig.shake_scale = 0.0
	rig.add_shake(GameConst.HIT_SHAKE_FINISH)
	rig._update_shake(1.0 / 60.0)
	check_eq(rig.get_shake_offset(), Vector3.ZERO, "tremor zero desliga o tremor do golpe")
	rig.free()
	var on := CameraRig.new()
	on.auto_process = false
	tree.root.add_child(on)
	on.shake_scale = 1.0
	on.add_shake(GameConst.HIT_SHAKE_FINISH)
	on._update_shake(1.0 / 60.0)
	var limit := CameraRig.SHAKE_MAX_OFFSET * GameConst.HIT_SHAKE_FINISH * GameConst.HIT_SHAKE_FINISH * sqrt(3.0)
	check(on.get_shake_offset().length() > 0.0, "com tremor ligado, a câmera mexe")
	check(on.get_shake_offset().length() <= limit, "e mexe pouco (suave, até %.3f m)" % limit)
	check(limit < CameraRig.SHAKE_MAX_OFFSET * CameraRig.DAMAGE_SHAKE * CameraRig.DAMAGE_SHAKE * sqrt(3.0),
		"menos que o tremor de dano recebido")
	on.free()


func test_vigor_ring_shows_spending_marks_low_vigor_and_hides_when_full() -> void:
	var ring := RenderVigorRing.new()
	tree.root.add_child(ring)
	check(not ring.visible, "escondido com tudo cheio")
	ring.set_values(55.0, 100.0, 2, 0.0)
	check(ring.visible, "aparece ao gastar vigor")
	check(not ring.low, "ainda dá para rolar")
	ring.set_values(20.0, 100.0, 2, 0.0)
	check(ring.low, "abaixo de um rolamento: âmbar")
	ring.set_values(100.0, 100.0, 1, 0.8)
	check(ring.visible, "carga do dash recarregando também mostra")
	ring.set_values(100.0, 100.0, 2, 0.0)
	for i in 120:
		ring.tick(1.0 / 60.0)
	check(not ring.visible, "some depois de tudo cheio")
	ring.flash_denied()
	check(ring.visible, "recusa pisca o anel")
	ring.free()


func test_denied_roll_flashes_the_ring_with_a_soft_sound() -> void:
	var view := _view()
	var parts := _rig(view, null)
	var presenter: MovementPresenter = parts["presenter"]
	presenter.on_motion("denied", {"what": "dodge:vigor"})
	check(presenter.ring.visible, "anel aparece")
	check((parts["audio"] as FakeAudio).cues.has("tecnica-negada"), "som curto de recusa")
	_free(parts)
	view.free()


func test_trails_puffs_and_arcs_fade_away() -> void:
	var fx := RenderMovementFx.new()
	tree.root.add_child(fx)
	var runner := Node3D.new()
	tree.root.add_child(runner)
	fx.start_trail(runner, RenderMovementFx.TRAIL_ROLL, GameConst.DODGE_TIME)
	for i in 9:
		runner.position.x += 0.4
		fx._process(1.0 / 30.0)
	check(fx.piece_count() >= 6, "rastro de manchas no rolamento (%d)" % fx.piece_count())
	fx.puff(Vector3.ZERO, RenderMovementFx.PUFF_LAND)
	fx.swing_arc(Vector3.ZERO, 0.0, 2)
	for i in 60:
		fx._process(1.0 / 30.0)
	check_eq(fx.piece_count(), 0, "tudo some sozinho")
	runner.free()
	fx.free()


func test_soft_sounds_are_built_and_not_silent() -> void:
	for cue in [MovementSfx.DASH, MovementSfx.JUMP, MovementSfx.LAND]:
		var stream := MovementSfx.build_stream(cue)
		check(stream.data.size() > 1000, "%s tem amostras" % cue)
		var peak := 0
		for i in range(0, stream.data.size(), 2):
			peak = maxi(peak, absi(stream.data.decode_s16(i)))
		check(peak > 1000 and peak < 30000, "%s audível e sem estourar (pico %d)" % [cue, peak])
