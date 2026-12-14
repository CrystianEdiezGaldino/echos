extends TestCase
## RenderSignalFx e RenderEchoFx: avisos de perigo, placas, eco, ponte e corrupção sem rastro.

class FakeBus extends Node:
	signal danger_warning(warning_id: String, kind: String, area: Dictionary, duration: float)
	signal danger_cleared(warning_id: String)
	signal plate_contact_changed(plate_id: String, active: bool)
	signal echo_spawned(echo_id: String, owner_id: String, path: PackedVector3Array, start_time: float)
	signal echo_removed(echo_id: String)
	signal room_changed(room_id: String)

class FakeSettings extends Node:
	signal changed(key: String, value: Variant)
	func get_value(_key: String) -> Variant:
		return false

const RECT := {"shape": "rect", "origin": Vector3(-6, 0, -4), "dir": Vector3.RIGHT, "length": 12.0, "width": 3.0}

var _nodes: Array[Node] = []


func after_each() -> void:
	for n in _nodes:
		if is_instance_valid(n):
			n.free()
	_nodes.clear()


func _fx() -> Array:
	var bus := FakeBus.new()
	var settings := FakeSettings.new()
	var fx := RenderSignalFx.new()
	fx.bus = bus
	fx.settings_node = settings
	for n in [bus, settings, fx]:
		tree.root.add_child(n)
		_nodes.append(n)
	return [fx, bus]


func _progress(fx: RenderSignalFx, id: String) -> float:
	return float(fx.effect_material(id).get_shader_parameter("progress"))


func test_rect_warning_creates_plane_with_exact_transform() -> void:
	var pair := _fx()
	var fx: RenderSignalFx = pair[0]
	(pair[1] as FakeBus).danger_warning.emit("w1", "investida", RECT, 2.4)
	var node := fx.get_node_or_null("Perigo_w1") as MeshInstance3D
	check(node != null, "plano do aviso criado")
	var expected: Transform3D = RenderAreaMapper.build(RECT)["transform"]
	check(node.transform.is_equal_approx(expected), "transformação da faixa 3 x 12 m")


func test_progress_fills_in_1_2_seconds_and_holds() -> void:
	var pair := _fx()
	var fx: RenderSignalFx = pair[0]
	(pair[1] as FakeBus).danger_warning.emit("w1", "investida", RECT, 4.0)
	check_near(_progress(fx, "w1"), 0.0, 0.0001, "começa vazia")
	fx._process(0.6)
	check_near(_progress(fx, "w1"), 0.5, 0.01, "metade em 0,6 s")
	fx._process(0.6)
	check_near(_progress(fx, "w1"), 1.0, 0.01, "cheia em 1,2 s")
	fx._process(1.0)
	check_near(_progress(fx, "w1"), 1.0, 0.0001, "fica cheia até o fim")


func test_short_warning_fills_within_its_duration() -> void:
	var pair := _fx()
	var fx: RenderSignalFx = pair[0]
	(pair[1] as FakeBus).danger_warning.emit("w1", "investida", RECT, 0.6)
	fx._process(0.6)
	check_near(_progress(fx, "w1"), 1.0, 0.01, "aviso curto termina cheio")


func test_danger_cleared_removes_without_trace() -> void:
	var pair := _fx()
	var fx: RenderSignalFx = pair[0]
	(pair[1] as FakeBus).danger_warning.emit("w1", "investida", RECT, 2.0)
	(pair[1] as FakeBus).danger_cleared.emit("w1")
	check(fx.active_warning_ids().is_empty(), "registro removido")
	await tree.process_frame
	check(fx.get_node_or_null("Perigo_w1") == null, "nó liberado")
	(pair[1] as FakeBus).danger_cleared.emit("w_inexistente")  # não deve quebrar


func test_warning_without_clear_expires_by_itself() -> void:
	var pair := _fx()
	var fx: RenderSignalFx = pair[0]
	(pair[1] as FakeBus).danger_warning.emit("w1", "investida", RECT, 1.0)
	fx._process(1.0 + GameConst.RENDER_DANGER_GRACE + 0.1)
	check(fx.active_warning_ids().is_empty(), "sem danger_cleared o aviso some depois da tolerância")


func test_repeated_id_replaces_previous_warning() -> void:
	var pair := _fx()
	var fx: RenderSignalFx = pair[0]
	(pair[1] as FakeBus).danger_warning.emit("w1", "investida", RECT, 2.0)
	(pair[1] as FakeBus).danger_warning.emit("w1", "investida", RECT, 2.0)
	check_eq(fx.active_warning_ids().size(), 1, "um aviso por id (segunda investida reinicia)")


