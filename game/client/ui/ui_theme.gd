class_name UiTheme
extends RefCounted
## Tema do cliente: papel (menus) e índigo (HUD), com PNGs de art/ui reduzidas à metade
## (as peças foram exportadas em dobro do tamanho lógico).

const ART := "res://art/ui/"
const INDIGO := Color("#182641")
const INDIGO_PANEL := Color(0.094, 0.149, 0.255, 0.88)
const PAPER := Color("#F4ECDC")
const INK := Color("#5B4636")
const BRASS := Color("#B08D4F")
const CREAM := Color("#F4ECDC")
const DENIM := Color("#4E5F8F")
const TURQUOISE := Color("#5E9C8F")
const IDENTITY_RED := Color("#C53E32")
const HC_BG := Color("#05080F")
const HC_TEXT := Color("#FFFFFF")
const HC_FOCUS := Color("#FFE066")
const FONT_SIZE := 20
## Respiro horizontal dos botões de papel: afasta o texto dos ornamentos das pontas.
const BUTTON_PAD_H := 40
const FONT_SIZE_SMALL := 16
const FONT_SIZE_TITLE := 30

## Tipografia dos menus de papel (o HUD continua com FONT_SIZE e a serifa de tecla).
const MENU_FONT_SIZE := 22
const MENU_BUTTON_SIZE := 26
const MENU_TITLE_SIZE := 30
const MENU_HINT_SIZE := 18
const FOCUS_GOLD := Color("#FFD76A")
const FOCUS_RING_WIDTH := 4
const FOCUS_RING_RADIUS := 8
const FOCUS_RING_GAP := 6
const FOCUS_GLOW_ALPHA := 0.45
const FOCUS_GLOW_SIZE := 10
const CARD_NAVY := Color("#1B2D4E")
const CARD_RADIUS := 14

const SERIF_NAMES: Array[String] = ["Georgia", "Palatino Linotype", "Book Antiqua", "Times New Roman", "serif"]
const SERIF_WEIGHT := 700
const TEXT_WEIGHT := 400

static var _cache: Dictionary = {}
static var _serif: Font
static var _text: Font


## Textura em metade do tamanho (cache). Nula se o arquivo não existir.
static func half_texture(file: String) -> Texture2D:
	if _cache.has(file):
		return _cache[file] as Texture2D
	var src := load(ART + file) as Texture2D
	if src == null:
		push_error("UiTheme: textura ausente %s" % file)
		return null
	var img := src.get_image()
	if img == null:
		return src
	if img.is_compressed():
		img.decompress()
	img.resize(maxi(img.get_width() / 2, 1), maxi(img.get_height() / 2, 1), Image.INTERPOLATE_LANCZOS)
	var out := ImageTexture.create_from_image(img)
	_cache[file] = out
	return out


## Textura no tamanho do PNG (cache), para peças que se desenham na própria escala.
static func full_texture(file: String) -> Texture2D:
	var key := "full:" + file
	if _cache.has(key):
		return _cache[key] as Texture2D
	if not ResourceLoader.exists(ART + file):
		push_error("UiTheme: textura ausente %s" % file)
		return null
	var tex := load(ART + file) as Texture2D
	_cache[key] = tex
	return tex


## Serifada do sistema para letras de tecla e números de recarga (o projeto não traz fonte).
static func serif_font() -> Font:
	if _serif == null:
		var f := SystemFont.new()
		f.font_names = PackedStringArray(SERIF_NAMES)
		f.font_weight = SERIF_WEIGHT
		_serif = f
	return _serif


## Serifada de texto corrido (peso regular) para rótulos e descrições dos menus.
static func text_font() -> Font:
	if _text == null:
		var f := SystemFont.new()
		f.font_names = PackedStringArray(SERIF_NAMES)
		f.font_weight = TEXT_WEIGHT
		_text = f
	return _text


