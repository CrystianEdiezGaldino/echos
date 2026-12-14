class_name PassPage
extends VBoxContainer
## Aba "Passe da estação": cabeçalho da temporada, barra de XP com rótulo acima, duas trilhas de
## medalhas (bloqueada, alcançada, resgatada e premium sem passe), painel do patamar em foco com
## nome e símbolo do prêmio, paginação e compra do passe.

const PER_PAGE := 9
const SECTION_GAP := 12
const ROW_GAP := 12
const TRACK_LABEL_WIDTH := 170.0
const TRACK_LABEL_SIZE := 26
const XP_BAR_MIN := Vector2(900, 34)
const FOCUS_ICON_SIZE := Vector2(64, 64)
const FOCUS_GAP := 16
const PAGE_BUTTON_WIDTH := 250.0
const FOCUS_START_TIER := 1
const XP_CAPTION := "Progresso da temporada"
const XP_VALUE := "%d / %d XP · %d XP por patamar"
const PAGE_RANGE := "Patamares %d a %d de %d"
const HINT_LOCKED := "Faltam %d XP para chegar a este patamar."
const HINT_PREMIUM := "Compre o passe para receber."
const HINT_CLAIMED := "Resgatado na sua conta. Toque para equipar ou remover."
const HINT_REACHED := "Patamar alcançado."
const VERIFYING_TEXT := "Verificando pagamento…"
const ASK_TEXT := "Confirmar a compra do passe (%s) na conta %s?"
const PASS_ACTIVE_TEXT := "Passe ativo. %d prêmios premium já alcançados foram entregues."
const REFUND_NOTE := " XP e prêmios gratuitos foram preservados."

var session: StoreSession
var page := 0
var medals: Array[PassMedal] = []
var prev_button: Button
var next_button: Button
var buy_button: Button
var confirm_button: Button
var sim_confirm_button: Button
var sim_refund_button: Button
var xp_bar: StoreMeter
var _title: Label
var _season: Label
var _xp_value: Label
var _page_label: Label
var _free_row: HBoxContainer
var _premium_row: HBoxContainer
var _focus_icon: TextureRect
var _focus_meta: Label
var _focus_name: Label
var _focus_hint: Label
var _message: Label
var _asking := false
var _rows: Array = []
var _focus_tier := FOCUS_START_TIER
var _focus_track := "free"


func _init(store_session: StoreSession) -> void:
	session = store_session
	add_theme_constant_override("separation", SECTION_GAP)
	_title = StoreStyle.label("", StoreStyle.SIZE_TITLE, StoreStyle.INK, true)
	add_child(_title)
	_season = StoreStyle.label("", StoreStyle.SIZE_BODY, StoreStyle.INK)
	add_child(_season)
	add_child(_build_xp())
	_free_row = _row("Gratuito")
	_premium_row = _row("Premium")
	add_child(_build_focus())
	_message = StoreStyle.label("", StoreStyle.SIZE_SMALL, StoreStyle.INK)
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_message)
	add_child(_build_actions())
	var current := maxi(session.service.passe.tier(session.account_id), FOCUS_START_TIER)
	page = clampi((current - 1) / PER_PAGE, 0, _last_page())
	_focus_tier = current
	session.changed.connect(refresh)
	refresh()


func _row(track_name: String) -> HBoxContainer:
	var holder := HBoxContainer.new()
	holder.add_theme_constant_override("separation", ROW_GAP)
	var l := StoreStyle.label(track_name, TRACK_LABEL_SIZE, StoreStyle.INK, true)
	l.custom_minimum_size = Vector2(TRACK_LABEL_WIDTH, 0)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	holder.add_child(l)
	add_child(holder)
	return holder


func _build_xp() -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	var head := HBoxContainer.new()
	head.add_child(StoreStyle.label(XP_CAPTION, StoreStyle.SIZE_BODY, StoreStyle.INK))
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(gap)
	_xp_value = StoreStyle.label("", StoreStyle.SIZE_BODY, StoreStyle.INK)
	head.add_child(_xp_value)
	col.add_child(head)
	xp_bar = StoreMeter.new(XP_BAR_MIN)
	xp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(xp_bar)
	return col


