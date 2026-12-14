extends TestCase
## UX da Loja e do Passe: alvos de toque de 44 px ou mais, foco por teclado em todo botão,
## aba ativa mais forte que a inativa, "Fechar" separado das abas, estados das medalhas e resumo do cartão.

const MIN_TARGET := 44.0

var _view: StoreView
var _session: StoreSession


func _open(enabled: bool = true) -> void:
	var svc := StoreTestUtil.make(StoreTestUtil.new_dir())
	svc.ctx.enabled = enabled
	_session = StoreSession.new(svc, "acc1")
	_view = StoreView.new(_session)
	tree.root.add_child(_view)


func after_each() -> void:
	if _view != null:
		_view.queue_free()


func _buttons(node: Node, out: Array[Button]) -> Array[Button]:
	if node is Button:
		out.append(node as Button)
	for child in node.get_children():
		_buttons(child, out)
	return out


func test_every_button_is_at_least_44_px_and_focusable() -> void:
	_open()
	_session.service.passe.add_xp("acc1", 2000, "x")
	_view.show_tab(StoreView.TAB_PASS)
	await tree.process_frame
	var all := _buttons(_view, [] as Array[Button])
	check(all.size() > 20, "a tela tem os botões esperados")
	for b in all:
		check(b.custom_minimum_size.y >= MIN_TARGET, "altura mínima de 44 px: %s" % b.name)
		check(b.focus_mode != Control.FOCUS_NONE, "focável por teclado: %s" % b.name)


func test_active_tab_is_the_strongest_one() -> void:
	_open()
	await tree.process_frame
	var active := _view.tab_store.get_theme_color("font_color")
	var inactive := _view.tab_pass.get_theme_color("font_color")
	check(active.a > inactive.a, "aba ativa com texto mais forte que a inativa")
	check(_view.tab_store.custom_minimum_size.y > _view.tab_pass.custom_minimum_size.y, "aba ativa levemente maior")
	_view.show_tab(StoreView.TAB_PASS)
	await tree.process_frame
	check(_view.tab_pass.get_theme_color("font_color").a > _view.tab_store.get_theme_color("font_color").a, "a troca de aba inverte o destaque")


func test_close_button_sits_right_of_the_tabs() -> void:
	_open()
	await tree.process_frame
	var row := _view.tab_store.get_parent()
	var close: Button = null
	for child in row.get_children():
		if child is Button and (child as Button).text.begins_with("Fechar"):
			close = child as Button
	check(close != null, "botão Fechar existe na linha das abas")
	if close == null:
		return
	check(close.get_index() > _view.tab_pass.get_index(), "Fechar fica depois das abas")
	check(close.get_index() == row.get_child_count() - 1, "Fechar é o último, à direita")


func test_medal_states_are_distinct_and_premium_without_pass_is_marked() -> void:
	var locked := PassMedal.look_of({"state": "locked"}, false, false)
	var reached := PassMedal.look_of({"state": "reached"}, false, false)
	var claimed := PassMedal.look_of({"state": "claimed"}, false, false)
	var premium_no_pass := PassMedal.look_of({"state": "reached"}, true, false)
	var premium_with_pass := PassMedal.look_of({"state": "reached"}, true, true)
	check_eq(locked["word"], "Bloqueada", "bloqueada")
	check_eq(reached["word"], "Alcançada", "alcançada")
	check_eq(claimed["badge"], "pronto.png", "resgatada leva selo de pronto")
	check(not bool(locked["veil"]) and not bool(reached["veil"]), "gratuito não tem véu")
	check(bool(premium_no_pass["veil"]), "premium sem passe tem véu")
	check_eq(premium_no_pass["badge"], "cadeado.png", "premium sem passe leva cadeado")
	check_eq(premium_no_pass["word"], "Sem passe", "premium sem passe tem palavra própria")
	check(not bool(premium_with_pass["veil"]) and premium_with_pass["badge"] == "", "com passe, premium alcançado sem véu")


func test_chosen_card_follows_the_selection() -> void:
	_open()
	await tree.process_frame
	var cards := _view.store_page.cards
	check(cards[0].is_chosen(), "primeiro item começa escolhido")
	cards[2].pressed.emit()
	check(not cards[0].is_chosen(), "o item antigo deixa de ser o escolhido")
	check(cards[2].is_chosen(), "o item tocado passa a ser o escolhido")


func test_card_summary_has_name_price_and_state_separately() -> void:
	_open()
	await tree.process_frame
	var card := _view.store_page.cards[1]
	check(card.summary().begins_with("Traje de cartógrafo"), "nome primeiro")
	check(card.summary().contains("R$ 29,90"), "preço final")
	check(card.summary().contains("Disponível"), "estado")


func test_disabled_store_keeps_the_simulated_notice_readable_in_footer() -> void:
	_open(false)
	await tree.process_frame
	check(_view._banner.text.contains("Loja desligada"), "aviso de loja desligada no rodapé")
	check(_view._banner.get_parent() is PanelContainer, "aviso dentro de faixa")
	check(_view._banner.get_theme_font_size("font_size") >= 20, "aviso com letra de 20 px ou mais")


func test_primary_purchase_button_is_larger_than_secondary() -> void:
	_open()
	await tree.process_frame
	var page := _view.store_page
	check(page.buy_button.custom_minimum_size.y > page.back_button.custom_minimum_size.y, "comprar é a ação principal")
	check(page.buy_button.custom_minimum_size.y >= 72.0, "comprar tem altura de 72 px")