## Moldura dourada de foco e de hover para cartões do menu (o foco precisa ser visível sem cor sozinha).
static func menu_card_box(focused: bool) -> StyleBoxFlat:
	var sb := flat(CARD_NAVY, FOCUS_GOLD if focused else BRASS, 5 if focused else 3, CARD_RADIUS, 0)
	sb.bg_color = Color(CARD_NAVY, 0.96)
	if focused:
		sb.shadow_color = Color(FOCUS_GOLD, FOCUS_GLOW_ALPHA)
		sb.shadow_size = FOCUS_GLOW_SIZE
	return sb


static func settings_node() -> Node:
	var loop := Engine.get_main_loop() as SceneTree
	if loop == null:
		return null
	return loop.root.get_node_or_null("Settings")


static func default_bus() -> Node:
	var loop := Engine.get_main_loop() as SceneTree
	if loop == null:
		return null
	return loop.root.get_node_or_null("EventBus")


static func setting(key: String, fallback: Variant) -> Variant:
	var node := settings_node()
	if node == null:
		return fallback
	var v: Variant = node.get_value(key)
	return fallback if v == null else v


static func flat(bg: Color, border: Color, border_w: int = 2, radius: int = 4, pad: int = 8) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(pad)
	return sb


static func nine(file: String, margin_h: int, margin_v: int, pad_h: int, pad_v: int) -> StyleBox:
	var tex := half_texture(file)
	if tex == null:
		return flat(INDIGO, BRASS)
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = margin_h
	sb.texture_margin_right = margin_h
	sb.texture_margin_top = margin_v
	sb.texture_margin_bottom = margin_v
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	return sb


## kind: "hud" (texto claro sobre índigo) ou "menu" (tinta sobre papel).
static func build(kind: String = "hud", high_contrast: bool = false) -> Theme:
	var t := Theme.new()
	t.default_font_size = FONT_SIZE
	var menu := kind == "menu"
	var text := INK
	if high_contrast:
		text = HC_TEXT
	_setup_labels(t, text, not high_contrast)
	_setup_panels(t, menu, high_contrast)
	_setup_buttons(t, high_contrast)
	_setup_toggles_sliders(t, high_contrast, text)
	if menu:
		_setup_menu_type(t, high_contrast)
	else:
		UiHudTheme.apply(t, high_contrast)
	return t


## Menus: serifa em títulos, botões e rótulos; foco com anel dourado externo.
static func _setup_menu_type(t: Theme, hc: bool) -> void:
	t.set_font("font", "Label", text_font())
	t.set_font_size("font_size", "Label", MENU_FONT_SIZE)
	t.set_font("font", "TitleLabel", serif_font())
	t.set_font_size("font_size", "TitleLabel", MENU_TITLE_SIZE)
	t.set_font("font", "HintLabel", text_font())
	t.set_font_size("font_size", "HintLabel", MENU_HINT_SIZE)
	t.set_font("font", "Button", serif_font())
	t.set_font_size("font_size", "Button", MENU_BUTTON_SIZE)
	t.set_stylebox("focus", "Button", _menu_focus_box(hc))


static func _menu_focus_box(hc: bool) -> StyleBoxFlat:
	if hc:
		return flat(Color(0, 0, 0, 0), HC_FOCUS, 4, 2, 8)
	## Sem sombra: com fundo transparente, a sombra dourada tingiria o interior do botão.
	var sb := flat(Color(0, 0, 0, 0), FOCUS_GOLD, FOCUS_RING_WIDTH, FOCUS_RING_RADIUS, 0)
	sb.set_expand_margin_all(FOCUS_RING_GAP)
	return sb


static func _setup_labels(t: Theme, text: Color, on_paper: bool) -> void:
	t.set_color("font_color", "Label", text)
	t.set_font_size("font_size", "Label", FONT_SIZE)
	if not on_paper:
		t.set_color("font_outline_color", "Label", INDIGO)
		t.set_constant("outline_size", "Label", 4)
	t.set_type_variation("TitleLabel", "Label")
	t.set_font_size("font_size", "TitleLabel", FONT_SIZE_TITLE)
	t.set_color("font_color", "TitleLabel", text)
	t.set_type_variation("HintLabel", "Label")
	t.set_font_size("font_size", "HintLabel", FONT_SIZE_SMALL)
	t.set_color("font_color", "HintLabel", text)


