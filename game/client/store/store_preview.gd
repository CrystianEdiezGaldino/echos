class_name StorePreview
extends Control
## Prévia do item no avatar ou em combate, em tom de aquarela: céu e chão em degradê suave, manchas
## de lavagem, grão de papel no chão e contorno de tinta no boneco. Só apresentação: usa as cores
## do produto e nunca as cores de perigo, eco e tempo. Se existir res://art/ui/telas/fundo-loja.png
## ele vira o fundo; se faltar, a tela desenha o degradê sem erro.

const MODE_AVATAR := "avatar"
const MODE_COMBAT := "combat"
const BACKGROUND_ART := "res://art/ui/telas/fundo-loja.png"
const MIN_SIZE := Vector2(560, 250)
const HORIZON := 0.70
const BASE_Y := 0.80
const BANDS := 18
const GRAIN_COUNT := 240
const GRAIN_SEED := 7
const GRAIN_SIZE := 2.0
const GRAIN_ALPHA := 0.10
const WASH_ALPHA := 0.035
const WASH_RADIUS := 0.14
const WASH_SPOTS := [Vector2(0.18, 0.28), Vector2(0.82, 0.42), Vector2(0.55, 0.80)]
const SKIN := Color("#E3B791")
const INK_LINE := Color("#5B4636")
const DENIM := Color("#4E5F8F")
const HAIR := Color("#5B4636")
const SHADOW_RGBA := Color(0.2, 0.15, 0.1)
const BOB_SPEED := 2.2
const BOB_SIZE := 5.0
const ARM_SWING_SPEED := 5.0
const ARM_SWING_AMOUNT := 0.7
const BODY_ACCENT_KINDS := ["outfit", "cape", "awakening"]
const CAPTION_TEXT_AVATAR := "Prévia no seu avatar"
const CAPTION_TEXT_COMBAT := "Prévia em combate"
const EMPTY_TEXT := "Escolha um item"
const CHIP_PAD := Vector2(12, 6)
const CHIP_FONT := 20
const SKY_AVATAR := [Color("#9FCBDB"), Color("#E4F0EA")]
const GROUND_AVATAR := [Color("#E8D9B4"), Color("#CDB68A")]
const SKY_COMBAT := [Color("#B7C4B0"), Color("#DCE3D2")]
const GROUND_COMBAT := [Color("#A8A38A"), Color("#7F7A62")]

var item: Dictionary = {}
var mode := MODE_AVATAR
var _t := 0.0
var _background: Texture2D


func _init() -> void:
	custom_minimum_size = MIN_SIZE
	clip_contents = true
	if ResourceLoader.exists(BACKGROUND_ART):
		_background = load(BACKGROUND_ART) as Texture2D


func set_item(p_item: Dictionary) -> void:
	item = p_item
	queue_redraw()


func set_mode(p_mode: String) -> void:
	mode = p_mode
	queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _accent() -> Color:
	return Color(String(item.get("accent", "#B08D4F")))


func _is_combat() -> bool:
	return mode == MODE_COMBAT


func _draw() -> void:
	var horizon := size.y * HORIZON
	if _background != null:
		_draw_background_art()
	else:
		_draw_scene(horizon)
	var base := Vector2(size.x * (0.36 if _is_combat() else 0.5), size.y * BASE_Y)
	if _is_combat():
		_draw_dummy(Vector2(size.x * 0.74, size.y * BASE_Y))
	_draw_shadow(base)
	_draw_figure(base)
	_draw_caption()


## Arte de fundo em preenchimento proporcional (cover): corta as bordas, nunca estica.
func _draw_background_art() -> void:
	var tex_size := _background.get_size()
	var fit := maxf(size.x / tex_size.x, size.y / tex_size.y)
	var draw_size := tex_size * fit
	draw_texture_rect(_background, Rect2((size - draw_size) * 0.5, draw_size), false)


func _draw_scene(horizon: float) -> void:
	var sky := SKY_COMBAT if _is_combat() else SKY_AVATAR
	var ground := GROUND_COMBAT if _is_combat() else GROUND_AVATAR
	_draw_gradient(Rect2(0, 0, size.x, horizon), sky[0], sky[1])
	_draw_gradient(Rect2(0, horizon, size.x, size.y - horizon), ground[0], ground[1])
	_draw_washes(sky[0], horizon)
	_draw_grain(horizon)


func _draw_gradient(area: Rect2, top: Color, bottom: Color) -> void:
	var band_h := area.size.y / BANDS
	for i in BANDS:
		var f := (float(i) + 0.5) / BANDS
		draw_rect(Rect2(area.position.x, area.position.y + i * band_h, area.size.x, band_h + 1.0), top.lerp(bottom, f))


