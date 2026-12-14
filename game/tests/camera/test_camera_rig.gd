extends TestCase
## CameraRig: seguimento, zonas, combate, movimento reduzido, tremor, quadro fixo, EventBus.

const DT := 1.0 / 60.0

var rig: CameraRig
var player: Node3D
var nodes: Array[Node] = []


func before_each() -> void:
	player = Node3D.new()
	tree.root.add_child(player)
	rig = CameraRig.new()
	rig.auto_process = false
	rig.reduce_motion = false
	rig.shake_scale = 1.0
	tree.root.add_child(rig)
	rig.set_target(player)
	nodes = [player, rig]
	rig.step(DT)


func after_each() -> void:
	for n in nodes:
		if is_instance_valid(n):
			n.free()
	nodes.clear()


func _run(seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		rig.step(DT)
		t += DT


func _zone(mode: String) -> CameraZone:
	var z := CameraZone.new()
	z.mode = mode
	tree.root.add_child(z)
	nodes.append(z)
	return z


func _pose_for(mode: String) -> Transform3D:
	return CameraMath.param_pose(mode, player.position, rig.effective_yaw())["transform"]


func test_starts_in_top_snapped() -> void:
	check_eq(rig.current_mode, "top", "modo inicial")
	var expect := _pose_for("top")
	check(rig.output_transform.origin.distance_to(expect.origin) < 0.001, "pose inicial = vista de cima")


func test_follow_smoothing_time() -> void:
	player.position = Vector3(10, 0, 0)
	var start_x := rig.output_transform.origin.x
	for i in 9:  # 0,15 s
		rig.step(DT)
	var done := (rig.output_transform.origin.x - start_x) / 10.0
	check(done > 0.4 and done < 0.75, "em 0,15 s percorreu %.2f do salto" % done)
	_run(1.0)
	check(absf(rig.output_transform.origin.x - (start_x + 10.0)) < 0.05, "assenta")


func test_room_yaw_sets_camera_side() -> void:
	rig.set_room_yaw(90.0)
	rig.set_target(player)
	rig.step(DT)
	check(rig.output_transform.origin.x > 5.0, "yaw 90: câmera no lado +X")
	var d := rig.screen_relative_direction(Vector2(0, -1))
	check_near(d.x, -1.0, 0.0001, "W aponta para longe da câmera")


func test_zone_transition_takes_1_2s_and_returns() -> void:
	var zone := _zone("scene")
	zone.notify_entered(player)
	rig.step(DT)
	check_eq(rig.current_mode, "scene", "modo lógico")
	check_near(rig.transition_duration(), 1.2, 0.0001, "duração entrada")
	_run(1.1)
	check(rig.transition_progress() < 1.0, "ainda viajando aos 1,1 s")
	_run(0.12)
	check_near(rig.transition_progress(), 1.0, 0.0001, "pronto aos 1,2 s")
	var expect := _pose_for("scene")
	check(rig.output_transform.origin.distance_to(expect.origin) < 0.05, "pose = cena")
	check_near(rig.output_fov, 50.0, 0.01, "fov cena")
	zone.notify_exited(player)
	rig.step(DT)
	check_eq(rig.current_mode, "top", "volta a top")
	check_near(rig.transition_duration(), 1.2, 0.0001, "duração saída")
	_run(1.25)
	check(rig.output_transform.origin.distance_to(_pose_for("top").origin) < 0.05, "pose = top")


func test_other_body_does_not_trigger_zone() -> void:
	var other := Node3D.new()
	tree.root.add_child(other)
	nodes.append(other)
	var zone := _zone("scene")
	zone.notify_entered(other)
	rig.step(DT)
	check_eq(rig.current_mode, "top", "outro corpo ignorado")


func test_combat_returns_to_top_in_0_4s_and_blocks_reentry() -> void:
	var zone := _zone("scene")
	zone.notify_entered(player)
	_run(1.3)
	check_eq(rig.current_mode, "scene", "em cena")
	rig.on_combat_alert(true)
	rig.step(DT)
	check_eq(rig.current_mode, "top", "alerta -> top")
	check_near(rig.transition_duration(), 0.4, 0.0001, "0,4 s")
	_run(0.36)
	check(rig.transition_progress() < 1.0, "ainda não chegou")
	_run(0.06)
	check_near(rig.transition_progress(), 1.0, 0.0001, "chegou em 0,4 s")
	check(rig.output_transform.origin.distance_to(_pose_for("top").origin) < 0.05, "pose top")
	_run(3.0)
	check_eq(rig.current_mode, "top", "segue em top durante o alerta, mesmo dentro da zona")
	rig.on_combat_alert(false)
	rig.step(DT)
	check_eq(rig.current_mode, "scene", "fim do alerta reaplica a zona")


func test_zone_entered_during_combat_is_deferred() -> void:
	rig.on_combat_alert(true)
	var zone := _zone("stroll")
	zone.notify_entered(player)
	_run(2.0)
	check_eq(rig.current_mode, "top", "sem câmera baixa em combate")
	rig.on_combat_alert(false)
	rig.step(DT)
	check_eq(rig.current_mode, "stroll", "aplica depois")


func test_damage_holds_top() -> void:
	var zone := _zone("scene")
	zone.notify_entered(player)
	_run(1.3)
	rig.on_player_damaged("p1", 10, "e1")
	rig.step(DT)
	check_eq(rig.current_mode, "top", "dano -> top")
	_run(CameraRig.DAMAGE_HOLD - 0.5)
	check(rig.is_combat_locked(), "ainda travado")
	_run(0.7)
	check(not rig.is_combat_locked(), "liberou")
	rig.step(DT)
	check_eq(rig.current_mode, "scene", "volta à zona")


func test_damage_of_other_player_ignored() -> void:
	rig.local_player_id = "p1"
	rig.on_player_damaged("p2", 10, "e1")
	check(not rig.is_combat_locked(), "dano alheio não trava")
	rig.on_player_damaged("p1", 10, "e1")
	check(rig.is_combat_locked(), "dano próprio trava")


func test_danger_warning_duration_and_clear() -> void:
	rig.on_danger_warning("w1", "rect", {}, 1.2)
	check(rig.is_combat_locked(), "perigo trava")
	_run(1.3)
	check(not rig.is_combat_locked(), "expira com a duração")
	rig.on_danger_warning("w2", "ring", {}, 0.0)
	_run(5.0)
	check(rig.is_combat_locked(), "sem duração fica até limpar")
	rig.on_danger_cleared("w2")
	check(not rig.is_combat_locked(), "limpo")


func test_danger_mid_transition_reverses_to_top() -> void:
	var zone := _zone("scene")
	zone.notify_entered(player)
	_run(0.6)  # no meio da viagem
	var mid := rig.output_transform.origin
	rig.on_danger_warning("w1", "cone", {}, 2.0)
	rig.step(DT)
	check_eq(rig.current_mode, "top", "perigo no meio -> top")
	check_near(rig.transition_duration(), 0.4, 0.0001, "0,4 s")
	check(rig.output_transform.origin.distance_to(mid) < 1.0, "parte da pose atual, sem salto")
	_run(0.45)
	check(rig.output_transform.origin.distance_to(_pose_for("top").origin) < 0.05, "chegou em top")


func test_reduce_motion_uses_short_cut() -> void:
	rig.reduce_motion = true
	var zone := _zone("scene")
	zone.notify_entered(player)
	rig.step(DT)
	check_near(rig.transition_duration(), CameraRig.CUT_BLEND, 0.0001, "fusão curta")
	_run(0.2)
	check(rig.output_transform.origin.distance_to(_pose_for("scene").origin) < 0.05, "corte concluído")


func test_shake_scaled_and_zero() -> void:
	rig.shake_scale = 0.0
	rig.add_shake(1.0)
	rig.step(DT)
	check_eq(rig.get_shake_offset(), Vector3.ZERO, "tremor zero")
	rig.shake_scale = 1.0
	rig.add_shake(1.0)
	rig.step(DT)
	var full := rig.get_shake_offset().length()
	check(full > 0.01, "tremor existe")
	_run(2.0)
	check_eq(rig.get_shake_offset(), Vector3.ZERO, "tremor decai")
	rig.shake_scale = 0.5
	rig.add_shake(1.0)
	rig.step(DT)
	check(rig.get_shake_offset().length() <= CameraRig.SHAKE_MAX_OFFSET * 0.5 * sqrt(3.0) + 0.001, "escala 0,5 limita amplitude")


func test_fixed_zone_uses_reference_and_corrects_margin() -> void:
	var ref := Camera3D.new()
	ref.fov = 40.0
	tree.root.add_child(ref)
	nodes.append(ref)
	ref.global_transform = Transform3D(Basis(Vector3.RIGHT, -deg_to_rad(25.0)), Vector3(0, 8, 20))
	var zone := _zone("fixed")
	zone.reference_camera = ref.get_path()
	zone.notify_entered(player)
	_run(1.4)
	check_eq(rig.current_mode, "fixed", "modo fixo")
	check(rig.output_transform.origin.distance_to(ref.global_transform.origin) < 0.01, "câmera fica na posição da referência")
	check_near(rig.output_fov, 40.0, 0.01, "fov da referência")
	player.position = Vector3(30, 0, 0)  # sai da margem segura
	_run(2.0)
	var n := CameraMath.project_ndc(rig.output_transform, rig.output_fov, rig.aspect, player.position + Vector3(0, CameraRig.CHEST_HEIGHT, 0))
	check(absf(n.x) <= CameraMath.SAFE_LIMIT + 0.02, "avatar volta à margem segura (x=%.3f)" % n.x)
	check(rig.output_transform.origin.distance_to(ref.global_transform.origin) > 1.0, "câmera acompanhou o necessário")


func test_fixed_screen_relative_uses_reference_yaw() -> void:
	var ref := Camera3D.new()
	tree.root.add_child(ref)
	nodes.append(ref)
	ref.global_transform = Transform3D(Basis(Vector3.UP, deg_to_rad(90.0)) * Basis(Vector3.RIGHT, -0.4), Vector3(10, 6, 0))
	var zone := _zone("fixed")
	zone.reference_camera = ref.get_path()
	zone.notify_entered(player)
	rig.step(DT)
	var d := rig.screen_relative_direction(Vector2(0, -1))
	check_near(d.x, -1.0, 0.001, "W segue a câmera do quadro")


func test_event_bus_integration() -> void:
	var bus := tree.root.get_node_or_null("EventBus")
	check(bus != null, "EventBus autoload disponível")
	if bus == null:
		return
	var seen: Array[String] = []
	var cb := func(m: String) -> void: seen.append(m)
	bus.connect("camera_mode_changed", cb)
	var zone := _zone("scene")
	zone.notify_entered(player)
	rig.step(DT)
	check(seen.has("scene"), "camera_mode_changed(scene) emitido")
	bus.emit_signal("combat_alert", true)
	rig.step(DT)
	check(seen.has("top"), "camera_mode_changed(top) após combat_alert")
	check(rig.is_combat_locked(), "travado pelo bus")
	bus.emit_signal("combat_alert", false)
	bus.disconnect("camera_mode_changed", cb)


func test_local_player_ready_sets_target() -> void:
	var bus := tree.root.get_node_or_null("EventBus")
	if bus == null:
		failures.append("sem EventBus")
		return
	var other := Node3D.new()
	tree.root.add_child(other)
	nodes.append(other)
	bus.emit_signal("local_player_ready", "p9", other)
	check(rig.target == other, "alvo trocado")
	check_eq(rig.local_player_id, "p9", "id")
