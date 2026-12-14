class_name StorePage
extends HBoxContainer
## Aba "Loja": cartões dos produtos (setas navegam), prévia no avatar ou em combate e detalhe em
## blocos: título, descrição, peças incluídas, preço final em destaque e conta com o estado.
## A ação principal é grande; as secundárias e as de simulação ficam menores.

const COLUMN_GAP := 28
const CARDS_GAP := 14
const CARDS_WIDTH := 560
const DETAIL_GAP := 12
const DESCRIPTION_WIDTH := 640
const MODE_GAP := 12
const MODE_WIDTH := 250.0
const PRICE_CAPTION := "Preço final"
const INCLUDES_PREFIX := "Inclui: "
const CARDS_HINT := "Escolha um item para ver a prévia e o preço final. As setas navegam; Enter escolhe."

var session: StoreSession
var cards: Array[StoreCard] = []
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
var _cards_box: VBoxContainer
var _hint: Control
var _title: Label
var _description: Label
var _includes: Label
var _price_label: Label
var _state_label: Label
var _message: Label
var _mode_group := ButtonGroup.new()


func _init(store_session: StoreSession) -> void:
	session = store_session
	add_theme_constant_override("separation", COLUMN_GAP)
	_cards_box = VBoxContainer.new()
	_cards_box.add_theme_constant_override("separation", CARDS_GAP)
	_cards_box.custom_minimum_size = Vector2(CARDS_WIDTH, 0)
	add_child(_cards_box)
	_hint = _build_hint()
	_cards_box.add_child(_hint)
	add_child(_build_detail())
	session.changed.connect(refresh)
	refresh()


func _build_hint() -> Control:
	var hint := StoreStyle.label(CARDS_HINT, StoreStyle.SIZE_SMALL, StoreStyle.INK)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hint.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	return hint


func _build_detail() -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", DETAIL_GAP)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview = StorePreview.new()
	col.add_child(preview)
	col.add_child(_build_modes())
	col.add_child(_build_info())
	col.add_child(_build_price())
	col.add_child(_build_actions())
	return col


func _build_modes() -> Control:
	var modes := HBoxContainer.new()
	modes.add_theme_constant_override("separation", MODE_GAP)
	_mode_button(modes, "No meu avatar", StorePreview.MODE_AVATAR)
	_mode_button(modes, "Em combate", StorePreview.MODE_COMBAT)
	return modes


func _mode_button(parent: Control, text_value: String, mode: String) -> void:
	var b := Button.new()
	b.text = text_value
	b.toggle_mode = true
	b.button_group = _mode_group
	b.button_pressed = mode == StorePreview.MODE_AVATAR
	b.pressed.connect(func() -> void: preview.set_mode(mode))
	StoreStyle.style_button(b, false, StoreStyle.SIZE_SECONDARY, MODE_WIDTH, StoreStyle.HEIGHT_SECONDARY)
	parent.add_child(b)


func _build_info() -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	_title = StoreStyle.label("", StoreStyle.SIZE_TITLE, StoreStyle.INK, true)
	col.add_child(_title)
	_description = StoreStyle.label("", StoreStyle.SIZE_BODY, StoreStyle.INK)
	_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_description.custom_minimum_size = Vector2(DESCRIPTION_WIDTH, 0)
	col.add_child(_description)
	_includes = StoreStyle.label("", StoreStyle.SIZE_BODY, StoreStyle.INK)
	_includes.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_includes)
	return col


func _build_price() -> Control:
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", StoreStyle.inset_box())
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	box.add_child(col)
	col.add_child(StoreStyle.label(PRICE_CAPTION, StoreStyle.SIZE_SMALL, StoreStyle.INK))
	_price_label = StoreStyle.label("", StoreStyle.SIZE_PRICE, StoreStyle.INK, true)
	col.add_child(_price_label)
	_state_label = StoreStyle.label("", StoreStyle.SIZE_BODY, StoreStyle.INK)
	col.add_child(_state_label)
	_message = StoreStyle.label("", StoreStyle.SIZE_SMALL, StoreStyle.INK)
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_message)
	return box


func _build_actions() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	buy_button = _action(row, "Comprar", _on_buy, true, StoreStyle.WIDTH_CTA)
	confirm_button = _action(row, "Confirmar compra", _on_confirm, true, StoreStyle.WIDTH_CTA_WIDE)
	back_button = _action(row, "Voltar", _on_back, false, StoreStyle.WIDTH_SECONDARY)
	equip_button = _action(row, "Equipar", _on_equip, false, StoreStyle.WIDTH_SECONDARY)
	sim_confirm_button = _minor(row, "Simular: plataforma confirma", _on_sim_confirm)
	sim_cancel_button = _minor(row, "Simular: cancelar", _on_sim_cancel)
	sim_refund_button = _minor(row, "Simular: estorno", _on_sim_refund)
	return row


func _action(parent: Control, text_value: String, callback: Callable, primary: bool, width: float) -> Button:
	var b := Button.new()
	b.text = text_value
	b.pressed.connect(callback)
	var height := StoreStyle.HEIGHT_CTA if primary else StoreStyle.HEIGHT_SECONDARY
	var font_px := StoreStyle.SIZE_CTA if primary else StoreStyle.SIZE_SECONDARY
	StoreStyle.style_button(b, primary, font_px, width, height)
	parent.add_child(b)
	return b


func _minor(parent: Control, text_value: String, callback: Callable) -> Button:
	var b := Button.new()
	b.text = text_value
	b.pressed.connect(callback)
	StoreStyle.style_button(b, false, StoreStyle.SIZE_MINOR, 0, StoreStyle.HEIGHT_MINOR)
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
		var card := StoreCard.new()
		var id := String(v["id"])
		card.show_item(v, id == selected_id)
		card.focus_entered.connect(_select.bind(id))
		card.pressed.connect(_select.bind(id))
		_cards_box.add_child(card)
		cards.append(card)
		if id == selected_id and had_focus:
			card.grab_focus.call_deferred()
	_cards_box.move_child(_hint, _cards_box.get_child_count() - 1)


func _select(id: String) -> void:
	if id == selected_id:
		return
	selected_id = id
	_asking = false
	for i in cards.size():
		cards[i].set_selected(String(_view[i]["id"]) == selected_id)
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
	_title.text = String(v["name"])
	_description.text = String(v["description"])
	_includes.text = INCLUDES_PREFIX + ", ".join(PackedStringArray(v["includes"]))
	_price_label.text = String(v["price_text"])
	_state_label.text = "Conta %s · %s" % [session.account_id, StoreSession.state_text(state, bool(v["equipped"]))]
	if _asking and state == "available":
		_state_label.text = "Confirmar %s na conta %s?" % [v["price_text"], session.account_id]
	_message.text = session.message
	_message.visible = _message.text != ""
	_update_buttons(v)


func _update_buttons(v: Dictionary) -> void:
	var state := String(v["state"])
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
