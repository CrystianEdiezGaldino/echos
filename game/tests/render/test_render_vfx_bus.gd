extends TestCase
## RenderVfx: os sinais do EventBus disparam os efeitos certos, API de técnicas, âncoras e acompanhamento.

class FakeBus extends Node:
	signal local_player_ready(player_id: String, node: Node3D)
	signal danger_warning(warning_id: String, kind: String, area: Dictionary, duration: float)
	signal danger_cleared(warning_id: String)
	signal expedition_timer_warning(seconds_left: float)
	signal echo_spawned(echo_id: String, owner_id: String, path: PackedVector3Array, start_time: float)
	signal echo_removed(echo_id: String)
	signal altar_state_changed(altar_id: String, lit: bool)
	signal bell_state_changed(bell_id: String, enabled: bool, rung: bool)
	signal player_damaged(player_id: String, amount: int, source_id: String)
	signal training_dummy_changed(dummy_id: String, pos: Vector3, hp: int, hp_max: int)
	signal reward_summary(summary: Dictionary)

const RECT := {"shape": "rect", "origin": Vector3(-6, 0, -4), "dir": Vector3.RIGHT, "length": 12.0, "width": 3.0}
const RING := {"shape": "ring", "center": Vector3(3, 0, 3), "inner_radius": 1.4, "outer_radius": 3.8}
const DISC := {"shape": "ring", "center": Vector3(3, 0, 3), "inner_radius": 0.0, "outer_radius": 2.0}
const CONE := {"shape": "cone", "origin": Vector3.ZERO, "dir": Vector3.RIGHT, "radius": 5.0, "angle_deg": 70.0}
const STEP_SECONDS := 1.0 / 30.0

var _nodes: Array[Node] = []


func after_each() -> void:
	for n in _nodes:
		if is_instance_valid(n):
			n.free()
	_nodes.clear()


func _vfx() -> Array:
	var bus := FakeBus.new()
	var vfx := RenderVfx.new()
	vfx.bus = bus
	for n in [bus, vfx]:
		tree.root.add_child(n)
		_nodes.append(n)
	return [vfx, bus]


func _names(vfx: RenderVfx) -> Array[String]:
	return vfx.flipbook.active_names()


func _local_player(vfx: RenderVfx, bus: FakeBus, at: Vector3) -> Node3D:
	var player := Node3D.new()
	player.position = at
	tree.root.add_child(player)
	_nodes.append(player)
	bus.local_player_ready.emit("p1", player)
	return player


func test_rect_warning_plays_fault_and_clears() -> void:
	var pair := _vfx()
	var vfx: RenderVfx = pair[0]
	var bus: FakeBus = pair[1]
	bus.danger_warning.emit("w1", "investida", RECT, 2.4)
	check(_names(vfx).has("perigo-faixa"), "investida toca a faixa")
	bus.danger_cleared.emit("w1")
	check(not _names(vfx).has("perigo-faixa"), "danger_cleared encerra a faixa")


func test_ring_warning_plays_ring_and_disc_plays_circle() -> void:
	var pair := _vfx()
	var vfx: RenderVfx = pair[0]
	var bus: FakeBus = pair[1]
	bus.danger_warning.emit("anel", "anel", RING, 4.0)
	bus.danger_warning.emit("disco", "disco", DISC, 4.0)
	check(_names(vfx).has("perigo-anel"), "anel vazado toca perigo-anel")
	check(_names(vfx).has("perigo-circulo"), "disco cheio toca perigo-circulo")


func test_warning_expires_after_its_duration() -> void:
	var pair := _vfx()
	var vfx: RenderVfx = pair[0]
	var bus: FakeBus = pair[1]
	bus.danger_warning.emit("w1", "investida", RECT, 1.0)
	vfx.flipbook._process(1.1)
	check(not _names(vfx).has("perigo-faixa"), "aviso some ao fim da duração")


func test_cone_warning_stays_with_shader() -> void:
	var pair := _vfx()
	var vfx: RenderVfx = pair[0]
	var bus: FakeBus = pair[1]
	bus.danger_warning.emit("cone", "cone", CONE, 2.0)
	check_eq(vfx.flipbook.active_count(), 0, "cone não tem flipbook (fica com o shader de RenderSignalFx)")


