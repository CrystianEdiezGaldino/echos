extends UiTestCase
## Cada widget do HUD responde aos sinais do EventBus.


func _bound(w: UiBusWidget) -> Variant:
	add(w)
	w.bind(bus)
	return w


func test_interact_prompt_shows_action_and_target_name() -> void:
	var p: UiInteractPrompt = _bound(UiInteractPrompt.new())
	check(not p.visible, "prompt começa oculto")
	bus.interact_target_changed.emit("altar_1", "Ativar altar", "Altar das Marés")
	check(p.visible, "prompt aparece com alvo")
	check_eq(p.action_label.text, "Ativar altar", "ação")
	check_eq(p.name_label.text, "Altar das Marés", "nome do alvo")
	check_eq(p.key_label.text, "E", "tecla padrão")
	bus.interact_target_changed.emit("", "", "")
	check(not p.visible, "prompt some sem alvo")


func test_interact_prompt_progress_and_cancel_notice() -> void:
	var p: UiInteractPrompt = _bound(UiInteractPrompt.new())
	bus.interact_target_changed.emit("rev", "Reanimar", "Bram")
	bus.interact_progress.emit("rev", 0.5)
	check(p.progress.visible, "barra de progresso visível")
	check_near(p.progress.fraction(), 0.5, 0.001, "progresso")
	bus.interact_progress.emit("rev", -1.0)
	check(not p.progress.visible, "progresso some ao cancelar")
	check_eq(p.notice_label.text, UiInteractPrompt.CANCEL_TEXT, "explica a interrupção")
	p.tick(UiInteractPrompt.NOTICE_SECONDS + 0.1)
	check(not p.notice_label.visible, "aviso expira")


func test_echo_widget_three_results_have_distinct_text_and_shape() -> void:
	var w: UiEchoWidget = _bound(UiEchoWidget.new())
	var texts := {}
	var shapes := {}
	for r in ["no_history", "blocked", "confirmed"]:
		bus.echo_result.emit("", r)
		texts[w.state_label.text] = true
		shapes[w.state_icon.kind] = true
		check(w.state_icon.visible, "ícone de estado visível para %s" % r)
	check_eq(texts.size(), 3, "três textos diferentes")
	check_eq(shapes.size(), 3, "três formas diferentes")
	check_eq(UiEchoWidget.RESULT_TEXTS["no_history"], "Sem histórico", "texto sem histórico")
	check_eq(UiEchoWidget.RESULT_TEXTS["blocked"], "Caminho bloqueado", "texto bloqueado")
	check_eq(UiEchoWidget.RESULT_TEXTS["confirmed"], "Eco confirmado", "texto confirmado")


func test_echo_widget_charges_history_and_return_to_ready() -> void:
	var w: UiEchoWidget = _bound(UiEchoWidget.new())
	bus.echo_state_changed.emit("p1", 2, 3.0, false)
	check_eq(w.charges, 2, "duas cargas")
	check_near(w.history_fraction(), 0.75, 0.001, "histórico de 3 s em 4 s")
	check_eq(w.lit_dots(), 3, "três pontos acesos")
	check_eq(w.state_label.text, UiEchoWidget.READY_TEXT, "pronto")
	bus.echo_result.emit("p1", "blocked")
	check_eq(w.state_label.text, "Caminho bloqueado", "bloqueado")
	w.tick(UiEchoWidget.RESULT_SECONDS + 0.1)
	check_eq(w.state_label.text, UiEchoWidget.READY_TEXT, "volta ao normal")
	bus.echo_state_changed.emit("p1", 0, 0.0, false)
	check_eq(w.state_label.text, UiEchoWidget.NO_CHARGES_TEXT, "sem cargas")


func test_echo_widget_ignores_other_players() -> void:
	var w: UiEchoWidget = _bound(UiEchoWidget.new())
	bus.local_player_ready.emit("p1", null)
	bus.echo_state_changed.emit("p2", 2, 4.0, false)
	check_eq(w.charges, 0, "estado de outro jogador ignorado")


func test_signal_legend_lists_three_signals() -> void:
	var l: UiSignalLegend = add(UiSignalLegend.new())
	check_eq(l.entry_texts().size(), 3, "três entradas")
	check_eq(l.entry_texts()[0], "Eco", "eco")
	check_eq(l.entry_texts()[1], "Tempo", "tempo")
	check_eq(l.entry_texts()[2], "Perigo", "perigo")


func test_status_panel_local_team_and_downed() -> void:
	var s: UiStatusPanel = _bound(UiStatusPanel.new())
	bus.local_player_ready.emit("p1", null)
	bus.player_stats_changed.emit("p1", {"name": "Aria", "hp": 214, "hp_max": 300, "mana": 62, "mana_max": 100})
	check_eq(s.hp_meter.text, "PV 214/300", "PV numérico")
	check_eq(s.mana_meter.text, "Mana 62/100", "mana numérica")
	if UiHudArt.portrait("aria") != null:
		check(s.portrait.get_child(0).visible and s.portrait.text == "", "retrato pintado no lugar da inicial")
	else:
		check_eq(s.portrait.text, "A", "sem retrato pintado, fica a inicial")
	bus.player_stats_changed.emit("p2", {"name": "Bram", "hp": 300, "hp_max": 300})
	check_eq(s.member_ids().size(), 1, "aliado na equipe")
	bus.player_downed.emit("p1", 12.0)
	check(s.state_label.get_parent().visible, "estado caído visível")
	check(s.state_label.text.contains("12"), "contagem do caído")
	bus.player_revived.emit("p1")
	check(not s.state_label.get_parent().visible, "reanimado some")
	bus.player_downed.emit("p2", 5.0)
	check(s._team_rows["p2"]["label"].text.contains("caído"), "aliado caído marcado")


