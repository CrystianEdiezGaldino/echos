class_name StorePage
extends HBoxContainer
## Aba "Loja": cartões dos produtos (setas navegam), prévia no avatar ou em combate,
## peças incluídas, preço final em reais e estado. Tudo navegável por teclado.

var session: StoreSession
var cards: Array[Button] = []
var buy_button: Button
var confirm_button: Button
var back_button: Button
var sim_confirm_button: Button
var sim_cancel_button: Button
var sim_refund_button: Button
var equip_button: Button
var preview: StorePreview
var selected_id := ""
var _view: Array = []
var _asking := false
var _detail_title: Label
var _detail_text: Label
var _price_label: Label
var _state_label: Label
var _cards_box: VBoxContainer
var _mode_group := ButtonGroup.new()


func _init(store_session: StoreSession) -> void:
	session = store_session
	add_theme_constant_override("separation", 28)
	_cards_box = VBoxContainer.new()
	_cards_box.add_theme_constant_override("separation", 14)
	_cards_box.custom_minimum_size = Vector2(560, 0)
	add_child(_cards_box)
	add_child(_build_detail())
	session.changed.connect(refresh)
	refresh()


func _build_detail() -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview = StorePreview.new()
	col.add_child(preview)
	var modes := HBoxContainer.new()
	col.add_child(modes)
	_mode_button(modes, "No meu avatar", StorePreview.MODE_AVATAR)
	_mode_button(modes, "Em combate", StorePreview.MODE_COMBAT)
	_detail_title = Label.new()
	_detail_title.theme_type_variation = "TitleLabel"
	col.add_child(_detail_title)
	_detail_text = Label.new()
	_detail_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_text.custom_minimum_size = Vector2(520, 0)
	col.add_child(_detail_text)
	_price_label = Label.new()
	_price_label.theme_type_variation = "TitleLabel"
	col.add_child(_price_label)
	_state_label = Label.new()
	col.add_child(_state_label)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	col.add_child(actions)
	buy_button = _action(actions, "Comprar", _on_buy)
	confirm_button = _action(actions, "Confirmar compra", _on_confirm)
	back_button = _action(actions, "Voltar", _on_back)
	equip_button = _action(actions, "Equipar", _on_equip)
	sim_confirm_button = _action(actions, "Simular: plataforma confirma", _on_sim_confirm)
	sim_cancel_button = _action(actions, "Simular: cancelar", _on_sim_cancel)
	sim_refund_button = _action(actions, "Simular: estorno", _on_sim_refund)
	return col


func _mode_button(parent: Control, text: String, mode: String) -> void:
	var b := Button.new()
	b.text = text
	b.toggle_mode = true
	b.button_group = _mode_group
	b.button_pressed = mode == StorePreview.MODE_AVATAR
	b.pressed.connect(func() -> void: preview.set_mode(mode))
	parent.add_child(b)


func _action(parent: Control, text: String, callback: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.pressed.connect(callback)
	parent.add_child(b)
	return b


## Reconstrói cartões e detalhes a partir do servidor.
func refresh() -> void:
	_view = session.service.catalog_view(session.account_id)
	if selected_id == "" and not _view.is_empty():
		selected_id = String(_view[0]["id"])
	_rebuild_cards()
	_update_detail()


func _rebuild_cards() -> void:
	var had_focus := false
	for c in cards:
		had_focus = had_focus or c.has_focus()
		c.queue_free()
	cards.clear()
	for v: Dictionary in _view:
		var b := Button.new()
		b.custom_minimum_size = Vector2(560, 120)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.text = "%s\n%s   ·   %s" % [v["name"], v["price_text"], StoreSession.state_text(String(v["state"]), bool(v["equipped"]))]
		var id := String(v["id"])
		b.focus_entered.connect(_select.bind(id))
		b.pressed.connect(_select.bind(id))
		_cards_box.add_child(b)
		cards.append(b)
		if id == selected_id and had_focus:
			b.grab_focus.call_deferred()


func _select(id: String) -> void:
	if id == selected_id:
		return
	selected_id = id
	_asking = false
	_update_detail()


func current() -> Dictionary:
	for v: Dictionary in _view:
		if v["id"] == selected_id:
			return v
	return {}


func _update_detail() -> void:
	var v := current()
	preview.set_item(v)
	if v.is_empty():
		return
	var state := String(v["state"])
	_detail_title.text = String(v["name"])
	_detail_text.text = "%s\nIncluído: %s" % [v["description"], ", ".join(PackedStringArray(v["includes"]))]
	_price_label.text = "Preço final: %s" % v["price_text"]
	_state_label.text = "Conta %s · %s" % [session.account_id, StoreSession.state_text(state, bool(v["equipped"]))]
	if _asking and state == "available":
		_state_label.text = "Confirmar %s na conta %s?" % [v["price_text"], session.account_id]
	elif session.message != "":
		_state_label.text += "\n" + session.message
	buy_button.visible = state == "available" and not _asking
	confirm_button.visible = _asking and state == "available"
	back_button.visible = confirm_button.visible
	equip_button.visible = state == "owned"
	equip_button.text = "Remover do visual" if bool(v["equipped"]) else "Equipar"
	sim_confirm_button.visible = state == "verifying"
	sim_cancel_button.visible = state == "verifying"
	sim_refund_button.visible = state == "owned"


func _on_buy() -> void:
	_asking = true
	_update_detail()
	confirm_button.grab_focus.call_deferred()


func _on_back() -> void:
	_asking = false
	_update_detail()
	buy_button.grab_focus.call_deferred()


func _on_confirm() -> void:
	_asking = false
	session.buy(selected_id)
	sim_confirm_button.grab_focus.call_deferred()


func _on_equip() -> void:
	session.toggle_equip(selected_id)


func _on_sim_confirm() -> void:
	session.platform_confirms(selected_id)
	equip_button.grab_focus.call_deferred()


func _on_sim_cancel() -> void:
	session.platform_cancels(selected_id)


func _on_sim_refund() -> void:
	session.platform_refunds(selected_id)