func test_ring_and_cone_use_their_parameters() -> void:
	var pair := _fx()
	var fx: RenderSignalFx = pair[0]
	var bus: FakeBus = pair[1]
	bus.danger_warning.emit("r1", "anel", {"shape": "ring", "center": Vector3(3, 0, 3), "inner_radius": 1.4, "outer_radius": 3.8}, 3.0)
	var ring := fx.effect_material("r1")
	check(ring.shader.resource_path.ends_with("fx_perigo_anel.gdshader"), "anel usa FX_Perigo_Anel")
	check_near(float(ring.get_shader_parameter("inner_radius")), 1.4, 0.0001, "raio interno")
	check_near(float(ring.get_shader_parameter("outer_radius")), 3.8, 0.0001, "raio externo")
	bus.danger_warning.emit("c1", "cone", {"shape": "cone", "origin": Vector3.ZERO, "dir": Vector3.FORWARD, "radius": 5.0, "angle_deg": 90.0}, 3.0)
	var cone := fx.effect_material("c1")
	check_eq(int(cone.get_shader_parameter("shape_mode")), 1, "cone usa o modo setorial")
	check_near(float(cone.get_shader_parameter("cone_half_angle")), PI / 4.0, 0.0001, "meio ângulo")


func test_invalid_area_is_ignored_with_no_node() -> void:
	var pair := _fx()
	var fx: RenderSignalFx = pair[0]
	(pair[1] as FakeBus).danger_warning.emit("bad", "x", {"shape": "blob"}, 1.0)
	check(fx.active_warning_ids().is_empty(), "área inválida não cria efeito")


func test_plate_lights_only_on_confirmation() -> void:
	var pair := _fx()
	var fx: RenderSignalFx = pair[0]
	fx.register_plate("p1", Vector3(1, 0, 1))
	var plate := fx.get_node("Placa_p1") as MeshInstance3D
	var mat := plate.material_override as ShaderMaterial
	fx._process(0.3)
	check_near(float(mat.get_shader_parameter("lit")), 0.0, 0.0001, "apagada sem contato")
	(pair[1] as FakeBus).plate_contact_changed.emit("p1", true)
	fx._process(1.0)
	check_near(float(mat.get_shader_parameter("lit")), 1.0, 0.0001, "acesa com contato confirmado")
	(pair[1] as FakeBus).plate_contact_changed.emit("p1", false)
	fx._process(1.0)
	check_near(float(mat.get_shader_parameter("lit")), 0.0, 0.0001, "apaga ao soltar")
	(pair[1] as FakeBus).plate_contact_changed.emit("outra", true)  # placa não registrada: ignorada


func test_time_bridge_stops_at_final_position() -> void:
	var pair := _fx()
	var fx: RenderSignalFx = pair[0]
	fx.show_time_bridge("b1", Vector3.ZERO, Vector2(3, 6))
	fx._process(RenderSignalFx.BRIDGE_TIME * 3.0)
	check_near(float(fx.effect_material("b1").get_shader_parameter("progress")), 1.0, 0.0001, "anéis param no fim")


func test_corruption_releases_and_restores_overlay() -> void:
	var pair := _fx()
	var fx: RenderSignalFx = pair[0]
	var guardian := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = BoxMesh.new()
	guardian.add_child(mi)
	tree.root.add_child(guardian)
	_nodes.append(guardian)
	fx.show_corruption("g1", guardian)
	check(mi.material_overlay != null, "sobreposição aplicada")
	fx.release_corruption("g1", 1.0)
	fx._process(0.5)
	check_near(float(fx.effect_material("g1").get_shader_parameter("dissolve")), 0.5, 0.01, "dissolve cresce")
	fx._process(0.6)
	check(mi.material_overlay == null, "sobreposição devolvida ao fim da libertação")
	check(fx.effect_material("g1") == null, "efeito removido")


func test_reduce_flashes_setting_reaches_materials() -> void:
	var pair := _fx()
	var fx: RenderSignalFx = pair[0]
	(pair[1] as FakeBus).danger_warning.emit("w1", "investida", RECT, 2.0)
	fx._on_setting_changed("reduce_flashes", true)
	check_near(float(fx.effect_material("w1").get_shader_parameter("reduce_flashes")), 1.0, 0.0001, "sem pulsação")


func test_echo_ribbon_has_distance_uv_and_clears_on_room_change() -> void:
	var bus := FakeBus.new()
	var echo := RenderEchoFx.new()
	echo.bus = bus
	for n in [bus, echo]:
		tree.root.add_child(n)
		_nodes.append(n)
	var path := PackedVector3Array()
	for i in GameConst.ECHO_BUFFER_STEPS:
		path.append(Vector3(float(i) * 0.1, 0.0, 0.0))
	bus.echo_spawned.emit("e1", "p1", path, 0.0)
	check_eq(echo.echo_ids().size(), 1, "eco criado")
	var mesh := RenderEchoFx.build_ribbon(path, 0.5)
	var arrays := mesh.surface_get_arrays(0)
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	check_near(uvs[uvs.size() - 1].y, 11.9, 0.05, "UV.y é distância em metros")
	check_near(uvs[0].x, 0.0, 0.0001, "UV.x cobre a largura")
	bus.room_changed.emit("outra")
	check(echo.echo_ids().is_empty(), "rastros somem ao trocar de sala")
	bus.echo_spawned.emit("e2", "p1", PackedVector3Array([Vector3.ZERO]), 0.0)
	check(echo.echo_ids().is_empty(), "caminho curto demais é ignorado")