func test_objective_panel_text() -> void:
	var o: UiObjectivePanel = _bound(UiObjectivePanel.new())
	bus.objective_changed.emit("Ative os altares · 2/3")
	check(o.visible and o.label.text.contains("2/3"), "objetivo exibido")
	bus.objective_changed.emit("")
	check(not o.visible, "objetivo vazio oculta")


func test_top_center_timer_bell_and_boss() -> void:
	var t: UiTopCenter = _bound(UiTopCenter.new())
	bus.expedition_timer_changed.emit(272.0)
	check_eq(t.time_label.text, "04:32", "tempo")
	check(not t.bell_visible(), "sem sino acima de 30 s")
	bus.expedition_timer_changed.emit(30.0)
	check(t.bell_visible(), "sino aos 30 s")
	check(t.bell_label.text.contains("30 s"), "legenda do sino")
	bus.expedition_timer_warning.emit(120.0)
	check_eq(t.caption_label.text, "Faltam 2 min", "aviso de 2 min")
	t.tick(UiTopCenter.WARNING_CAPTION_SECONDS + 0.1)
	check(not t.caption_label.visible, "aviso expira")
	bus.boss_state_changed.emit("b", "Guardião", 1800, 2400, 2)
	check(t.boss_visible(), "chefe visível")
	check_eq(t.boss_meter.text, "1800/2400", "PV do chefe")
	check_eq(t.boss_phase.text, "Fase 2", "fase")
	bus.boss_state_changed.emit("b", "Guardião", 0, 2400, 2)
	check(not t.boss_visible(), "chefe derrotado some")


func test_danger_banner_shows_and_clears() -> void:
	var d: UiDangerBanner = _bound(UiDangerBanner.new())
	bus.danger_warning.emit("w1", "Investida", {"shape": "rect"}, 3.0)
	check(d.visible and d.label.text.contains("Investida"), "perigo exibido com texto")
	bus.danger_cleared.emit("w1")
	check(not d.visible, "perigo limpo")
	bus.danger_warning.emit("w2", "Onda", {}, 1.0)
	d.tick(1.5)
	check(not d.visible, "perigo expira pela duração")


func test_ability_bar_cooldowns_and_awaken_ready() -> void:
	var a: UiAbilityBar = _bound(UiAbilityBar.new())
	bus.ability_cooldowns_changed.emit("p1", {"q": 0.0, "r": 3.4, "f": 12.0, "ability_c": 0.0, "awaken": 20.0})
	check_eq(a.cooldown_text("q"), "", "Q pronta sem número")
	check_eq(a.cooldown_text("r"), "3.4", "R com décimo")
	check_eq(a.cooldown_text("f"), "12", "F inteiro")
	check(not a.t_ready, "T ainda carregando")
	check_eq(a.slot_node("q").key_text, "Q", "tecla Q")
	bus.ability_cooldowns_changed.emit("p1", {"t": 0.0})
	check(a.t_ready and a.slot_node("t").expanded, "T expande quando pronta")


func test_ability_bar_icons_follow_affinity_and_art_exists() -> void:
	var a: UiAbilityBar = _bound(UiAbilityBar.new())
	check_eq(a.slot_node("q").icon, "mare-arco", "Maré por padrão")
	a.set_affinity("brasa")
	check_eq(a.slot_node("c").icon, "brasa-estopim", "Brasa no C")
	for aff in UiSkillArt.ICONS.keys():
		for slot in ["q", "r", "f", "c"]:
			check(UiSkillArt.icon_texture(UiSkillArt.icon_name(aff, slot)) != null, "ícone %s %s" % [aff, slot])
	for piece in ["tecnicas-painel", "tecnica-espaco", "tecnica-moldura", "tecnica-recarga", "tecla-placa",
			"despertar-pronto", "despertar-carregando", "eco-icone", "eco-carga-cheia", "eco-carga-vazia",
			"eco-ponto-aceso", "eco-ponto-apagado"]:
		check(UiSkillArt.hud_texture(piece) != null, "peça %s" % piece)