func _build_focus() -> Control:
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", StoreStyle.inset_box())
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", FOCUS_GAP)
	box.add_child(row)
	_focus_icon = TextureRect.new()
	_focus_icon.custom_minimum_size = FOCUS_ICON_SIZE
	_focus_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_focus_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_focus_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_focus_icon)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	_focus_meta = StoreStyle.label("", StoreStyle.SIZE_BODY, StoreStyle.INK)
	_focus_name = StoreStyle.label("", StoreStyle.SIZE_NAME, StoreStyle.INK, true)
	_focus_hint = StoreStyle.label("", StoreStyle.SIZE_BODY, StoreStyle.INK)
	col.add_child(_focus_meta)
	col.add_child(_focus_name)
	col.add_child(_focus_hint)
	row.add_child(col)
	return box


func _build_actions() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	prev_button = _page_button(row, "‹ Patamares anteriores", func() -> void: _turn(-1))
	_page_label = StoreStyle.label("", StoreStyle.SIZE_BODY, StoreStyle.INK)
	_page_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_page_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_page_label)
	next_button = _page_button(row, "Próximos patamares ›", func() -> void: _turn(1))
	sim_confirm_button = _minor(row, "Simular: plataforma confirma", _on_sim_confirm)
	sim_refund_button = _minor(row, "Simular: estorno do passe", _on_sim_refund)
	buy_button = _cta(row, "Comprar passe", _on_buy)
	confirm_button = _cta(row, "Confirmar compra", _on_confirm)
	return row


func _page_button(parent: Control, text_value: String, callback: Callable) -> Button:
	var b := Button.new()
	b.text = text_value
	b.pressed.connect(callback)
	StoreStyle.style_button(b, false, StoreStyle.SIZE_SECONDARY, PAGE_BUTTON_WIDTH, StoreStyle.HEIGHT_SECONDARY)
	parent.add_child(b)
	return b


func _cta(parent: Control, text_value: String, callback: Callable) -> Button:
	var b := Button.new()
	b.text = text_value
	b.pressed.connect(callback)
	StoreStyle.style_button(b, true, StoreStyle.SIZE_CTA, StoreStyle.WIDTH_CTA_WIDE, StoreStyle.HEIGHT_CTA)
	parent.add_child(b)
	return b


func _minor(parent: Control, text_value: String, callback: Callable) -> Button:
	var b := Button.new()
	b.text = text_value
	b.pressed.connect(callback)
	StoreStyle.style_button(b, false, StoreStyle.SIZE_MINOR, 0.0, StoreStyle.HEIGHT_MINOR)
	parent.add_child(b)
	return b


func _last_page() -> int:
	return (session.service.ctx.catalog.tier_count() - 1) / PER_PAGE


func refresh() -> void:
	var passe := session.service.passe
	var account := session.account_id
	var catalog := session.service.ctx.catalog
	var has_pass := passe.has_premium(account)
	var info := passe.season_info()
	_rows = passe.track_view(account)
	_title.text = "%s · patamar %d de %d" % [info["name"], passe.tier(account), catalog.tier_count()]
	_season.text = _season_text(info)
	_update_xp(passe.pass_xp(account), catalog)
	_fill_medals(has_pass)
	_update_paging()
	_update_buy(has_pass, bool(info["ended"]))
	_show_focus()


func _season_text(info: Dictionary) -> String:
	if bool(info["ended"]):
		return "Temporada encerrada em %s (horário local). Seus itens continuam válidos." % info["end_text"]
	return "Encerra em %s (horário local) · faltam %d dias" % [info["end_text"], info["days_left"]]


func _update_xp(xp: int, catalog: StoreCatalog) -> void:
	var total := catalog.total_pass_xp()
	xp_bar.set_values(float(xp), float(total))
	_xp_value.text = XP_VALUE % [xp, total, catalog.xp_per_tier()]


func _update_paging() -> void:
	var first := page * PER_PAGE + 1
	var last := mini((page + 1) * PER_PAGE, _rows.size())
	_page_label.text = PAGE_RANGE % [first, last, _rows.size()]
	prev_button.disabled = page <= 0
	next_button.disabled = page >= _last_page()