static func _setup_panels(t: Theme, menu: bool, hc: bool) -> void:
	var hud_box: StyleBox = flat(HC_BG, HC_TEXT, 2, 2, 10) if hc else nine("menu/painel-papel.png", 22, 22, 18, 20)
	var paper_box: StyleBox = flat(HC_BG, HC_TEXT, 3, 2, 24) if hc else nine("menu/painel-papel.png", 48, 40, 44, 36)
	t.set_type_variation("HudPanel", "PanelContainer")
	t.set_stylebox("panel", "HudPanel", hud_box)
	t.set_type_variation("PaperPanel", "PanelContainer")
	t.set_stylebox("panel", "PaperPanel", paper_box)
	t.set_stylebox("panel", "PanelContainer", paper_box if menu else hud_box)


static func _setup_buttons(t: Theme, hc: bool) -> void:
	var normal: StyleBox
	var active: StyleBox
	if hc:
		normal = flat(HC_BG, HC_TEXT, 2, 2, 8)
		active = flat(HC_BG, HC_FOCUS, 4, 2, 8)
	else:
		normal = nine("menu/botao.png", 28, 14, BUTTON_PAD_H, 6)
		active = nine("menu/botao-ativo.png", 28, 14, BUTTON_PAD_H, 6)
	t.set_stylebox("normal", "Button", normal)
	t.set_stylebox("hover", "Button", active)
	t.set_stylebox("pressed", "Button", active)
	t.set_stylebox("focus", "Button", active if not hc else flat(Color(0, 0, 0, 0), HC_FOCUS, 4, 2, 8))
	t.set_stylebox("disabled", "Button", normal)
	for col in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		t.set_color(col, "Button", HC_TEXT if hc else CREAM)
	t.set_color("font_disabled_color", "Button", Color(CREAM, 0.5))
	t.set_font_size("font_size", "Button", FONT_SIZE)
	t.set_constant("h_separation", "Button", 8)


static func _setup_toggles_sliders(t: Theme, hc: bool, text: Color) -> void:
	var on := half_texture("menu/alternador-ligado.png")
	var off := half_texture("menu/alternador-desligado.png")
	for state in ["checked", "checked_disabled", "radio_checked"]:
		t.set_icon(state, "CheckButton", on)
	for state in ["unchecked", "unchecked_disabled", "radio_unchecked"]:
		t.set_icon(state, "CheckButton", off)
	t.set_color("font_color", "CheckButton", text)
	var ring := flat(Color(0, 0, 0, 0), HC_FOCUS if hc else BRASS, 3, 6, 4)
	for type_name in ["CheckButton", "HSlider"]:
		t.set_stylebox("focus", type_name, ring)
	for st in ["normal", "pressed", "hover", "hover_pressed", "disabled"]:
		t.set_stylebox(st, "CheckButton", StyleBoxEmpty.new())
	var track: StyleBox = flat(HC_BG, HC_TEXT, 2, 2, 0) if hc else _track_box()
	t.set_stylebox("slider", "HSlider", track)
	t.set_stylebox("grabber_area", "HSlider", StyleBoxEmpty.new())
	t.set_stylebox("grabber_area_highlight", "HSlider", StyleBoxEmpty.new())
	var knob := half_texture("menu/deslizante-botao.png")
	t.set_icon("grabber", "HSlider", knob)
	t.set_icon("grabber_highlight", "HSlider", knob)
	t.set_icon("grabber_disabled", "HSlider", knob)


static func _track_box() -> StyleBoxFlat:
	var sb := flat(Color(INK, 0.35), INK, 2, 5, 0)
	sb.content_margin_top = 5
	sb.content_margin_bottom = 5
	return sb
