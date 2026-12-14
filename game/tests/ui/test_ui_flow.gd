extends UiTestCase
## Fluxo de telas e opções, só por teclado.

const STATES := ["selection", "port", "map", "confirm", "summary", "reconnect", "defeat", "options"]


func _flow() -> UiFlow:
	return add(UiFlow.new(bus)) as UiFlow


func _frames() -> void:
	await tree.process_frame
	await tree.process_frame


func _press(flow: UiFlow, index: int = 0) -> void:
	var buttons := flow.screen.find_children("*", "Button", true, false)
	(buttons[index] as Button).pressed.emit()


func test_every_state_builds_with_keyboard_focus() -> void:
	var flow := _flow()
	for st in STATES:
		flow.go(st)
		await _frames()
		check(flow.screen != null, "tela %s montada" % st)
		check(flow.screen.first_focus != null, "%s tem foco inicial" % st)
		var owner := flow.get_viewport().gui_get_focus_owner()
		check(owner != null, "%s focado por teclado" % st)


func test_selection_to_port_to_map_to_confirm_to_start() -> void:
	var flow := _flow()
	var started: Array = []
	flow.expedition_started.connect(func(id: String, mode: String) -> void: started.append([id, mode]))
	await _frames()
	check_eq(flow.state, "selection", "começa na seleção")
	(flow.screen.first_focus as Button).pressed.emit()
	check_eq(flow.state, "port", "personagem leva ao porto")
	await _frames()
	(flow.screen.first_focus as Button).pressed.emit()
	check_eq(flow.state, "map", "porto leva ao mapa")
	await _frames()
	var map := flow.screen as UiMapScreen
	map.pins["temple_tides"].pressed.emit()
	map.solo_button.pressed.emit()
	check_eq(flow.state, "confirm", "Solo leva à confirmação")
	await _frames()
	(flow.screen.first_focus as Button).pressed.emit()
	check_eq(flow.state, "playing", "Partir inicia")
	check_eq(started.size(), 1, "partida anunciada")
	check_eq(started[0][0], "temple_tides", "expedição certa")
	check_eq(started[0][1], "solo", "modo solo")


func test_locked_expedition_cannot_start() -> void:
	var flow := _flow()
	flow.go("map")
	await _frames()
	var map := flow.screen as UiMapScreen
	map.pins["salt_cliffs"].pressed.emit()
	check(map.solo_button.disabled and map.group_button.disabled, "bloqueada desliga Solo e grupo")
	map.solo_button.pressed.emit()
	check_eq(flow.state, "map", "continua no mapa")


func test_escape_goes_back() -> void:
	var flow := _flow()
	flow.go("map")
	await _frames()
	var ev := InputEventAction.new()
	ev.action = "ui_cancel"
	ev.pressed = true
	flow._unhandled_input(ev)
	check_eq(flow.state, "port", "Esc volta do mapa ao porto")


func test_defeat_offers_retry_and_back_without_payment() -> void:
	var flow := _flow()
	var retried := [0]
	flow.retry_requested.connect(func() -> void: retried[0] += 1)
	flow.show_defeat()
	await _frames()
	var texts: Array = []
	for b in flow.screen.find_children("*", "Button", true, false):
		texts.append((b as Button).text)
	check_eq(texts, ["Repetir", "Voltar"], "só repetir e voltar")
	_press(flow, 0)
	check_eq(retried[0], 1, "repetir emitido")
	flow.show_defeat()
	await _frames()
	_press(flow, 1)
	check_eq(flow.state, "port", "voltar leva ao porto")


func test_reconnect_offers_retry_and_safe_return() -> void:
	var flow := _flow()
	var asked := [0]
	flow.reconnect_requested.connect(func() -> void: asked[0] += 1)
	flow.show_reconnect()
	await _frames()
	_press(flow, 0)
	check_eq(asked[0], 1, "reconexão pedida")
	_press(flow, 1)
	check_eq(flow.state, "port", "retorno seguro ao porto")


func test_reward_summary_event_opens_summary_with_sections() -> void:
	var flow := _flow()
	await _frames()
	bus.reward_summary.emit({"character": {"xp": 120}, "journal": "Altar das Marés", "pass": {"pontos": 3}})
	await _frames()
	check_eq(flow.state, "summary", "resumo aberto")
	var text := ""
	for l in flow.screen.find_children("*", "Label", true, false):
		text += (l as Label).text + "\n"
	for s in ["Personagem", "Diário", "Passe", "xp: 120", "Altar das Marés"]:
		check(text.contains(s), "resumo contém %s" % s)


func test_options_widgets_write_to_settings() -> void:
	var flow := _flow()
	flow.go("options")
	await _frames()
	var o := flow.screen as UiOptions
	(o.toggles["high_contrast"] as CheckButton).button_pressed = true
	check_eq(settings.get_value("high_contrast"), true, "alto contraste")
	(o.toggles["reduce_flashes"] as CheckButton).button_pressed = true
	check_eq(settings.get_value("reduce_flashes"), true, "menos flashes")
	(o.toggles["hold_to_toggle"] as CheckButton).button_pressed = true
	check_eq(settings.get_value("hold_to_toggle"), true, "alternar")
	(o.sliders["ui_scale"] as HSlider).value = 1.5
	check_near(settings.get_value("ui_scale"), 1.5, 0.001, "escala 150%")
	check_eq((o.sliders["ui_scale"] as HSlider).min_value, 0.8, "mínimo 80%")
	(o.sliders["camera_shake"] as HSlider).value = 0.0
	check_near(settings.get_value("camera_shake"), 0.0, 0.001, "tremor zero")
	check_eq(o.slider_labels["camera_shake"].text, "Zero", "rótulo do tremor zero")
	(o.sliders["volume_music"] as HSlider).value = 0.3
	check_near(settings.get_value("volume_music"), 0.3, 0.001, "volume da música")
	check(FileAccess.file_exists(settings.save_path), "salvou em arquivo")


func test_options_remap_by_keyboard() -> void:
	var flow := _flow()
	flow.go("options")
	await _frames()
	var o := flow.screen as UiOptions
	(o.remap_buttons["interact"] as Button).pressed.emit()
	check_eq(o.listening, "interact", "aguardando tecla")
	check_eq((o.remap_buttons["interact"] as Button).text, UiOptions.LISTENING_TEXT, "pede tecla")
	o._input(key_event(KEY_H))
	check_eq(o.listening, "", "terminou")
	check_eq((o.remap_buttons["interact"] as Button).text, "H", "botão mostra a nova tecla")
	(o.remap_buttons["interact"] as Button).pressed.emit()
	o._input(key_event(KEY_ESCAPE))
	check_eq((o.remap_buttons["interact"] as Button).text, "H", "Esc cancela sem mudar")