func _fill_medals(has_pass: bool) -> void:
	var focused := -1
	for i in medals.size():
		if medals[i].has_focus():
			focused = i
		medals[i].queue_free()
	medals.clear()
	for track in ["free", "premium"]:
		var row_box := _free_row if track == "free" else _premium_row
		for i in PER_PAGE:
			var index := page * PER_PAGE + i
			if index >= _rows.size():
				break
			var cell: Dictionary = _rows[index][track]
			var medal := PassMedal.new()
			medal.setup(index + 1, track, cell, has_pass)
			medal.focus_entered.connect(_describe.bind(index + 1, track, cell))
			medal.pressed.connect(_on_medal.bind(cell))
			row_box.add_child(medal)
			medals.append(medal)
	if focused >= 0 and focused < medals.size():
		medals[focused].grab_focus.call_deferred()


func _describe(tier: int, track: String, cell: Dictionary) -> void:
	_focus_tier = tier
	_focus_track = track
	_show_reward(tier, track, cell)


## Mostra o patamar em foco: símbolo do prêmio, nome, trilha e estado, com a dica do que fazer.
func _show_focus() -> void:
	if _rows.is_empty():
		return
	var index := clampi(_focus_tier - 1, 0, _rows.size() - 1)
	_show_reward(index + 1, _focus_track, _rows[index][_focus_track])


func _show_reward(tier: int, track: String, cell: Dictionary) -> void:
	var state := String(cell["state"])
	_focus_icon.texture = StoreStyle.symbol_for_kind(String(cell["kind"]))
	_focus_meta.text = "Patamar %d · %s · %s" % [tier, PassMedal.TRACK_NAMES.get(track, track), PassMedal.STATE_NAMES.get(state, state)]
	_focus_name.text = String(cell["name"])
	_focus_hint.text = _hint_for(tier, state, track == "premium")


func _hint_for(tier: int, state: String, premium: bool) -> String:
	var passe := session.service.passe
	if state == "locked":
		var catalog := session.service.ctx.catalog
		var missing := maxi(tier * catalog.xp_per_tier() - passe.pass_xp(session.account_id), 0)
		return HINT_LOCKED % missing
	if state == "reached" and premium and not passe.has_premium(session.account_id):
		return HINT_PREMIUM
	if state == "claimed":
		return HINT_CLAIMED
	return HINT_REACHED


func _update_buy(premium: bool, ended: bool) -> void:
	var product := session.service.ctx.catalog.item(StoreRules.PASS_PRODUCT_ID)
	var verifying := not session.purchase_of(StoreRules.PASS_PRODUCT_ID).is_empty()
	var price := StoreRules.format_brl(int(product.get("price_cents", 0)))
	buy_button.text = "Comprar passe · %s" % price
	buy_button.visible = not premium and not verifying and not ended and session.service.ctx.enabled and not _asking
	confirm_button.visible = _asking and not premium and not verifying
	confirm_button.text = "Confirmar %s" % price
	sim_confirm_button.visible = verifying
	sim_refund_button.visible = premium
	_update_message(price, verifying)


func _update_message(price: String, verifying: bool) -> void:
	if verifying:
		_message.text = VERIFYING_TEXT
	elif _asking:
		_message.text = ASK_TEXT % [price, session.account_id]
	else:
		_message.text = session.message


func _turn(delta: int) -> void:
	page = clampi(page + delta, 0, _last_page())
	refresh()


func _on_medal(cell: Dictionary) -> void:
	if cell["state"] == "claimed":
		var it := session.service.ctx.catalog.item(String(cell["id"]))
		if String(it.get("slot", "")) != "":
			session.toggle_equip(String(cell["id"]))
	if session.message != "":
		_message.text = session.message


func _on_buy() -> void:
	_asking = true
	refresh()
	confirm_button.grab_focus.call_deferred()


func _on_confirm() -> void:
	_asking = false
	session.buy(StoreRules.PASS_PRODUCT_ID)
	sim_confirm_button.grab_focus.call_deferred()


func _on_sim_confirm() -> void:
	var res := session.platform_confirms(StoreRules.PASS_PRODUCT_ID)
	if res["ok"]:
		_message.text = PASS_ACTIVE_TEXT % (res["retroactive"] as Array).size()


func _on_sim_refund() -> void:
	session.platform_refunds(StoreRules.PASS_PRODUCT_ID)
	_message.text = session.message + REFUND_NOTE