func test_timer_warning_plays_at_local_player() -> void:
	var pair := _vfx()
	var vfx: RenderVfx = pair[0]
	var bus: FakeBus = pair[1]
	_local_player(vfx, bus, Vector3(3, 0, 4))
	bus.expedition_timer_warning.emit(10.0)
	check(_names(vfx).has("tempo-aviso"), "aviso de tempo toca")
	var handle := _first_handle(vfx, "tempo-aviso")
	check(vfx.flipbook.slot_of(handle).position.is_equal_approx(Vector3(3, GameConst.RENDER_FX_LIFT, 4)),
		"tempo-aviso fica sob o jogador local")


func test_echo_spawn_plays_activation_and_trail_along_path() -> void:
	var pair := _vfx()
	var vfx: RenderVfx = pair[0]
	var bus: FakeBus = pair[1]
	var path := PackedVector3Array()
	for i in 120:
		path.append(Vector3(float(i) * 0.1, 0.0, 0.0))
	bus.echo_spawned.emit("e1", "p1", path, 0.0)
	check(_names(vfx).has("eco-ativar"), "eco confirmado toca eco-ativar no início")
	vfx._process(0.5)
	check(_names(vfx).has("eco-rastro"), "eco deixa marcas no rastro")
	vfx._process(10.0)
	check(vfx._echo_trails.is_empty(), "rastro termina ao fim do caminho")


func test_echo_removed_stops_trail() -> void:
	var pair := _vfx()
	var vfx: RenderVfx = pair[0]
	var bus: FakeBus = pair[1]
	var path := PackedVector3Array([Vector3.ZERO, Vector3.RIGHT, Vector3.RIGHT * 2.0])
	bus.echo_spawned.emit("e1", "p1", path, 0.0)
	bus.echo_removed.emit("e1")
	check(vfx._echo_trails.is_empty(), "eco removido deixa de deixar marcas")


func test_altar_lit_plays_activation_then_loop_until_unlit() -> void:
	var pair := _vfx()
	var vfx: RenderVfx = pair[0]
	var bus: FakeBus = pair[1]
	vfx.set_anchor("a1", Vector3(5, 0, 5))
	bus.altar_state_changed.emit("a1", true)
	check(_names(vfx).has("altar-ativar"), "altar aceso toca a ativação")
	vfx.flipbook._process(1.5)
	check(_names(vfx).has("altar-aceso"), "depois da ativação fica o altar aceso em laço")
	vfx.flipbook._process(5.0)
	check(_names(vfx).has("altar-aceso"), "o laço do altar continua")
	bus.altar_state_changed.emit("a1", false)
	check(not _names(vfx).has("altar-aceso"), "altar apagado encerra o laço")


func test_bell_rung_plays_at_anchor_only_when_rung() -> void:
	var pair := _vfx()
	var vfx: RenderVfx = pair[0]
	var bus: FakeBus = pair[1]
	vfx.set_anchor("b1", Vector3(1, 0, 1))
	bus.bell_state_changed.emit("b1", true, false)
	check(not _names(vfx).has("sino-toque"), "sino sem toque não tocam")
	bus.bell_state_changed.emit("b1", true, true)
	check(_names(vfx).has("sino-toque"), "sino tocado toca sino-toque")


func test_missing_anchor_does_not_play() -> void:
	var pair := _vfx()
	var vfx: RenderVfx = pair[0]
	var bus: FakeBus = pair[1]
	bus.bell_state_changed.emit("sem_ancora", true, true)
	check_eq(vfx.flipbook.active_count(), 0, "sem âncora não toca nada")


func test_local_player_damage_plays_hit_other_player_does_not() -> void:
	var pair := _vfx()
	var vfx: RenderVfx = pair[0]
	var bus: FakeBus = pair[1]
	_local_player(vfx, bus, Vector3.ZERO)
	bus.player_damaged.emit("outro", 5, "x")
	check_eq(vfx.flipbook.active_count(), 0, "dano em outro jogador não toca no local")
	bus.player_damaged.emit("p1", 5, "x")
	check(_names(vfx).has("golpe-acerto"), "dano no jogador local toca golpe-acerto")


func test_training_dummy_loss_plays_hit_gain_does_not() -> void:
	var pair := _vfx()
	var vfx: RenderVfx = pair[0]
	var bus: FakeBus = pair[1]
	bus.training_dummy_changed.emit("d1", Vector3(2, 0, 2), 80, 100)
	check(_names(vfx).has("golpe-acerto"), "boneco perdendo vida toca golpe-acerto")
	vfx.flipbook._process(5.0)
	bus.training_dummy_changed.emit("d1", Vector3(2, 0, 2), 90, 100)
	check_eq(vfx.flipbook.active_count(), 0, "boneco ganhando vida não toca")


