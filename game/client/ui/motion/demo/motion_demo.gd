extends Node
## Demo das animações de interface: botões, modal de papel, painel, barras com fantasma e o
## HUD real reagindo ao EventBus — tudo disparado sozinho, em sequência.
## Rodar: godot --path game --resolution 1280x720 res://client/ui/motion/demo/motion_demo.tscn
## Com `-- --capture` salva capturas em res://tests/_captures/ui_motion_*.png e sai.
## `-- --reduced` liga movimento reduzido e sem clarões.

const CAPTURE_DIR := "res://tests/_captures"
const PAPER_BG := Color("#E6D9BC")
const BAR_MAX := 300.0
const BTN_SIZE := Vector2(260, 48)

var bus: Node
var hud: UiHud
var menu: UiRoot
var panel: PanelContainer
var modal: Control
var buttons: Array[Button] = []
var bars: Array[UiMeter] = []
var capture_mode: bool = false


func _ready() -> void:
	bus = UiTheme.default_bus()
	var reduced := false
	for arg in OS.get_cmdline_user_args():
		capture_mode = capture_mode or arg == "--capture"
		reduced = reduced or arg == "--reduced"
	var settings := UiTheme.settings_node()
	if settings != null:
		settings.set_value("ui_scale", 1.0)
		settings.set_value("reduce_camera_motion", reduced)
		settings.set_value("reduce_flashes", reduced)
	var bg := ColorRect.new()
	bg.color = PAPER_BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	hud = UiHud.new(bus)
	add_child(hud)
	hud.add_child(UiMotionBinder.new(bus))
	menu = UiRoot.new()
	menu.kind = "menu"
	menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(menu)
	_build_panel()
	_build_bars()
	_build_modal()
	menu.add_child(UiMotionBinder.new(bus))
	_run.call_deferred()


# --- Montagem ---

func _build_panel() -> void:
	panel = PanelContainer.new()
	panel.theme_type_variation = "PaperPanel"
	panel.position = Vector2(330, 230)
	panel.add_to_group(UiMotionBinder.GROUP_PANEL)
	panel.set_meta(UiMotionBinder.META_GHOST_CLOSE, true)
	menu.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	panel.add_child(col)
	var title := Label.new()
	title.text = "Porto de Maré Cinzenta"
	title.add_theme_color_override("font_color", UiTheme.INK)
	col.add_child(title)
	for label in ["Continuar", "Opções", "Sair"]:
		var b := Button.new()
		b.text = label
		b.custom_minimum_size = BTN_SIZE
		b.disabled = label == "Sair"
		col.add_child(b)
		buttons.append(b)
	var open := Button.new()
	open.text = "Abrir modal"
	open.custom_minimum_size = BTN_SIZE
	open.pressed.connect(func() -> void: modal.visible = true)
	col.add_child(open)
	buttons.append(open)


func _build_bars() -> void:
	var box := PanelContainer.new()
	box.theme_type_variation = "PaperPanel"
	box.position = Vector2(740, 250)
	menu.add_child(box)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	box.add_child(col)
	var specs := [["PV", UiTheme.IDENTITY_RED], ["Mana", UiTheme.TURQUOISE], ["Vigor", UiTheme.BRASS]]
	for spec in specs:
		var m := UiMeter.new(spec[1], Vector2(280, 22))
		m.set_meta(UiMotionBinder.META_GHOST_METER, true)
		m.set_values(BAR_MAX, BAR_MAX, "%s %d/%d" % [spec[0], int(BAR_MAX), int(BAR_MAX)])
		col.add_child(m)
		bars.append(m)


func _build_modal() -> void:
	modal = Control.new()
	modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal.add_to_group(UiMotionBinder.GROUP_MODAL)
	modal.visible = false
	var back := ColorRect.new()
	back.color = Color(0.09, 0.15, 0.25, 0.6)
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal.add_child(back)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	modal.add_child(center)
	var paper := PanelContainer.new()
	paper.theme_type_variation = "PaperPanel"
	center.add_child(paper)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	paper.add_child(col)
	var title := Label.new()
	title.text = "Abandonar a expedição?"
	title.add_theme_color_override("font_color", UiTheme.INK)
	col.add_child(title)
	var ok := Button.new()
	ok.text = "Voltar ao porto"
	ok.custom_minimum_size = BTN_SIZE
	ok.pressed.connect(func() -> void: UiMotion.modal_close(modal))
	col.add_child(ok)
	menu.add_child(modal)


