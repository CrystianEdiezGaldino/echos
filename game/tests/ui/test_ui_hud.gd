extends UiTestCase
## HUD completo: modo Cena, inventário sem pausar, escala e alto contraste.


func _hud() -> UiHud:
	return add(UiHud.new(bus)) as UiHud


func test_hud_builds_all_regions() -> void:
	var h := _hud()
	for part in [h.status, h.objective, h.top_center, h.minimap, h.abilities, h.echo, h.legend, h.prompt]:
		check(part != null and part.is_inside_tree(), "região montada")


func test_vigor_lives_only_in_the_ring_at_the_feet() -> void:
	# Decisão do criador (14/12/2026): o vigor aparece só no anel nos pés (RenderVigorRing).
	var h := _hud()
	bus.player_stats_changed.emit("p1", {"stamina": 40, "stamina_max": 100})
	for child in h.find_children("*", "UiStaminaBar", true, false):
		check(false, "barra de vigor no HUD: %s" % child.name)
	check(not ("stamina" in h), "HUD sem o campo da barra de vigor")


func test_scene_mode_hides_map_and_techniques_until_first_alert() -> void:
	var h := _hud()
	bus.objective_changed.emit("Siga o rastro")
	bus.player_stats_changed.emit("p1", {"name": "Aria", "hp": 10, "hp_max": 10})
	bus.camera_mode_changed.emit("scene")
	check(not h.minimap.visible, "minimapa oculto em Cena")
	check(not h.abilities.visible, "técnicas ocultas em Cena")
	check(h.objective.visible and h.status.visible, "objetivo e retrato preservados")
	bus.combat_alert.emit(false)
	check(not h.minimap.visible, "alerta desligado não restaura")
	bus.combat_alert.emit(true)
	check(h.minimap.visible and h.abilities.visible, "primeiro alerta restaura")


func test_other_camera_modes_restore_hud() -> void:
	var h := _hud()
	bus.camera_mode_changed.emit("scene")
	bus.camera_mode_changed.emit("top")
	check(h.minimap.visible and h.abilities.visible, "vista de cima restaura")


func test_tab_toggles_inventory_without_pausing() -> void:
	var h := _hud()
	var was_paused: bool = tree.paused
	h._input(key_event(KEY_TAB))
	check(h.inventory_open(), "Tab abre")
	check_eq(tree.paused, was_paused, "abrir não pausa")
	h._input(key_event(KEY_TAB))
	check(not h.inventory_open(), "Tab fecha")
	h._input(key_event(KEY_TAB))
	h._input(key_event(KEY_ESCAPE))
	check(not h.inventory_open(), "Esc fecha")
	check_eq(tree.paused, was_paused, "continua sem pausa")


func test_hud_events_reach_widgets_through_bus() -> void:
	var h := _hud()
	bus.echo_state_changed.emit("p1", 2, 4.0, true)
	bus.expedition_timer_changed.emit(600.0)
	bus.interact_target_changed.emit("npc", "Falar", "Marinheira")
	check_eq(h.echo.charges, 2, "eco")
	check_eq(h.top_center.time_label.text, "10:00", "tempo")
	check_eq(h.prompt.name_label.text, "Marinheira", "alvo")


func test_ui_scale_applies_to_root() -> void:
	var h := _hud()
	settings.set_value("ui_scale", 1.5)
	check_near(h.scale.x, 1.5, 0.001, "escala 150%")
	var vp := h.get_viewport_rect().size
	check_near(h.size.x, vp.x / 1.5, 0.5, "tamanho lógico encolhe")
	settings.set_value("ui_scale", 0.8)
	check_near(h.scale.x, 0.8, 0.001, "escala 80%")
	settings.set_value("ui_scale", 3.0)
	check_near(h.scale.x, 1.5, 0.001, "limite de 150%")


func test_high_contrast_swaps_theme() -> void:
	var h := _hud()
	var before := h.theme
	settings.set_value("high_contrast", true)
	check(h.theme != before, "tema reconstruído")
	var box := h.theme.get_stylebox("panel", "HudPanel") as StyleBoxFlat
	check(box != null and box.bg_color.a >= 0.99, "painel opaco no alto contraste")
