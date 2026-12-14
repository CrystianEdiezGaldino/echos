extends UiTestCase
## Layout e comportamento novos dos menus: fundo com fallback, retratos, faixas e botões que
## acompanham o texto, telas dentro da área lógica em 150%, abas, halo do mapa e resumo agrupado.

const SCREEN_STATES := ["selection", "port", "map", "confirm", "summary", "defeat", "options"]
const LONG_TITLE := "Escolha seu personagem"
const SHORT_TITLE := "Ok"


func _flow() -> UiFlow:
	return add(UiFlow.new(bus)) as UiFlow


func _frames() -> void:
	await tree.process_frame
	await tree.process_frame


func test_backdrop_builds_with_fallback_when_art_is_missing() -> void:
	var backdrop := add(UiBackdrop.new()) as UiBackdrop
	await _frames()
	check_eq(backdrop.get_child_count(), 2, "base e vinheta")
	check(backdrop.get_child(0) is TextureRect, "camada base é TextureRect")
	check((backdrop.get_child(0) as TextureRect).texture != null, "fallback de degradê tem textura")


func test_portrait_uses_initial_when_image_is_missing() -> void:
	var portrait := add(UiPortrait.new()) as UiPortrait
	portrait.setup("ids-sem-retrato", "Aria", 120.0)
	check(portrait.texture == null, "sem retrato em disco, sem textura")
	check_eq(portrait.initial, "A", "inicial do nome")
	portrait.setup("", "", 120.0)
	check_eq(portrait.initial, "?", "sem nome, mostra interrogação")


func test_portrait_texture_matches_file_on_disk() -> void:
	var portrait := add(UiPortrait.new()) as UiPortrait
	portrait.setup("aria", "Aria", 120.0)
	var exists := ResourceLoader.exists(UiPortrait.portrait_path("aria"))
	check_eq(portrait.texture != null, exists, "textura só quando o arquivo existe")


func test_ribbon_grows_with_long_title() -> void:
	var long_width := UiScreen.ribbon_width_for(LONG_TITLE)
	var short_width := UiScreen.ribbon_width_for(SHORT_TITLE)
	check(long_width > short_width, "faixa com título longo é mais larga")
	var text_w := UiTheme.serif_font().get_string_size(LONG_TITLE, HORIZONTAL_ALIGNMENT_LEFT, -1, UiTheme.MENU_TITLE_SIZE).x
	check(long_width * UiScreen.RIBBON_PLATE_RATIO >= text_w + UiScreen.RIBBON_PLATE_PAD - 0.5,
		"o texto cabe na placa central da faixa")


func test_button_width_follows_text() -> void:
	var label := "Trocar personagem"
	check(UiScreen.button_min_width(label) >= UiScreen.button_text_width(label), "botão acompanha o texto")
	check(UiScreen.button_min_width(label) >= UiScreen.BUTTON_SIZE.x, "nunca abaixo do mínimo")
	check(UiScreen.BUTTON_SIZE.y >= 56.0, "altura de pelo menos 56 px")


func test_screens_fit_logical_area_at_150_percent() -> void:
	var settings_node := UiTheme.settings_node()
	settings_node.set_value("ui_scale", 1.5)
	var flow := _flow()
	for st in SCREEN_STATES:
		flow.go(st)
		await _frames()
		await _frames()
		var panel := flow.screen.panel
		check(panel.size.x <= flow.size.x, "%s cabe na largura a 150%%" % st)
		check(panel.size.y <= flow.size.y, "%s cabe na altura a 150%%" % st)


func test_selection_cards_take_focus_and_show_portraits() -> void:
	var flow := _flow()
	await _frames()
	check(flow.screen.first_focus is UiCharacterCard, "primeiro foco é um cartão")
	var portraits := 0
	for n in flow.screen.find_children("*", "", true, false):
		if n is UiPortrait:
			portraits += 1
	check_eq(portraits, UiFlow.CHARACTERS.size(), "um retrato por personagem")


func test_map_halo_marks_only_the_selected_pin() -> void:
	var flow := _flow()
	flow.go("map")
	await _frames()
	var map := flow.screen as UiMapScreen
	map.pins["shell_coast"].pressed.emit()
	check(map.halos["shell_coast"].visible, "halo no pino escolhido")
	check(not map.halos["temple_tides"].visible, "sem halo nos outros pinos")


func test_options_tabs_show_one_page_at_a_time() -> void:
	var flow := _flow()
	flow.go("options")
	await _frames()
	var o := flow.screen as UiOptions
	(o.tabs[1] as Button).pressed.emit()
	check(o.pages[1].visible, "aba Áudio visível")
	check(not o.pages[0].visible, "aba Acessibilidade oculta")
	check(o.sliders.has("volume_music"), "controles de áudio existem na aba")


func test_summary_groups_unchanged_sections() -> void:
	var flow := _flow()
	flow.show_summary({"journal": "Altar das Marés"})
	await _frames()
	var texts := PackedStringArray()
	for l in flow.screen.find_children("*", "Label", true, false):
		texts.append((l as Label).text)
	var joined := "\n".join(texts)
	check(joined.contains("Sem alterações: Personagem, Passe, Conta."), "seções sem mudança em uma linha")
	check(not joined.contains("Sem alterações.\n"), "não repete a frase por seção")


func test_confirm_shows_default_party_without_group() -> void:
	var flow := _flow()
	flow.go("confirm")
	await _frames()
	var portraits := 0
	for n in flow.screen.find_children("*", "", true, false):
		if n is UiPortrait:
			portraits += 1
	check_eq(portraits, 1, "sem grupo, mostra só o personagem")
