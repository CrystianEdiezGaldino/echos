extends TestCase
## Telas da loja e do passe: fluxo de compra por botões, abas por teclado, medalhas.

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


func test_store_page_lists_three_products_all_focusable() -> void:
	_open()
	await tree.process_frame
	var cards := _view.store_page.cards
	check_eq(cards.size(), 3, "três produtos")
	for c in cards:
		check(c.focus_mode == Control.FOCUS_ALL, "cartão focável por teclado")
	check(cards[0].summary().contains("R$ 4,90"), "preço final no cartão")
	check(cards[0].summary().contains("Disponível"), "estado no cartão")


func test_purchase_flow_through_buttons_shows_verifying_then_owned() -> void:
	_open()
	await tree.process_frame
	var page := _view.store_page
	page.buy_button.pressed.emit()
	check(page.confirm_button.visible, "pede confirmação com preço")
	page.confirm_button.pressed.emit()
	await tree.process_frame
	check(page.cards[0].summary().contains("Verificando pagamento"), "cartão em verificação")
	check(page.sim_confirm_button.visible, "ação da plataforma simulada visível")
	page.sim_confirm_button.pressed.emit()
	await tree.process_frame
	check(page.cards[0].summary().contains("Possuído"), "possuído após entrega")
	check(not page.buy_button.visible, "sem comprar de novo")
	page.equip_button.pressed.emit()
	await tree.process_frame
	check(page.cards[0].summary().contains("Equipado"), "equipado")


func test_keyboard_switches_tabs() -> void:
	_open()
	await tree.process_frame
	check_eq(_view.current_tab(), StoreView.TAB_STORE, "começa na loja")
	var ev := InputEventKey.new()
	ev.keycode = KEY_PAGEDOWN
	ev.pressed = true
	_view._unhandled_input(ev)
	check_eq(_view.current_tab(), StoreView.TAB_PASS, "PageDown abre o passe")
	check(_view.pass_page.visible and not _view.store_page.visible, "só uma aba visível")


func test_pass_page_shows_nine_medals_per_track_with_states() -> void:
	_open()
	_session.service.passe.add_xp("acc1", 2000, "x")
	_view.show_tab(StoreView.TAB_PASS)
	await tree.process_frame
	_view.pass_page.page = 0
	_view.pass_page.refresh()
	await tree.process_frame
	check_eq(_view.pass_page.medals.size(), 18, "9 gratuitos + 9 premium")
	var tooltips: Array[String] = []
	for m in _view.pass_page.medals:
		tooltips.append(m.tooltip_text)
	check(tooltips[0].contains("Resgatada"), "gratuito resgatado")
	check(tooltips[9].contains("Alcançada"), "premium alcançado")
	check(tooltips[2].contains("Bloqueada"), "patamar 3 bloqueado")


func test_disabled_store_shows_unavailable_and_no_buy_button() -> void:
	_open(false)
	await tree.process_frame
	check(_view.store_page.cards[0].summary().contains("Loja indisponível"), "indisponível")
	check(not _view.store_page.buy_button.visible, "sem botão de compra")
	check(_view._banner.text.contains("Loja desligada"), "aviso de loja desligada")
