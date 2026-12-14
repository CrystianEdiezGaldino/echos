extends Node3D
## Vitrine do pós-processo e dos shaders em aquarela: porto, Ari, eco, faixa e anel de perigo, placa,
## ponte do tempo e corrupção. Câmera alta a 55°. Argumento `-- --compare` alterna grão e contorno
## ligados/desligados a cada 3 s (via Settings, o mesmo caminho do menu de opções).

const ARI_PATH := "res://art/models/ari/Ari.glb"
const CAMERA_PITCH := 55.0
const CAMERA_DISTANCE := 18.0
const CAMERA_FOV := 40.0
const COMPARE_PERIOD := 3.0
const CYCLE_SECONDS := 7.0
const STRIP_TIME := 2.4
const RING_DELAY := 0.8
const RING_TIME := 4.0
const FLOOR_SIZE := Vector2(34.0, 24.0)

var _post: RenderWatercolorPost
var _fx: RenderSignalFx
var _label: Label
var _compare := false
var _compare_clock := 0.0
var _effects_on := true
var _cycle := 0
var _clock := 0.0


func _ready() -> void:
	_compare = OS.get_cmdline_user_args().has("--compare")
	_build_world()
	_build_camera()
	_post = RenderWatercolorPost.new()
	add_child(_post)
	_fx = RenderSignalFx.new()
	add_child(_fx)
	var echo_fx := RenderEchoFx.new()
	echo_fx.ghost_scene = load(ARI_PATH) as PackedScene
	add_child(echo_fx)
	_build_hud()
	_fx.register_plate("demo_placa", Vector3(-8.0, 0.0, 4.0))
	_fx.show_time_bridge("demo_ponte", Vector3(10.5, 0.0, -2.0), Vector2(3.4, 7.0))
	_fx.show_corruption("demo_corr_chao", null, {"shape": "ring", "center": Vector3(7.0, 0.0, 4.5),
			"inner_radius": 0.1, "outer_radius": 2.2})
	_fx.show_corruption("demo_corr_caixa", get_node("Guardiao"))
	var bus: Node = get_node("/root/EventBus")
	bus.emit_signal("echo_spawned", "demo_eco", "p1", _echo_path(), 0.0)
	_run_cycles()


func _process(delta: float) -> void:
	_clock += delta
	_fx.set_plate_active("demo_placa", fmod(_clock, 4.0) > 1.0 and fmod(_clock, 4.0) < 3.2)
	if _clock > 6.0 and fmod(_clock, 8.0) > 6.0 and _fx.effect_material("demo_corr_caixa") != null:
		_fx.release_corruption("demo_corr_caixa", 1.5)
	if _compare:
		_compare_clock += delta
		if _compare_clock >= COMPARE_PERIOD:
			_compare_clock = 0.0
			_effects_on = not _effects_on
			var settings: Node = get_node("/root/Settings")
			settings.call("set_value", "paper_grain", _effects_on)
			settings.call("set_value", "sepia_outline", _effects_on)
			_label.text = "grão e contorno: %s" % ("LIGADOS" if _effects_on else "DESLIGADOS")


func _exit_tree() -> void:
	var settings := get_node_or_null("/root/Settings")
	if settings != null:  # a vitrine não deve deixar a opção desligada para quem rodar depois
		settings.call("set_value", "paper_grain", true)
		settings.call("set_value", "sepia_outline", true)


func _run_cycles() -> void:
	var bus: Node = get_node("/root/EventBus")
	while is_inside_tree():
		_cycle += 1
		var strip_id := "demo_faixa_%d" % _cycle
		var ring_id := "demo_anel_%d" % _cycle
		bus.emit_signal("danger_warning", strip_id, "cervo_investida", {"shape": "rect",
				"origin": Vector3(-6.0, 0.0, -4.0), "dir": Vector3.RIGHT,
				"length": GameConst.RENDER_STRIP_LENGTH, "width": GameConst.RENDER_STRIP_WIDTH}, STRIP_TIME)
		await get_tree().create_timer(RING_DELAY).timeout
		bus.emit_signal("danger_warning", ring_id, "cervo_anel", {"shape": "ring",
				"center": Vector3(3.0, 0.0, 3.0), "inner_radius": 1.4, "outer_radius": 3.8}, RING_TIME)
		await get_tree().create_timer(STRIP_TIME - RING_DELAY).timeout
		bus.emit_signal("danger_cleared", strip_id)
		await get_tree().create_timer(RING_TIME - STRIP_TIME + RING_DELAY).timeout
		bus.emit_signal("danger_cleared", ring_id)
		await get_tree().create_timer(maxf(CYCLE_SECONDS - RING_TIME - RING_DELAY, 0.3)).timeout