func test_cooldown_veil_starts_at_noon_and_turns_clockwise() -> void:
	var quarter := UiSkillArt.veil_points(0.25)
	check_eq(quarter[0], Vector2.ZERO, "leque parte do centro")
	check(quarter[1].is_equal_approx(Vector2(0, -0.5)), "começa nas 12 h")
	check(quarter[quarter.size() - 1].is_equal_approx(Vector2(0.5, 0)), "um quarto termina nas 3 h")
	var corner := false
	for p in quarter:
		corner = corner or p.is_equal_approx(Vector2(0.5, -0.5))
	check(corner, "inclui o canto de cima à direita")
	var a: UiAbilityBar = _bound(UiAbilityBar.new())
	bus.ability_cooldowns_changed.emit("p1", {"r": 8.0})
	bus.ability_cooldowns_changed.emit("p1", {"r": 2.0})
	check_near(a.slot_node("r").cooldown_fraction(), 0.25, 0.001, "véu cobre o que falta")


func test_stamina_bar_only_while_spending() -> void:
	var s: UiStaminaBar = _bound(UiStaminaBar.new())
	check(not s.visible, "oculto de início")
	bus.player_stats_changed.emit("p1", {"stamina": 40, "stamina_max": 100})
	check(s.visible, "visível ao gastar")
	bus.player_stats_changed.emit("p1", {"stamina": 100, "stamina_max": 100})
	s.tick(UiStaminaBar.HIDE_DELAY + 0.1)
	check(not s.visible, "some depois de encher")


func test_subtitles_direction_and_setting() -> void:
	var s: UiSubtitles = _bound(UiSubtitles.new())
	bus.subtitle.emit("Sino à direita", Vector3.RIGHT, 2.0)
	check(s.visible and s.label.text.begins_with(">>"), "direita")
	bus.subtitle.emit("Passos", Vector3.LEFT, 2.0)
	check(s.label.text.begins_with("<<"), "esquerda")
	bus.subtitle.emit("Voz", Vector3.ZERO, 2.0)
	check_eq(s.label.text, "Voz", "sem direção")
	s.tick(3.0)
	check(not s.visible, "legenda expira")
	settings.set_value("subtitles", false)
	bus.subtitle.emit("Oculta", Vector3.ZERO, 2.0)
	check(not s.visible, "legendas desligadas")


func test_offscreen_marker_clamps_to_edge() -> void:
	var area := Vector2(1280, 720)
	var inside := UiOffscreenMarkers.compute_marker(Vector2(600, 300), false, area, 28.0)
	check(not inside["visible"], "dentro da tela não marca")
	var right := UiOffscreenMarkers.compute_marker(Vector2(2000, 360), false, area, 28.0)
	check(right["visible"], "fora da tela marca")
	check_near((right["pos"] as Vector2).x, area.x - 28.0, 0.5, "borda direita")
	check_near(right["angle"], 0.0, 0.01, "seta para a direita")
	var behind := UiOffscreenMarkers.compute_marker(Vector2(640, 100), true, area, 28.0)
	check(behind["visible"], "atrás da câmera marca")
	check_near((behind["pos"] as Vector2).y, area.y - 28.0, 0.5, "atrás aponta para baixo")


func test_minimap_orientation_rotates_offsets() -> void:
	var m: UiMinimap = add(UiMinimap.new())
	m.size = Vector2(150, 150)
	var ahead := m.to_map(Vector2(0, -10))
	check(ahead.y < 0.0 and absf(ahead.x) < 0.01, "frente padrão = cima")
	m.set_orientation(Vector2(0, -1), Vector2(1, 0))  # câmera olhando para +X
	var east := m.to_map(Vector2(10, 0))
	check(east.y < 0.0, "leste fica à frente quando a câmera olha para leste")


func test_ui_sfx_buttons_toggles_tabs_and_sliders_play_the_right_sound() -> void:
	var heard: Array[String] = []
	UiSfx.reset()
	UiSfx.sink = func(cue: String) -> void: heard.append(cue)
	var root := UiRoot.new()
	add(root)
	var button := Button.new()
	var toggle := CheckButton.new()
	var group := ButtonGroup.new()
	var tab := Button.new()
	tab.toggle_mode = true
	tab.button_group = group
	var slider := HSlider.new()
	for c in [button, toggle, tab, slider]:
		root.add_child(c)
	button.pressed.emit()
	UiSfx.reset()
	toggle.button_pressed = true
	UiSfx.reset()
	tab.pressed.emit()
	UiSfx.reset()
	slider.value = 30.0
	UiSfx.sink = Callable()
	check_eq(heard, ["clique", "alternador-liga", "aba", "deslizante"] as Array[String], "sons na ordem")


func test_ui_sfx_quiets_hover_right_after_a_click_and_never_wires_twice() -> void:
	var heard: Array[String] = []
	UiSfx.reset()
	UiSfx.sink = func(cue: String) -> void: heard.append(cue)
	var root := UiRoot.new()
	add(root)
	var button := Button.new()
	root.add_child(button)
	UiSfx.watch(root)
	button.pressed.emit()
	button.mouse_entered.emit()
	UiSfx.play("pagina")
	UiSfx.sink = Callable()
	check_eq(heard, ["clique"] as Array[String], "um clique só, sem foco nem página logo depois")
	for cue in ["clique", "foco", "aba", "pagina", "voltar", "painel-fechar",
			"alternador-liga", "alternador-desliga", "deslizante"]:
		check(AudioCues.UI_CUES.has(cue), "som de interface %s existe no áudio" % cue)
