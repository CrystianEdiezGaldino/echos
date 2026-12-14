extends TestCase
## RenderWatercolorPost: monta o ambiente, liga/desliga por Settings e não toca na interface.

class FakeSettings extends Node:
	signal changed(key: String, value: Variant)
	var values := {"paper_grain": true, "sepia_outline": true, "reduce_flashes": false, "high_contrast": false}

	func get_value(key: String) -> Variant:
		return values.get(key)

	func set_value(key: String, value: Variant) -> void:
		values[key] = value
		changed.emit(key, value)


var _nodes: Array[Node] = []


func after_each() -> void:
	for n in _nodes:
		if is_instance_valid(n):
			n.free()
	_nodes.clear()


func _make(manage_env: bool = true) -> Array:
	var settings := FakeSettings.new()
	var post := RenderWatercolorPost.new()
	post.manage_environment = manage_env
	post.settings_node = settings
	tree.root.add_child(settings)
	tree.root.add_child(post)
	_nodes.append(settings)
	_nodes.append(post)
	return [post, settings]


func test_builds_fullscreen_quad_and_environment() -> void:
	var post: RenderWatercolorPost = _make()[0]
	var quad := post.find_child("TelaCheia", true, false) as MeshInstance3D
	check(quad != null, "quad de tela cheia")
	check(quad.material_override is ShaderMaterial, "com ShaderMaterial")
	check(quad.extra_cull_margin >= 10000.0, "nunca cortado pelo frustum")
	var env_node := post.find_child("AmbienteAquarela", true, false) as WorldEnvironment
	check(env_node != null, "WorldEnvironment criado")
	check_eq(env_node.environment.tonemap_mode, Environment.TONE_MAPPER_LINEAR, "tonemap neutro")
	check(not env_node.environment.glow_enabled, "bloom desligado")


func test_can_leave_environment_to_the_scene() -> void:
	var post: RenderWatercolorPost = _make(false)[0]
	check(post.find_child("AmbienteAquarela", true, false) == null, "sem WorldEnvironment próprio")


func test_settings_toggle_grain_and_outline() -> void:
	var pair := _make()
	var post: RenderWatercolorPost = pair[0]
	var settings: FakeSettings = pair[1]
	check_near(float(post.parameter("paper_grain")), 1.0, 0.0001, "grão ligado ao iniciar")
	settings.set_value("paper_grain", false)
	check_near(float(post.parameter("paper_grain")), 0.0, 0.0001, "grão desligado")
	check_near(float(post.parameter("sepia_outline")), 1.0, 0.0001, "contorno independe do grão")
	settings.set_value("sepia_outline", false)
	check_near(float(post.parameter("sepia_outline")), 0.0, 0.0001, "contorno desligado")
	settings.set_value("paper_grain", true)
	settings.set_value("sepia_outline", true)
	check_near(float(post.parameter("paper_grain")), 1.0, 0.0001, "grão religado")


func test_reduce_flashes_caps_brightness_and_high_contrast_boosts_lines() -> void:
	var pair := _make()
	var post: RenderWatercolorPost = pair[0]
	var settings: FakeSettings = pair[1]
	check_near(float(post.parameter("flash_limit")), 1.0, 0.0001, "sem teto por padrão")
	settings.set_value("reduce_flashes", true)
	check_near(float(post.parameter("flash_limit")), GameConst.RENDER_FLASH_LIMIT, 0.0001, "teto de brilho")
	settings.set_value("high_contrast", true)
	check_near(float(post.parameter("contrast_boost")), 1.0, 0.0001, "alto contraste")


func test_initial_state_follows_current_settings() -> void:
	var settings := FakeSettings.new()
	settings.values["paper_grain"] = false
	var post := RenderWatercolorPost.new()
	post.settings_node = settings
	tree.root.add_child(settings)
	tree.root.add_child(post)
	_nodes.append(settings)
	_nodes.append(post)
	check_near(float(post.parameter("paper_grain")), 0.0, 0.0001, "começa desligado se a opção já estava")


func test_hud_is_never_part_of_the_pass() -> void:
	var post: RenderWatercolorPost = _make()[0]
	check(post.find_children("*", "CanvasLayer", true, false).is_empty(), "nenhum CanvasLayer dentro do pós-processo")
	check(post.find_children("*", "CanvasItem", true, false).is_empty(), "nenhum nó 2D")
	var shader := (post.find_child("TelaCheia", true, false) as MeshInstance3D).material_override.shader as Shader
	check_eq(shader.get_mode(), Shader.MODE_SPATIAL, "passe 3D: a interface é desenhada depois")


func test_ignores_unknown_setting_keys() -> void:
	var pair := _make()
	(pair[1] as FakeSettings).set_value("volume_music", 0.2)
	check_near(float((pair[0] as RenderWatercolorPost).parameter("paper_grain")), 1.0, 0.0001, "nada mudou")
