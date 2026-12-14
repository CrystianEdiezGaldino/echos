class_name StoreView
extends UiRoot
## Tela da Loja e do Passe (ambiente simulado). Abas "Loja" e "Passe da estação".
## Teclado: setas navegam, Enter/Espaço ativam, Esc fecha, PageUp/PageDown trocam de aba.
## A aba ativa é a mais forte (aba acesa, texto creme maior); a inativa fica discreta. "Fechar"
## fica à direita, separado das abas. O aviso de ambiente simulado fica numa faixa no rodapé.

signal closed

const TAB_STORE := "store"
const TAB_PASS := "pass"
const TAB_ROW_GAP := 14
const TAB_GAP := 12
const COLUMN_GAP := 14
const COLUMN_MARGIN := 120
const COLUMN_TOP := 36
const COLUMN_BOTTOM := 36
const CLOSE_TEXT := "Fechar (Esc)"
const CLOSE_WIDTH := 240.0
const BANNER_ON := "Ambiente simulado: nenhuma cobrança real. Nenhum item altera dano, mobilidade ou acesso."
const BANNER_OFF := "Loja desligada. O jogo segue normalmente, sem loja."
const RIBBON_STORE := "Loja"
const RIBBON_PASS := "Passe da estação"
const BG := Color("#2F6A86")

var session: StoreSession
var tab_store: Button
var tab_pass: Button
var store_page: StorePage
var pass_page: PassPage
var _holder: MarginContainer
var _ribbon_slot: CenterContainer
var _banner: Label
var _tab := TAB_STORE


func _init(store_session: StoreSession) -> void:
	kind = "menu"
	session = store_session
	var bg := ColorRect.new()
	bg.color = BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	# Mesmo fundo pintado dos menus (cai para o degradê se a arte faltar); a cor lisa fica por baixo.
	add_child(UiBackdrop.new())
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.offset_left = COLUMN_MARGIN
	col.offset_right = -COLUMN_MARGIN
	col.offset_top = COLUMN_TOP
	col.offset_bottom = -COLUMN_BOTTOM
	col.add_theme_constant_override("separation", COLUMN_GAP)
	add_child(col)
	_ribbon_slot = CenterContainer.new()
	col.add_child(_ribbon_slot)
	col.add_child(_build_tabs())
	var paper := PanelContainer.new()
	paper.theme_type_variation = "PaperPanel"
	paper.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(paper)
	_holder = MarginContainer.new()
	paper.add_child(_holder)
	store_page = StorePage.new(session)
	pass_page = PassPage.new(session)
	_holder.add_child(store_page)
	_holder.add_child(pass_page)
	col.add_child(_build_footer())
	session.changed.connect(_update_banner)
	show_tab(TAB_STORE)


func _build_tabs() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", TAB_GAP)
	row.add_child(_spacer())
	tab_store = _tab_button(row, "Loja", func() -> void: show_tab(TAB_STORE))
	tab_pass = _tab_button(row, "Passe da estação", func() -> void: show_tab(TAB_PASS))
	row.add_child(_spacer())
	var close := Button.new()
	close.text = CLOSE_TEXT
	close.pressed.connect(func() -> void: closed.emit())
	StoreStyle.style_button(close, false, StoreStyle.SIZE_SECONDARY, CLOSE_WIDTH, StoreStyle.HEIGHT_SECONDARY)
	row.add_child(close)
	return row


func _spacer() -> Control:
	var s := Control.new()
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return s


func _tab_button(parent: Control, text_value: String, callback: Callable) -> Button:
	var b := Button.new()
	b.text = text_value
	b.pressed.connect(callback)
	parent.add_child(b)
	_style_tab(b, false)
	return b


func _style_tab(b: Button, active: bool) -> void:
	StoreStyle.style_tab(b, active)


func _build_footer() -> Control:
	var strip := PanelContainer.new()
	strip.add_theme_stylebox_override("panel", StoreStyle.strip_box())
	_banner = StoreStyle.label("", StoreStyle.SIZE_SMALL, StoreStyle.CREAM)
	_banner.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	strip.add_child(_banner)
	return strip


func show_tab(tab: String) -> void:
	_tab = tab
	if tab_store != null and tab_pass != null:
		_style_tab(tab_store, tab == TAB_STORE)
		_style_tab(tab_pass, tab == TAB_PASS)
	store_page.visible = tab == TAB_STORE
	pass_page.visible = tab == TAB_PASS
	for child in _ribbon_slot.get_children():
		child.queue_free()
	_ribbon_slot.add_child(UiScreen.make_ribbon(RIBBON_STORE if tab == TAB_STORE else RIBBON_PASS))
	_update_banner()
	var target: Control = tab_store if tab == TAB_STORE else tab_pass
	target.grab_focus.call_deferred()


func current_tab() -> String:
	return _tab


func _update_banner() -> void:
	var ctx := session.service.ctx
	_banner.text = BANNER_ON if ctx.enabled else BANNER_OFF


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not (event is InputEventKey) or not event.pressed:
		return
	var key := event as InputEventKey
	if key.keycode == KEY_ESCAPE:
		closed.emit()
	elif key.keycode == KEY_PAGEDOWN:
		show_tab(TAB_PASS)
	elif key.keycode == KEY_PAGEUP:
		show_tab(TAB_STORE)
	else:
		return
	get_viewport().set_input_as_handled()