func _echo_path() -> PackedVector3Array:
	var path := PackedVector3Array()
	for i in GameConst.ECHO_BUFFER_STEPS:
		var t := float(i) / float(GameConst.ECHO_BUFFER_STEPS - 1)
		path.append(Vector3(-8.0 + t * 7.0, 0.0, 2.5 + sin(t * TAU) * 1.4))
	return path


func _build_camera() -> void:
	var cam := Camera3D.new()
	cam.fov = CAMERA_FOV
	var pitch := deg_to_rad(CAMERA_PITCH)
	var target := Vector3(1.0, 0.0, 0.5)
	cam.position = target + Vector3(0.0, sin(pitch), cos(pitch)) * CAMERA_DISTANCE
	cam.rotation_degrees = Vector3(-CAMERA_PITCH, 0.0, 0.0)
	cam.current = true
	add_child(cam)


func _build_world() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, 38.0, 0.0)
	sun.light_color = Color("#FFF1DA")
	sun.light_energy = 0.9
	sun.shadow_enabled = true
	add_child(sun)
	_add_plane("Praca", Vector3(0.0, 0.0, 0.0), FLOOR_SIZE, RenderMaterials.load_material(RenderMaterials.HARBOR_FLOOR))
	_add_plane("Cais", Vector3(10.5, 0.01, -2.0), Vector2(5.0, 9.0), RenderMaterials.load_material(RenderMaterials.HARBOR_PIER))
	_add_plane("Grama", Vector3(-12.0, 0.01, 6.0), Vector2(8.0, 7.0), RenderMaterials.load_material(RenderMaterials.HARBOR_GRASS))
	_add_box("Muro", Vector3(-4.0, 0.7, -8.0), Vector3(10.0, 1.4, 0.8), RenderMaterials.PROP_STONE)
	_add_box("Caixa1", Vector3(5.5, 0.5, -6.5), Vector3(1.0, 1.0, 1.0), RenderMaterials.PROP_WOOD)
	_add_box("Caixa2", Vector3(6.7, 0.4, -6.0), Vector3(0.8, 0.8, 0.8), RenderMaterials.PROP_WOOD)
	_add_box("Barraca", Vector3(-9.5, 1.1, -3.0), Vector3(3.0, 2.2, 2.4), RenderMaterials.PROP_CLOTH)
	var guardian := _add_box("Guardiao", Vector3(7.0, 0.9, 4.5), Vector3(1.4, 1.8, 1.4), RenderMaterials.PROP_STONE)
	guardian.name = "Guardiao"
	_add_ari()


func _add_plane(node_name: String, pos: Vector3, size: Vector2, material: Material) -> void:
	var mesh := PlaneMesh.new()
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	mi.material_override = material
	mi.position = pos
	add_child(mi)


func _add_box(node_name: String, pos: Vector3, size: Vector3, material_path: String) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	mi.position = pos
	add_child(mi)
	RenderMaterials.apply_to_prop(mi, material_path)
	return mi


func _add_ari() -> void:
	var scene := load(ARI_PATH) as PackedScene
	if scene == null:
		push_error("render_demo: Ari.glb ausente")
		return
	var ari := scene.instantiate() as Node3D
	ari.name = "Ari"
	ari.position = Vector3(-1.0, 0.0, 2.0)
	ari.rotation_degrees.y = 25.0
	add_child(ari)
	RenderMaterials.apply_to_character(ari)
	var player := ari.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if player != null:
		var names := player.get_animation_list()
		var pick := "Idle" if player.has_animation("Idle") else (names[0] if names.size() > 0 else "")
		if pick != "":
			player.get_animation(pick).loop_mode = Animation.LOOP_LINEAR
			player.play(pick)


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.name = "HUD"  # prova de que a interface fica fora do grão: CanvasLayer nunca passa pelo passe 3D
	add_child(layer)
	_label = Label.new()
	_label.text = "grão e contorno: LIGADOS" if _compare else "Vitrine em aquarela"
	_label.position = Vector2(24.0, 18.0)
	_label.add_theme_font_size_override("font_size", 22)
	_label.add_theme_color_override("font_color", Color("#2B2230"))
	layer.add_child(_label)
