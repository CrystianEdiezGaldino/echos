class_name UiHudArt
extends RefCounted
## Peças da arte nova do HUD (art/ui/hud) e ajudantes de desenho. As medidas são lógicas da
## forja (1280 × 720) e o HUD tem 1920 × 1080: cada medida passa por `px`. Os PNGs são o dobro
## do lógico; a moldura reduzida para 0,75 do PNG já sai no tamanho final em pixels do HUD.

const SCALE := 1.5
const PNG_TO_HUD := 0.75
const MINIMAP_SIZE := Vector2(208, 208)
const MINIMAP_RING := 0.74            # miolo de papel em relação à moldura (77 / 104)
const ZOOM_SIZE := Vector2(30, 30)
const ZOOM_GAP := 8.0
const MINIMAP_RANGE_DEFAULT := 20.0
const MINIMAP_RANGE_MIN := 10.0
const MINIMAP_RANGE_MAX := 40.0
const MINIMAP_ZOOM_STEP := 5.0
const MARKER_SIZE := Vector2(40, 40)
const MARKER_FONT := 20
const SYMBOL_DIR := "simbolos/"
const HUD_DIR := "hud/"
const PORTRAIT_DIR := "retratos/"
const ACCENTS := {
	"á": "a", "à": "a", "â": "a", "ã": "a", "ä": "a", "é": "e", "è": "e", "ê": "e", "ë": "e",
	"í": "i", "ì": "i", "î": "i", "ï": "i", "ó": "o", "ò": "o", "ô": "o", "õ": "o", "ö": "o",
	"ú": "u", "ù": "u", "û": "u", "ü": "u", "ç": "c", "ñ": "n",
}

static var _scaled: Dictionary = {}


## Id do retrato: o campo `portrait` das estatísticas, ou o nome em minúsculas, sem acento.
static func portrait_key(stats: Dictionary, fallback_id: String) -> String:
	var explicit := str(stats.get("portrait", ""))
	if explicit != "":
		return explicit
	return portrait_id(str(stats.get("name", fallback_id)))


static func portrait_id(raw: String) -> String:
	var out := raw.strip_edges().to_lower()
	for accented in ACCENTS.keys():
		out = out.replace(accented, ACCENTS[accented])
	return out.replace(" ", "_")


## Retrato pintado em art/ui/retratos/<id>.png. Nulo se o arquivo ainda não existe.
static func portrait(portrait_key_value: String) -> Texture2D:
	if portrait_key_value == "":
		return null
	var path := UiTheme.ART + PORTRAIT_DIR + portrait_key_value + ".png"
	if not ResourceLoader.exists(path):
		return null
	return load(path) as Texture2D


## Medida lógica da forja convertida para pixels do HUD.
static func px(logical: Vector2) -> Vector2:
	return logical * SCALE


## Textura de uma peça de art/ui/hud (sem o caminho nem a extensão).
static func hud(piece: String) -> Texture2D:
	if piece == "":
		return null
	return UiTheme.full_texture(HUD_DIR + piece + ".png")


## Símbolo de art/ui/simbolos (ex.: "ampulheta").
static func symbol(symbol_name: String) -> Texture2D:
	return UiTheme.full_texture(SYMBOL_DIR + symbol_name + ".png")


## Peça reduzida para o tamanho final do HUD (cache), para caixas de nine-slice.
static func scaled(piece: String) -> Texture2D:
	if _scaled.has(piece):
		return _scaled[piece] as Texture2D
	var src := hud(piece)
	if src == null:
		return null
	var img := src.get_image()
	if img == null:
		return src
	if img.is_compressed():
		img.decompress()
	var w := maxi(roundi(img.get_width() * PNG_TO_HUD), 1)
	var h := maxi(roundi(img.get_height() * PNG_TO_HUD), 1)
	img.resize(w, h, Image.INTERPOLATE_LANCZOS)
	var out := ImageTexture.create_from_image(img)
	_scaled[piece] = out
	return out


## Caixa nine-slice da peça. `margin` e `pad` em lógico: esquerda, topo, direita, base.
static func frame(piece: String, margin: Vector4, pad: Vector4) -> StyleBox:
	var tex := scaled(piece)
	if tex == null:
		return UiTheme.flat(UiTheme.INDIGO, UiTheme.BRASS)
	var m := margin * SCALE
	var p := pad * SCALE
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = m.x
	sb.texture_margin_top = m.y
	sb.texture_margin_right = m.z
	sb.texture_margin_bottom = m.w
	sb.content_margin_left = p.x
	sb.content_margin_top = p.y
	sb.content_margin_right = p.z
	sb.content_margin_bottom = p.w
	return sb


## Ícone de textura esticada num tamanho lógico, sem capturar o mouse.
static func icon(tex: Texture2D, logical: Vector2) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex
	r.stretch_mode = TextureRect.STRETCH_SCALE
	# Sem isto o tamanho mínimo vira o do PNG (128 px nos símbolos) e o ícone estoura a caixa.
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.custom_minimum_size = px(logical)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r