func test_reward_with_level_plays_level_up() -> void:
	var pair := _vfx()
	var vfx: RenderVfx = pair[0]
	var bus: FakeBus = pair[1]
	_local_player(vfx, bus, Vector3.ZERO)
	bus.reward_summary.emit({"grants": []})
	check_eq(vfx.flipbook.active_count(), 0, "recompensa sem nível não toca")
	bus.reward_summary.emit({"level": 4})
	check(_names(vfx).has("nivel-subir"), "recompensa com nível toca nivel-subir")


func test_attach_follows_its_target() -> void:
	var pair := _vfx()
	var vfx: RenderVfx = pair[0]
	var target := Node3D.new()
	tree.root.add_child(target)
	_nodes.append(target)
	var handle := vfx.attach("estado-queimando", target)
	target.position = Vector3(4, 0, -2)
	vfx._process(0.1)
	check(vfx.flipbook.slot_of(handle).position.is_equal_approx(Vector3(4, 0, -2)), "estado acompanha o personagem")
	vfx.stop(handle)
	check(not vfx.flipbook.is_active(handle), "stop encerra o efeito preso")


func test_mark_attaches_above_the_target_head() -> void:
	var pair := _vfx()
	var vfx: RenderVfx = pair[0]
	var target := Node3D.new()
	tree.root.add_child(target)
	_nodes.append(target)
	target.position = Vector3(2, 0, 1)
	var handle := vfx.attach("estado-marcado", target)
	check(handle != RenderFlipbook.NO_HANDLE, "estado-marcado toca preso ao alvo")
	check(vfx.flipbook.slot_of(handle).position.is_equal_approx(Vector3(2, 1.9, 1)), "marca nasce sobre a cabeça")
	target.position = Vector3(-1, 0, 0)
	vfx._process(0.1)
	check(vfx.flipbook.slot_of(handle).position.is_equal_approx(Vector3(-1, 1.9, 0)), "marca acompanha a cabeça")
	vfx.stop(handle)


func test_empower_attaches_as_looping_status() -> void:
	var pair := _vfx()
	var vfx: RenderVfx = pair[0]
	var target := Node3D.new()
	tree.root.add_child(target)
	_nodes.append(target)
	var handle := vfx.attach("estado-fortalecido", target)
	check(vfx.flipbook.is_active(handle), "estado-fortalecido toca")
	vfx._process(10.0)
	check(vfx.flipbook.is_active(handle), "fica em laço enquanto o estado durar")
	vfx.stop(handle)


func test_play_ability_maps_launch_impact_and_rejects_unknown_phase() -> void:
	var pair := _vfx()
	var vfx: RenderVfx = pair[0]
	var handle := vfx.play_ability("mare_arco", "lancar", Vector3.ZERO, Vector3.RIGHT)
	check(vfx.flipbook.is_active(handle), "lançamento de mare_arco toca mare-arco")
	check_eq(vfx.flipbook.active_names()[0], "mare-arco", "mare_arco vira mare-arco")
	check(vfx.play_ability("mare_arco", "fase_inventada", Vector3.ZERO, Vector3.RIGHT) == RenderFlipbook.NO_HANDLE,
		"fase desconhecida não toca")
	check(vfx.play_ability("brasa_estopim", "lancar", Vector3.ZERO, Vector3.RIGHT) != RenderFlipbook.NO_HANDLE,
		"estopim usa brasa-estopim-marca")
	check(vfx.play_ability("vendaval_lamina", "impacto", Vector3.ZERO, Vector3.RIGHT) != RenderFlipbook.NO_HANDLE,
		"impacto de vendaval toca vendaval-impacto")
	check(vfx.play_ability("brasa_fornalha", "despertar", Vector3.ZERO, Vector3.RIGHT) != RenderFlipbook.NO_HANDLE,
		"despertar de brasa toca despertar-brasa")


func _first_handle(vfx: RenderVfx, nome: String) -> int:
	for info in vfx.flipbook._active:
		if vfx.flipbook._active[info]["nome"] == nome:
			return info
	return RenderFlipbook.NO_HANDLE