# --- Sequência ---

func _run() -> void:
	await get_tree().process_frame
	_hud_setup()
	await _wait(0.5)
	await _buttons_beat()
	await _modal_beat()
	await _panel_beat()
	await _bars_beat()
	await _hud_beat()
	if capture_mode:
		get_tree().quit()


func _hud_setup() -> void:
	var avatar := Node3D.new()
	add_child(avatar)
	bus.local_player_ready.emit("p1", avatar)
	_stats(214, 300, 62, 100, 100)
	bus.objective_changed.emit("Ative os altares · 1/3")
	bus.expedition_timer_changed.emit(272.0)
	bus.echo_state_changed.emit("p1", 1, 3.2, false)
	bus.ability_cooldowns_changed.emit("p1", {"q": 0.0, "r": 3.4, "f": 12.0, "c": 0.0, "t": 4.0})
	bus.camera_mode_changed.emit("top")


func _buttons_beat() -> void:
	buttons[0].mouse_entered.emit()
	await _wait(0.3)
	await _capture("ui_motion_hover")
	buttons[0].button_down.emit()
	await _wait(0.12)
	await _capture("ui_motion_press")
	buttons[0].button_up.emit()
	buttons[0].mouse_exited.emit()
	await _wait(0.2)
	buttons[1].grab_focus()
	await _wait(0.5)
	await _capture("ui_motion_focus")
	buttons[1].release_focus()
	await _wait(0.2)


func _modal_beat() -> void:
	buttons[3].pressed.emit()
	await _wait(0.08)
	await _capture("ui_motion_modal_mid")
	await _wait(0.5)
	await _capture("ui_motion_modal_open")
	await _wait(0.5)
	UiMotion.modal_close(modal)
	await _wait(0.08)
	await _capture("ui_motion_modal_closing")
	await _wait(0.4)


func _panel_beat() -> void:
	panel.visible = false
	await _wait(0.08)
	await _capture("ui_motion_panel_out")
	await _wait(0.5)
	panel.visible = true
	await _wait(0.08)
	await _capture("ui_motion_panel_in")
	await _wait(0.5)


func _bars_beat() -> void:
	_set_bar(0, 160.0, "PV")
	_set_bar(1, 90.0, "Mana")
	_stats(120, 300, 62, 100, 40)
	await _wait(0.4)
	await _capture("ui_motion_ghost")
	await _wait(0.9)
	_set_bar(0, 230.0, "PV")
	_stats(190, 300, 62, 100, 100)
	await _wait(0.6)


func _hud_beat() -> void:
	bus.objective_changed.emit("Ative os altares · 2/3")
	await _wait(0.12)
	await _capture("ui_motion_pulse")
	await _wait(0.4)
	bus.echo_result.emit("p1", "no_history")
	await _wait(0.07)
	await _capture("ui_motion_shake")
	await _wait(0.5)
	bus.echo_state_changed.emit("p1", 2, 3.2, false)
	await _wait(0.5)
	bus.ability_cooldowns_changed.emit("p1", {"q": 0.0, "r": 0.0, "f": 6.0, "c": 0.0, "t": 0.0})
	await _wait(0.5)
	bus.subtitle.emit("Os sinos ecoam à direita.", Vector3.RIGHT, 1.2)
	bus.interact_target_changed.emit("altar_2", "Ativar altar", "Altar das Marés")
	await _wait(0.4)
	await _capture("ui_motion_prompt_caption")
	await _wait(0.5)
	bus.interact_target_changed.emit("", "", "")
	await _wait(0.8)


func _set_bar(index: int, value: float, label: String) -> void:
	bars[index].set_values(value, BAR_MAX, "%s %d/%d" % [label, int(value), int(BAR_MAX)])


func _stats(hp: int, hp_max: int, mana: int, mana_max: int, stamina: int) -> void:
	bus.player_stats_changed.emit("p1", {"name": "Aria", "hp": hp, "hp_max": hp_max, "mana": mana,
		"mana_max": mana_max, "stamina": stamina, "stamina_max": 100})


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _capture(shot: String) -> void:
	if not capture_mode:
		return
	await RenderingServer.frame_post_draw
	var dir := ProjectSettings.globalize_path(CAPTURE_DIR)
	DirAccess.make_dir_recursive_absolute(dir)
	var err := get_viewport().get_texture().get_image().save_png(dir.path_join(shot + ".png"))
	if err != OK:
		push_error("motion_demo: falha ao salvar %s (%d)" % [shot, err])
