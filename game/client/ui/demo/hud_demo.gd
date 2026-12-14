extends Node
## Demo do HUD: dispara eventos falsos no EventBus e, com --capture, salva capturas
## em res://tests/_captures/ui_*.png e sai.
## Rodar: godot --path game --resolution 1280x720 res://client/ui/demo/hud_demo.tscn -- --capture --scale=1.5
## F1 alterna o fluxo de telas; Tab abre o inventário.

const CAPTURE_DIR := "res://tests/_captures"
const PAUSE_CAPTURE := 0.45
const PAUSE_VIDEO := 0.7

var hud: UiHud
var flow: UiFlow
var avatar: Node3D
var camera: Camera3D
var capture_mode: bool = false
var bus: Node


func _ready() -> void:
	bus = UiTheme.default_bus()
	var ui_scale := 1.0
	var contrast := false
	for arg in OS.get_cmdline_user_args():
		if arg == "--capture":
			capture_mode = true
		elif arg == "--contrast":
			contrast = true
		elif arg.begins_with("--scale="):
			ui_scale = float(arg.substr(8))
	var settings := UiTheme.settings_node()
	if settings != null:
		settings.set_value("ui_scale", ui_scale)
		settings.set_value("high_contrast", contrast)
	_build_world()
	hud = UiHud.new(bus)
	add_child(hud)
	hud.set_camera(camera)
	flow = UiFlow.new(bus)
	add_child(flow)
	flow.visible = false
	flow.set_process_unhandled_input(false)
	_run.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_F1:
		flow.set_process_unhandled_input(not flow.visible)
		if flow.visible:
			flow.visible = false
		else:
			flow.go("selection")


func _build_world() -> void:
	camera = Camera3D.new()
	add_child(camera)
	camera.position = Vector3(0, 12, 8)
	camera.look_at_from_position(camera.position, Vector3.ZERO)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(60, 60)
	ground.mesh = plane
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#B5A999")
	ground.material_override = mat
	add_child(ground)
	avatar = MeshInstance3D.new()
	(avatar as MeshInstance3D).mesh = CapsuleMesh.new()
	avatar.position = Vector3(0, 1, 0)
	add_child(avatar)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-60, 30, 0)
	add_child(light)


func _run() -> void:
	bus.local_player_ready.emit("p1", avatar)
	_stats("p1", 214, 300, 62, 100, 100)
	_stats("p2", 300, 300, 80, 100, 100, "Bram")
	_stats("p3", 120, 300, 10, 100, 100, "Íris")
	bus.player_downed.emit("p3", 12.0)
	bus.objective_changed.emit("Ative os altares · 2/3")
	bus.expedition_timer_changed.emit(272.0)
	bus.echo_state_changed.emit("p1", 2, 3.2, false)
	bus.ability_cooldowns_changed.emit("p1", {"q": 0.0, "r": 3.4, "f": 12.0, "c": 0.0, "t": 0.0})
	bus.camera_mode_changed.emit("top")
	bus.interact_target_changed.emit("altar_2", "Ativar altar", "Altar das Marés")
	bus.interact_progress.emit("altar_2", 0.55)
	bus.subtitle.emit("Os sinos ecoam à direita.", Vector3.RIGHT, 30.0)
	hud.set_ally_positions({"p2": Vector3(34, 0, -3), "p3": Vector3(-4, 0, 30)})
	_stats("p1", 214, 300, 62, 100, 40)
	await _beat("hud_no_history", func() -> void: bus.echo_result.emit("p1", "no_history"))
	await _beat("hud_blocked", func() -> void: bus.echo_result.emit("p1", "blocked"))
	await _beat("hud_confirmed", func() -> void:
		bus.echo_result.emit("p1", "confirmed")
		bus.echo_state_changed.emit("p1", 1, 0.0, false))
	await _beat("hud_boss", func() -> void:
		bus.expedition_timer_changed.emit(28.0)
		bus.boss_state_changed.emit("b1", "Guardião da Maré Cinzenta", 1800, 2400, 2)
		bus.danger_warning.emit("w1", "Investida", {"shape": "rect"}, 6.0))
	await _beat("hud_scene", func() -> void: bus.camera_mode_changed.emit("scene"))
	await _beat("hud_alert", func() -> void: bus.combat_alert.emit(true))
	hud.toggle_inventory()
	await _beat("inventory", func() -> void: pass)
	hud.toggle_inventory()
	hud.visible = false
	await _screen("flow_selection", "selection")
	await _screen("flow_port", "port")
	await _screen("flow_map", "map")
	await _screen("flow_confirm", "confirm")
	await _screen("flow_options", "options")
	await _screen("flow_defeat", "defeat")
	await _screen("flow_summary", "summary")
	if capture_mode:
		get_tree().quit()


func _stats(id: String, hp: int, hp_max: int, mana: int, mana_max: int, stamina: int, p_name: String = "Aria") -> void:
	bus.player_stats_changed.emit(id, {"name": p_name, "hp": hp, "hp_max": hp_max, "mana": mana,
		"mana_max": mana_max, "stamina": stamina, "stamina_max": 100})


func _beat(shot: String, action: Callable) -> void:
	action.call()
	await get_tree().create_timer(PAUSE_CAPTURE if capture_mode else PAUSE_VIDEO).timeout
	await _capture("ui_" + shot)


func _screen(shot: String, state: String) -> void:
	flow.visible = true
	flow.go(state)
	await get_tree().create_timer(PAUSE_CAPTURE if capture_mode else PAUSE_VIDEO).timeout
	await _capture("ui_" + shot)


func _capture(shot: String) -> void:
	if not capture_mode:
		return
	await RenderingServer.frame_post_draw
	var dir := ProjectSettings.globalize_path(CAPTURE_DIR)
	DirAccess.make_dir_recursive_absolute(dir)
	var err := get_viewport().get_texture().get_image().save_png(dir.path_join(shot + ".png"))
	if err != OK:
		push_error("hud_demo: falha ao salvar %s (%d)" % [shot, err])