## Manchas de lavagem: círculos largos e quase transparentes, como tinta espalhada no papel.
func _draw_washes(color: Color, horizon: float) -> void:
	for spot in WASH_SPOTS:
		var at := Vector2(size.x * spot.x, size.y * spot.y)
		draw_circle(at, size.x * WASH_RADIUS, Color(color, WASH_ALPHA))
		draw_circle(at, size.x * WASH_RADIUS * 0.6, Color(color, WASH_ALPHA))


## Grão de papel no chão: pontos fixos (semente constante), para não tremer a cada quadro.
func _draw_grain(horizon: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = GRAIN_SEED
	var grain := Color(INK_LINE, GRAIN_ALPHA)
	for i in GRAIN_COUNT:
		var p := Vector2(rng.randf() * size.x, horizon + rng.randf() * (size.y - horizon))
		draw_rect(Rect2(p, Vector2(GRAIN_SIZE, GRAIN_SIZE)), grain)


func _draw_dummy(base: Vector2) -> void:
	var gray := Color("#6E7A74")
	_draw_shadow(base, 0.8)
	draw_rect(Rect2(base + Vector2(-26, -120), Vector2(52, 110)), gray)
	draw_circle(base + Vector2(0, -140), 24.0, gray)


func _draw_shadow(base: Vector2, scale_f: float = 1.0) -> void:
	for i in 3:
		var r := (44.0 - i * 9.0) * scale_f
		draw_circle(base, r, Color(SHADOW_RGBA, 0.10 + i * 0.05))


func _draw_figure(base: Vector2) -> void:
	var kind := String(item.get("kind", ""))
	var bob := sin(_t * BOB_SPEED) * BOB_SIZE
	var top := base + Vector2(0, -150 + bob)
	_draw_legs(top)
	_draw_body(top, kind)
	_draw_head(top)
	_draw_arms(top, kind)
	if kind == "track":
		_draw_music(top + Vector2(60, -40), _accent())


func _draw_legs(top: Vector2) -> void:
	var trousers := Color("#5B4636")
	draw_rect(Rect2(top + Vector2(-30, 112), Vector2(24, 34)), trousers)
	draw_rect(Rect2(top + Vector2(6, 112), Vector2(24, 34)), trousers)


func _draw_body(top: Vector2, kind: String) -> void:
	var body_color := _accent() if kind in BODY_ACCENT_KINDS else DENIM
	var rect := Rect2(top + Vector2(-30, 28), Vector2(60, 90))
	draw_rect(rect, body_color)
	draw_rect(rect, INK_LINE, false, 2.0)
	if kind == "outfit":
		var trim := _accent().darkened(0.2)
		draw_rect(Rect2(top + Vector2(-38, -30), Vector2(76, 12)), trim)
		draw_rect(Rect2(top + Vector2(-22, -52), Vector2(44, 26)), trim)


func _draw_head(top: Vector2) -> void:
	draw_circle(top, 28.0, SKIN)
	draw_arc(top, 28.0, 0.0, TAU, 40, INK_LINE, 2.0)
	draw_arc(top + Vector2(0, -6), 26.0, PI * 1.1, PI * 1.9, 20, HAIR, 5.0)


func _draw_arms(top: Vector2, kind: String) -> void:
	var swing := sin(_t * ARM_SWING_SPEED) * ARM_SWING_AMOUNT if kind == "emote" else 0.0
	var shoulder := top + Vector2(30, 40)
	draw_line(shoulder, shoulder + Vector2(34, -30).rotated(swing), SKIN, 12.0)
	draw_line(top + Vector2(-30, 40), top + Vector2(-56, 80), SKIN, 12.0)


func _draw_music(origin: Vector2, color: Color) -> void:
	for i in 3:
		var r := 16.0 + i * 12.0 + fmod(_t * 14.0, 12.0)
		draw_arc(origin, r, -0.9, 0.9, 12, Color(color, 0.8 - i * 0.2), 3.0)
	draw_circle(origin + Vector2(-6, 6), 7.0, color)
	draw_line(origin + Vector2(0, 6), origin + Vector2(0, -24), color, 3.0)


func _draw_caption() -> void:
	var text_value := CAPTION_TEXT_COMBAT if _is_combat() else CAPTION_TEXT_AVATAR
	_draw_chip(Vector2(14, 14), text_value)
	if item.is_empty():
		_draw_chip(Vector2(14, size.y - 52), EMPTY_TEXT)


func _draw_chip(at: Vector2, text_value: String) -> void:
	var font := get_theme_default_font()
	var text_size := font.get_string_size(text_value, HORIZONTAL_ALIGNMENT_LEFT, -1, CHIP_FONT)
	var box := Rect2(at, text_size + CHIP_PAD * 2.0)
	draw_rect(box, Color(StoreStyle.PAPER, 0.92))
	draw_rect(box, INK_LINE, false, 1.0)
	draw_string(font, at + Vector2(CHIP_PAD.x, CHIP_PAD.y + text_size.y * 0.8), text_value,
		HORIZONTAL_ALIGNMENT_LEFT, -1, CHIP_FONT, INK_LINE)
