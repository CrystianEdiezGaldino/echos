extends UiTestCase
## Settings: remapeamento, limites, persistência.


func test_rebind_changes_input_map_and_swaps_conflicts() -> void:
	check(settings.rebind("interact", key_event(KEY_G)), "rebind aceito")
	check(InputMap.action_has_event("interact", key_event(KEY_G)), "InputMap atualizado")
	check_eq(UiKeys.label("interact"), "G", "rótulo reflete")
	check(settings.rebind("echo", key_event(KEY_G)), "tomar tecla de outra ação")
	check_eq(UiKeys.label("echo"), "G", "eco agora usa G")
	check_eq(UiKeys.label("interact"), "V", "interagir recebeu a tecla antiga do eco")


func test_rebind_accepts_mouse_and_rejects_unknown_action() -> void:
	var mb := InputEventMouseButton.new()
	mb.button_index = MOUSE_BUTTON_MIDDLE
	check(settings.rebind("guard", mb), "mouse aceito")
	check_eq(UiKeys.label("guard"), "Mouse M", "rótulo do mouse")
	check(not settings.rebind("nao_existe", key_event(KEY_H)), "ação inválida recusada")


func test_reset_bindings_restores_defaults() -> void:
	settings.rebind("dodge", key_event(KEY_Z))
	settings.reset_bindings()
	check_eq(UiKeys.label("dodge"), "Shift", "padrão volta (rolamento no Shift; Espaço é o pulo)")
	check_eq((settings.values["bindings"] as Dictionary).size(), 0, "sem remapeamentos guardados")


func test_ui_scale_is_clamped() -> void:
	settings.set_value("ui_scale", 2.0)
	check_near(settings.get_value("ui_scale"), 1.5, 0.001, "máximo 150%")
	settings.set_value("ui_scale", 0.1)
	check_near(settings.get_value("ui_scale"), 0.8, 0.001, "mínimo 80%")


func test_save_and_load_roundtrip_keeps_bindings() -> void:
	settings.set_value("camera_shake", 0.0)
	settings.set_value("high_contrast", true)
	settings.rebind("dodge", key_event(KEY_Z))
	settings.save_settings()
	settings.values["camera_shake"] = 1.0
	settings.values["high_contrast"] = false
	settings.reset_bindings()
	settings.load_settings()
	check_near(settings.get_value("camera_shake"), 0.0, 0.001, "tremor zero salvo")
	check_eq(settings.get_value("high_contrast"), true, "alto contraste salvo")
	check_eq(UiKeys.label("dodge"), "Z", "remapeamento recarregado")


func test_existing_keys_and_changed_signal_preserved() -> void:
	for key in ["ui_scale", "high_contrast", "reduce_flashes", "reduce_camera_motion", "camera_shake",
			"hold_to_toggle", "paper_grain", "sepia_outline", "volume_music", "volume_voice", "volume_sfx", "subtitles"]:
		check(settings.values.has(key), "chave %s" % key)
	var got: Array = []
	settings.changed.connect(func(k: String, v: Variant) -> void: got.append([k, v]))
	settings.set_value("subtitles", false)
	check_eq(got.size(), 1, "emitiu changed")
