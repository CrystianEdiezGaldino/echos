class_name StoreStyle
extends RefCounted
## Visual da Loja e do Passe: pedra azul-marinho com filete dourado para abas, botões e cartões;
## texto creme com serifa sobre o azul; tinta escura sobre o papel. Só lê o UiTheme (nunca o altera)
## e concentra as medidas de alvo de toque (mínimo de 44 px) e os tamanhos de letra da tela.

const CREAM := Color("#F4ECDC")
const INK := Color("#5B4636")
const BRASS := Color("#B08D4F")
const NAVY := Color("#182641")
const PAPER := Color("#F4ECDC")
const FOCUS_ON_STONE := Color("#FFE066")
const FOCUS_ON_PAPER := Color("#182641")
const CREAM_MUTED := Color(0.957, 0.925, 0.863, 0.72)

const STONE_NORMAL := "menu/botao.png"
const STONE_ACTIVE := "menu/botao-ativo.png"
const TAB_NORMAL := "menu/aba.png"
const TAB_ACTIVE := "menu/aba-ativa.png"
const STONE_MARGIN := Vector2i(28, 14)
const TAB_MARGIN := Vector2i(30, 12)
const PAD_BUTTON := Vector2i(40, 8)
const PAD_TAB := Vector2i(18, 6)
const PAD_CARD := 64
const PAD_CARD_V := 12
const FOCUS_WIDTH := 4
const FOCUS_RADIUS := 10

const SIZE_TITLE := 34
const SIZE_NAME := 30
const SIZE_BODY := 22
const SIZE_SMALL := 20
const SIZE_PRICE := 40
const SIZE_CTA := 28
const SIZE_SECONDARY := 22
const SIZE_MINOR := 20
const SIZE_TAB_ACTIVE := 28
const SIZE_TAB := 24

const HEIGHT_CTA := 72.0
const HEIGHT_SECONDARY := 56.0
const HEIGHT_MINOR := 48.0
const TAB_WIDTH := 280.0
const HEIGHT_TAB := 54.0
const HEIGHT_TAB_ACTIVE := 64.0
const WIDTH_CTA := 340.0
const WIDTH_CTA_WIDE := 500.0
const WIDTH_SECONDARY := 230.0

const SYMBOL_DIR := "res://art/ui/simbolos/"
const SYMBOL_BY_KIND := {
	"emote": "voz.png",
	"outfit": "veste.png",
	"track": "musica.png",
	"pass": "passe.png",
	"cape": "talisma.png",
	"aura": "vapor.png",
	"awakening": "sino.png",
	"badge": "estrela.png",
	"effect": "queimando.png",
	"face": "aparencia.png",
	"pet": "concha.png",
	"title": "diario.png",
}
const SYMBOL_FALLBACK := "estrela.png"


static func label(text_value: String, size: int, color: Color = INK, serif: bool = false) -> Label:
	var l := Label.new()
	l.text = text_value
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if serif:
		l.add_theme_font_override("font", UiTheme.serif_font())
	return l


## Anel de foco só de borda: o foco aparece sobre qualquer fundo (pedra ou papel).
static func focus_box(color: Color = FOCUS_ON_STONE) -> StyleBox:
	return UiTheme.flat(Color(0, 0, 0, 0), color, FOCUS_WIDTH, FOCUS_RADIUS, 0)


static func symbol(file: String) -> Texture2D:
	var path := SYMBOL_DIR + file
	if file == "" or not ResourceLoader.exists(path):
		return null
	return load(path) as Texture2D


static func symbol_for_kind(kind: String) -> Texture2D:
	return symbol(String(SYMBOL_BY_KIND.get(kind, SYMBOL_FALLBACK)))


## Botão de pedra. Principal: maior, borda dourada acesa, letra serifada grande.
static func style_button(b: Button, primary: bool, font_size: int, min_width: float, height: float) -> void:
	var rest := UiTheme.nine(STONE_ACTIVE if primary else STONE_NORMAL, STONE_MARGIN.x, STONE_MARGIN.y, PAD_BUTTON.x, PAD_BUTTON.y)
	var lit := UiTheme.nine(STONE_ACTIVE, STONE_MARGIN.x, STONE_MARGIN.y, PAD_BUTTON.x, PAD_BUTTON.y)
	b.add_theme_stylebox_override("normal", rest)
	b.add_theme_stylebox_override("hover", lit)
	b.add_theme_stylebox_override("pressed", lit)
	b.add_theme_stylebox_override("hover_pressed", lit)
	b.add_theme_stylebox_override("disabled", rest)
	b.add_theme_stylebox_override("focus", focus_box())
	for col in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(col, CREAM)
	b.add_theme_color_override("font_disabled_color", CREAM_MUTED)
	b.add_theme_font_override("font", UiTheme.serif_font())
	b.add_theme_font_size_override("font_size", font_size)
	b.custom_minimum_size = Vector2(min_width, height)


## Aba: a ativa usa a aba acesa, texto creme forte e um pouco maior; a inativa é discreta.
static func style_tab(b: Button, active: bool) -> void:
	var file := TAB_ACTIVE if active else TAB_NORMAL
	var box := UiTheme.nine(file, TAB_MARGIN.x, TAB_MARGIN.y, PAD_TAB.x, PAD_TAB.y)
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		b.add_theme_stylebox_override(state, box)
	b.add_theme_stylebox_override("focus", focus_box())
	var color := CREAM if active else CREAM_MUTED
	for col in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(col, color)
	b.add_theme_font_override("font", UiTheme.serif_font())
	b.add_theme_font_size_override("font_size", SIZE_TAB_ACTIVE if active else SIZE_TAB)
	b.custom_minimum_size = Vector2(TAB_WIDTH, HEIGHT_TAB_ACTIVE if active else HEIGHT_TAB)


## Cartão de produto: pedra comum, ou a acesa quando é o item escolhido.
static func style_card(b: Button, selected: bool) -> void:
	var rest := UiTheme.nine(STONE_ACTIVE if selected else STONE_NORMAL, STONE_MARGIN.x, STONE_MARGIN.y, PAD_CARD, PAD_CARD_V)
	var lit := UiTheme.nine(STONE_ACTIVE, STONE_MARGIN.x, STONE_MARGIN.y, PAD_CARD, PAD_CARD_V)
	b.add_theme_stylebox_override("normal", rest)
	b.add_theme_stylebox_override("hover", lit)
	b.add_theme_stylebox_override("pressed", lit)
	b.add_theme_stylebox_override("focus", focus_box())


## Faixa discreta de aviso: pedra escura com filete dourado, letra creme legível.
static func strip_box() -> StyleBox:
	var sb := UiTheme.flat(Color(NAVY, 0.94), BRASS, 2, 8, 0)
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb


## Etiqueta de tinta sobre papel, usada para legendas dentro da prévia.
static func chip_box() -> StyleBox:
	var sb := UiTheme.flat(Color(PAPER, 0.92), INK, 1, 6, 0)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	return sb


## Painel de destaque sobre o papel (patamar em foco, detalhe).
static func inset_box() -> StyleBox:
	var sb := UiTheme.flat(Color(INK, 0.07), Color(INK, 0.45), 2, 12, 0)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	return sb
