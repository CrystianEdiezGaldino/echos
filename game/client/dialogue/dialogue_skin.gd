class_name DialogueSkin
extends RefCounted
## Medidas, cores e peças da tela de diálogo. Peças feitas na forja (projeto echoes-of-fate,
## source/ui/dialogo, pergaminho de _pergaminho.ts), exportadas em dobro e lidas pela metade.
##
## Geometria (canvas de 1920 × 1080, escala de interface 1,0):
##  - retrato: 60% da altura da tela, 4:5, 2% da borda esquerda, 15% cortado pela borda de baixo;
##  - faixa de texto atrás do retrato, de ponta a ponta, 230 px de altura, 18 px acima da borda;
##  - placa do nome sobre a base do retrato, inclinada 3°;
##  - escolhas à direita do retrato, empilhadas logo acima da faixa.

# --- Retrato (em fração do viewport; não segue a escala de interface por inteiro) ---
const PORTRAIT_HEIGHT_FRAC := 0.6
const PORTRAIT_ASPECT := 0.8          # largura / altura do arquivo (1024 × 1280)
const PORTRAIT_LEFT_FRAC := 0.02
const PORTRAIT_VISIBLE_FRAC := 0.85   # o resto fica abaixo da borda de baixo
const PORTRAIT_SCALE_GAIN := 0.5      # metade do ganho da escala de interface vai para o retrato
const PORTRAIT_PLATE_Y := 855.0 / 1280.0  # centro da placa na altura do arquivo

# --- Peças em pixels lógicos da interface ---
const BAND_HEIGHT := 230.0
const BAND_SIDE := 18.0
const BAND_BOTTOM := 18.0
const BAND_SLICE := Vector4i(90, 60, 90, 60)   # esquerda, cima, direita, baixo (px da textura reduzida)
const TEXT_GAP := 34.0                 # do retrato até o texto
const TEXT_RIGHT := 96.0
const TEXT_TOP := 44.0
const TEXT_BOTTOM := 52.0
const HINT_OFFSET := Vector2(-110.0, -44.0)
const PLATE_SIZE := Vector2(420, 84)
const PLATE_TILT_DEG := -3.0
const CHOICE_SIZE := Vector2(640, 66)
const CHOICE_SLICE := 50
const CHOICE_GAP := 14.0
const CHOICE_LEFT_GAP := 64.0          # do retrato até a coluna de escolhas
const CHOICE_ABOVE_BAND := 18.0
const CHOICE_TEXT_PAD := Vector2(46, 0)
const TAG_SIZE := Vector2(250, 38)
const TAG_INDENT := 40.0
const TAG_RISE := 8.0                   # a etiqueta sobe um pouco sob a faixa da escolha
const MARK_SIZE := Vector2(44, 44)
const MAX_CHOICES := 4

# --- Texto ---
const FONT_TEXT := 30
const FONT_GESTURE := 26
const FONT_NAME := 32
const FONT_CHOICE := 26
const FONT_TAG := 19
const FONT_HINT := 19
const FONT_INITIAL := 140
const CHARS_PER_SECOND := 46.0
const LINE_SPACING := 4

# --- Cores (sem preto puro) ---
const INK := Color("#2B2C45")           # índigo de tinta sobre o papel
const SEPIA := Color("#5B4636")
const GESTURE := Color("#7A5A44")
const CREAM := Color("#F4ECDC")
const ECO := Color("#54E5EE")
const TEMPO := Color("#FFC85C")
const DIM := Color("#182641")           # índigo do escurecimento do fundo
const HINT := Color("#6E5A48")

# --- Animação ---
const OPEN_SECONDS := 0.32
const CLOSE_SECONDS := 0.2
const BACKDROP_SECONDS := 0.28
const PORTRAIT_SLIDE_PX := 90.0
const BAND_RISE_PX := 36.0
const PLATE_DELAY := 0.12
const SWAP_SECONDS := 0.16
const CHOICE_SECONDS := 0.2
const CHOICE_STAGGER := 0.07
const CHOICE_SLIDE_PX := 28.0

const ART_DIR := "dialogo/"

static var _text_font: Font
static var _italic_font: Font


static func texture(file: String) -> Texture2D:
	return UiTheme.half_texture(ART_DIR + file)


static func text_font() -> Font:
	if _text_font == null:
		var f := SystemFont.new()
		f.font_names = PackedStringArray(UiTheme.SERIF_NAMES)
		_text_font = f
	return _text_font


static func italic_font() -> Font:
	if _italic_font == null:
		var f := SystemFont.new()
		f.font_names = PackedStringArray(UiTheme.SERIF_NAMES)
		f.font_italic = true
		_italic_font = f
	return _italic_font


static func nine(file: String, slice: Vector4i) -> NinePatchRect:
	var n := NinePatchRect.new()
	n.texture = texture(file)
	n.patch_margin_left = slice.x
	n.patch_margin_top = slice.y
	n.patch_margin_right = slice.z
	n.patch_margin_bottom = slice.w
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return n


static func style(file: String, slice: int, pad: Vector2) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = texture(file)
	sb.texture_margin_left = slice
	sb.texture_margin_right = slice
	sb.content_margin_left = pad.x
	sb.content_margin_right = pad.x
	sb.content_margin_top = pad.y
	sb.content_margin_bottom = pad.y
	return sb


## Liga/desliga movimento: com movimento reduzido só há fusão (sem deslize nem escala).
static func reduced() -> bool:
	return UiMotion.reduced_motion()
