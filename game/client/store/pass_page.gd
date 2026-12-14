class_name PassPage
extends VBoxContainer
## Aba "Passe da estação": medalhas bloqueada / alcançada / resgatada, duas trilhas com a mesma
## progressão, barra de XP do patamar, data de encerramento no horário local e compra do passe.

const PER_PAGE := 9
const MEDAL_SIZE := Vector2(96, 96)
const ART := "res://client/store/art/"
const MEDAL_FILES := {"locked": "medalha-bloqueada.png", "reached": "medalha-alcancada.png", "claimed": "medalha-resgatada.png"}
const STATE_NAMES := {"locked": "Bloqueada", "reached": "Alcançada", "claimed": "Resgatada"}

var session: StoreSession
var page := 0
var medals: Array[Button] = []
var prev_button: Button
var next_button: Button
var buy_button: Button
var confirm_button: Button
var sim_confirm_button: Button
var sim_refund_button: Button
var progress: UiMeter
var _free_row: HBoxContainer
var _premium_row: HBoxContainer
var _title: Label
var _detail: Label
var _season: Label
var _asking := false
var _textures: Dictionary = {}


func _init(store_session: StoreSession) -> void:
	session = store_session
	add_theme_constant_override("separation", 12)
	_title = Label.new()
	_title.theme_type_variation = "TitleLabel"
	add_child(_title)
	_season = Label.new()
	add_child(_season)
	_free_row = _row("Gratuito")
	_premium_row = _row("Premium")
	progress = UiMeter.new(UiTheme.BRASS, Vector2(900, 26))
	add_child(progress)
	_detail = Label.new()
	_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail.custom_minimum_size = Vector2(1000, 60)
	add_child(_detail)
	add_child(_build_actions())
	page = clampi((maxi(session.service.passe.tier(session.account_id), 1) - 1) / PER_PAGE, 0, _last_page())
	session.changed.connect(refresh)
	refresh()


func _row(label: String) -> HBoxContainer:
	var holder := HBoxContainer.new()
	holder.add_theme_constant_override("separation", 14)
	var l := Label.new()
	l.text = label
	l.custom_minimum_size = Vector2(130, 0)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	holder.add_child(l)
	add_child(holder)
	return holder


func _build_actions() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	prev_button = _btn(row, "‹ Patamares anteriores", func() -> void: _turn(-1))
	next_button = _btn(row, "Próximos patamares ›", func() -> void: _turn(1))
	buy_button = _btn(row, "Comprar passe", _on_buy)
	confirm_button = _btn(row, "Confirmar compra", _on_confirm)
	sim_confirm_button = _btn(row, "Simular: plataforma confirma", _on_sim_confirm)
	sim_refund_button = _btn(row, "Simular: estorno do passe", _on_sim_refund)
	return row


func _btn(parent: Control, text: String, callback: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.pressed.connect(callback)
	parent.add_child(b)
	return b


func _last_page() -> int:
	return (session.service.ctx.catalog.tier_count() - 1) / PER_PAGE


func _texture(state: String) -> Texture2D:
	if not _textures.has(state):
		_textures[state] = load(ART + String(MEDAL_FILES[state])) as Texture2D
	return _textures[state] as Texture2D


func refresh() -> void:
	var passe := session.service.passe
	var account := session.account_id
	var rows := passe.track_view(account)
	var tier := passe.tier(account)
	var info := passe.season_info()
	_title.text = "%s · patamar %d de %d" % [info["name"], tier, session.service.ctx.catalog.tier_count()]
	_season.text = _season_text(info)
	var per := session.service.ctx.catalog.xp_per_tier()
	progress.font_size = UiTheme.FONT_SIZE
	progress.fill = UiTheme.BRASS
	progress.border = UiTheme.INK
	progress.set_values(float(passe.pass_xp(account)), float(session.service.ctx.catalog.total_pass_xp()),
		"%d / %d XP · %d XP por patamar" % [passe.pass_xp(account), session.service.ctx.catalog.total_pass_xp(), per])
	_fill_medals(rows)
	prev_button.disabled = page <= 0
	next_button.disabled = page >= _last_page()
	_update_buy(passe.has_premium(account), bool(info["ended"]))


func _season_text(info: Dictionary) -> String:
	if bool(info["ended"]):
		return "Temporada encerrada em %s (horário local). Seus itens continuam válidos." % info["end_text"]
	return "Encerra em %s (horário local) · faltam %d dias" % [info["end_text"], info["days_left"]]


func _fill_medals(rows: Array) -> void:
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
			if index >= rows.size():
				continue
			var cell: Dictionary = rows[index][track]
			row_box.add_child(_medal(index + 1, track, cell))
	if focused >= 0 and focused < medals.size():
		medals[focused].grab_focus.call_deferred()


func _medal(tier: int, track: String, cell: Dictionary) -> Button:
	var b := Button.new()
	b.icon = _texture(String(cell["state"]))
	b.expand_icon = true
	b.custom_minimum_size = MEDAL_SIZE + Vector2(40, 40)
	b.text = str(tier)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	b.tooltip_text = "%s · %s" % [cell["name"], STATE_NAMES[cell["state"]]]
	for style in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(style, StyleBoxEmpty.new())
	b.add_theme_stylebox_override("focus", UiTheme.flat(Color(0, 0, 0, 0), UiTheme.HC_FOCUS, 4, 10, 0))
	for color_name in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(color_name, UiTheme.INK)
	b.focus_entered.connect(_describe.bind(tier, track, cell))
	b.pressed.connect(_on_medal.bind(cell))
	medals.append(b)
	return b


func _describe(tier: int, track: String, cell: Dictionary) -> void:
	var extra := ""
	if cell["state"] == "reached" and track == "premium":
		extra = " Compre o passe para receber."
	_detail.text = "Patamar %d · %s · %s — %s.%s" % [tier, "Gratuito" if track == "free" else "Premium",
		cell["name"], STATE_NAMES[cell["state"]], extra]


func _on_medal(cell: Dictionary) -> void:
	if cell["state"] == "claimed":
		var it := session.service.ctx.catalog.item(String(cell["id"]))
		if String(it.get("slot", "")) != "":
			session.toggle_equip(String(cell["id"]))
	_detail.text = _detail.text + (" " + session.message if session.message != "" else "")


func _update_buy(premium: bool, ended: bool) -> void:
	var product := session.service.ctx.catalog.item(StoreRules.PASS_PRODUCT_ID)
	var verifying := not session.purchase_of(StoreRules.PASS_PRODUCT_ID).is_empty()
	var price := StoreRules.format_brl(int(product.get("price_cents", 0)))
	buy_button.text = "Comprar passe · %s" % price
	buy_button.visible = not premium and not verifying and not ended and session.service.ctx.enabled and not _asking
	confirm_button.visible = _asking and not premium and not verifying
	confirm_button.text = "Confirmar %s na conta %s" % [price, session.account_id]
	sim_confirm_button.visible = verifying
	sim_refund_button.visible = premium
	if verifying:
		_detail.text = "Verificando pagamento…"


func _turn(delta: int) -> void:
	page = clampi(page + delta, 0, _last_page())
	refresh()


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
		_detail.text = "Passe ativo. %d prêmios premium já alcançados foram entregues." % (res["retroactive"] as Array).size()


func _on_sim_refund() -> void:
	session.platform_refunds(StoreRules.PASS_PRODUCT_ID)
	_detail.text = session.message + " XP e prêmios gratuitos foram preservados."
