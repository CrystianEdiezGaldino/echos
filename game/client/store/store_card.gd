class_name StoreCard
extends Button
## Cartão de um produto da loja. Nome em serifa (maior), preço final e estado com símbolo (menor).
## Área de toque de 124 px, respiro à esquerda para o ornamento da pedra e anel dourado no foco.
## O texto fica em rótulos filhos; `summary()` devolve o texto completo (acessibilidade e testes).

const CARD_SIZE := Vector2(560, 124)
const TEXT_LEFT := 64
const TEXT_RIGHT := 40
const TEXT_TOP := 14
const LINE_GAP := 6
const ROW_GAP := 18
const SYMBOL_SIZE := Vector2(30, 30)
const SELECTION_INSET_X := 26.0
const SELECTION_INSET_Y := 10.0
# Véu dourado leve com filete dourado: só o véu sobre o azul-marinho virava cinza.
const SELECTION_TINT := Color(0.85, 0.68, 0.32, 0.16)
const SELECTION_BORDER := 4
const SELECTION_RADIUS := 10
const STATE_SYMBOLS := {
	"available": "loja.png",
	"verifying": "ampulheta.png",
	"owned": "bau.png",
	"unavailable": "cadeado.png",
	"equipped": "pronto.png",
}

var _name: Label
var _price: Label
var _state: Label
var _symbol: TextureRect
var _selection: Panel
var _chosen := false
var _summary := ""


func _init() -> void:
	custom_minimum_size = CARD_SIZE
	focus_mode = Control.FOCUS_ALL
	text = ""
	alignment = HORIZONTAL_ALIGNMENT_LEFT
	_build()
	StoreStyle.style_card(self, false)


func _build() -> void:
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", TEXT_LEFT)
	margin.add_theme_constant_override("margin_right", TEXT_RIGHT)
	margin.add_theme_constant_override("margin_top", TEXT_TOP)
	margin.add_theme_constant_override("margin_bottom", TEXT_TOP)
	add_child(margin)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", LINE_GAP)
	margin.add_child(col)
	_name = StoreStyle.label("", StoreStyle.SIZE_NAME, StoreStyle.CREAM, true)
	col.add_child(_name)
	col.add_child(_build_line())
	_build_selection()


## Véu dourado por dentro da pedra: marca o item escolhido, sem confundir com o anel amarelo do foco.
func _build_selection() -> void:
	_selection = Panel.new()
	_selection.set_anchors_preset(Control.PRESET_FULL_RECT)
	_selection.offset_left = SELECTION_INSET_X
	_selection.offset_top = SELECTION_INSET_Y
	_selection.offset_right = -SELECTION_INSET_X
	_selection.offset_bottom = -SELECTION_INSET_Y
	_selection.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_selection.add_theme_stylebox_override("panel", UiTheme.flat(SELECTION_TINT, UiTheme.BRASS, SELECTION_BORDER, SELECTION_RADIUS, 0))
	_selection.visible = false
	add_child(_selection)


func _build_line() -> Control:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", ROW_GAP)
	_price = StoreStyle.label("", StoreStyle.SIZE_BODY, StoreStyle.CREAM)
	row.add_child(_price)
	_symbol = TextureRect.new()
	_symbol.custom_minimum_size = SYMBOL_SIZE
	_symbol.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_symbol.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_symbol.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_symbol)
	_state = StoreStyle.label("", StoreStyle.SIZE_BODY, StoreStyle.CREAM)
	row.add_child(_state)
	return row


## Preenche o cartão com um item da loja (dicionário do StoreService.catalog_view).
func show_item(v: Dictionary, selected: bool) -> void:
	var equipped := bool(v.get("equipped", false))
	var state_text := StoreSession.state_text(String(v.get("state", "")), equipped)
	_name.text = String(v.get("name", ""))
	_price.text = String(v.get("price_text", ""))
	_state.text = state_text
	_symbol.texture = StoreStyle.symbol(String(STATE_SYMBOLS.get("equipped" if equipped else String(v.get("state", "")), "")))
	_summary = "%s\n%s   ·   %s" % [_name.text, _price.text, state_text]
	tooltip_text = _summary
	set_selected(selected)


## Marca ou desmarca o item escolhido sem reconstruir o cartão.
func set_selected(selected: bool) -> void:
	_chosen = selected
	_selection.visible = selected
	StoreStyle.style_card(self, selected)


func summary() -> String:
	return _summary


func is_chosen() -> bool:
	return _chosen
