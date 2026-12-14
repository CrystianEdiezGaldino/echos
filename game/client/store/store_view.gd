class_name StoreView
extends UiRoot
## Tela da Loja e do Passe (ambiente simulado). Abas "Loja" e "Passe da estação".
## Teclado: setas navegam, Enter/Espaço ativam, Esc fecha, PageUp/PageDown trocam de aba.

signal closed

const TAB_STORE := "store"
const TAB_PASS := "pass"
const TAB_ART := "menu/aba.png"
const TAB_ACTIVE_ART := "menu/aba-ativa.png"
const TAB_MARGIN := Vector2i(30, 12)   # margens da nine-slice da aba, em lógico
const TAB_PAD := Vector2i(16, 4)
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
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 120
	col.offset_right = -120
	col.offset_top = 36
	col.offset_bottom = -36
	col.add_theme_constant_override("separation", 14)
	add_child(col)
	_ribbon_slot = CenterContainer.new()
	col.add_child(_ribbon_slot)
	col.add_child(_build_tabs())
	_banner = Label.new()
	_banner.add_theme_color_override("font_color", UiTheme.CREAM)
	_banner.add_theme_color_override("font_outline_color", UiTheme.INDIGO)
	_banner.add_theme_constant_override("outline_size", 4)
	col.add_child(_banner)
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
	session.changed.connect(_update_banner)
	show_tab(TAB_STORE)


func _build_tabs() -> Control:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	tab_store = _tab_button(row, "Loja", func() -> void: show_tab(TAB_STORE))
	tab_pass = _tab_button(row, "Passe da estação", func() -> void: show_tab(TAB_PASS))
	var close := Button.new()
	close.text = "Fechar (Esc)"
	close.pressed.connect(func() -> void: closed.emit())
	row.add_child(close)
	return row


func _tab_button(parent: Control, text: String, callback: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(260, 52)
	b.pressed.connect(callback)
	parent.add_child(b)
	_style_tab(b, false)
	return b


## Aba de pedra azul-marinho (menu/aba.png); a ativa usa a versão acesa e texto dourado.
func _style_tab(b: Button, active: bool) -> void:
	var box := UiTheme.nine(TAB_ACTIVE_ART if active else TAB_ART, TAB_MARGIN.x, TAB_MARGIN.y, TAB_PAD.x, TAB_PAD.y)
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(state, box)
	var color := UiTheme.BRASS if active else UiTheme.CREAM
	for col in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(col, color)


func show_tab(tab: String) -> void:
	_tab = tab
	if tab_store != null and tab_pass != null:
		_style_tab(tab_store, tab == TAB_STORE)
		_style_tab(tab_pass, tab == TAB_PASS)
	store_page.visible = tab == TAB_STORE
	pass_page.visible = tab == TAB_PASS
	for child in _ribbon_slot.get_children():
		child.queue_free()
	_ribbon_slot.add_child(UiScreen.make_ribbon("Loja" if tab == TAB_STORE else "Passe da estação"))
	_update_banner()
	var target: Control = tab_store if tab == TAB_STORE else tab_pass
	target.grab_focus.call_deferred()


func current_tab() -> String:
	return _tab


func _update_banner() -> void:
	var ctx := session.service.ctx
	if not ctx.enabled:
		_banner.text = "Loja desligada. O jogo segue normalmente, sem loja."
	else:
		_banner.text = "Ambiente simulado: nenhuma cobrança real. Nenhum item altera dano, mobilidade ou acesso."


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
