class_name UiSkillArt
extends RefCounted
## ⚠ BARRA DE TÉCNICAS TRANCADA. O criador aprovou este visual e pediu, em 13/12/2026, que ele
## não seja mexido em hipótese nenhuma. Não altere este arquivo, as medidas, a ordem de desenho
## nem as peças de art/ui/hud e art/ui/icones que ele usa, sem pedido explícito do criador.
## O teste tests/ui/test_skillbar_lock.gd falha se algo mudar (regra 8 do CONTRATOS.md).
## Medidas e desenho da barra de técnicas feita na forja (Interface/hud e Interface/icones,
## padrão aprovado em 13/12/2026, ver 08-Interface-Audio). As medidas vêm da forja em
## unidades de uma tela de 1280 × 720; o HUD tem 1920 × 1080, então tudo é multiplicado por SCALE.
## Os PNGs foram exportados em dobro e são desenhados direto no tamanho final.

const SCALE := 1.5
const PANEL := Vector2(860, 130)
const SLOT := Vector2(80, 80)
const ICON := Vector2(64, 64)
const VEIL := Vector2(64, 64)
const KEY_PLATE := Vector2(36, 30)
const AWAKEN := Vector2(120, 120)
const ECHO_ICON := Vector2(60, 60)
const CHARGE := Vector2(26, 30)
const DOT := Vector2(20, 20)

const SLOT_X := {"q": 132.0, "r": 216.0, "f": 300.0, "c": 384.0}
const SLOT_Y := 66.0
const AWAKEN_CENTER := Vector2(492, 64)
const ECHO_CENTER := Vector2(600, 66)
const CHARGE_CENTERS: Array[Vector2] = [Vector2(648, 64), Vector2(672, 64)]
const DOT_X: Array[float] = [724.0, 752.0, 780.0, 808.0]
const DOT_Y := 72.0
const KEY_Y := 104.0
## Retângulo do eco (V) dentro do painel, em unidades da forja.
const ECHO_AREA := Rect2(566, 26, 256, 96)

const KEY_FONT := 14
const COOLDOWN_FONT := 26
const TEXT_OUTLINE := 6
const KEY_TEXT_MARGIN := 6.0
const VEIL_STEPS := 72
const VEIL_FULL := 0.999
const DIM := Color(1, 1, 1, 0.55)
const SHADOW := Color("#101a30")

const DEFAULT_AFFINITY := "mare"
## Ícone de cada espaço por afinidade (04-Combate, "Doze técnicas do lançamento").
const ICONS := {
	"mare": {"q": "mare-arco", "r": "mare-corrente", "f": "mare-lago", "c": "mare-cupula"},
	"brasa": {"q": "brasa-faisca", "r": "brasa-rastro", "f": "brasa-fornalha", "c": "brasa-estopim"},
	"vendaval": {"q": "vendaval-lamina", "r": "vendaval-salto", "f": "vendaval-vortice", "c": "vendaval-moncao"},
}


## Centro de um espaço (q, r, f, c ou t) em unidades da forja.
static func slot_center(slot: String) -> Vector2:
	if slot == "t":
		return AWAKEN_CENTER
	return Vector2(float(SLOT_X.get(slot, 0.0)), SLOT_Y)


static func slot_size(slot: String) -> Vector2:
	return AWAKEN if slot == "t" else SLOT


## Retângulo final (pixels do HUD) de uma peça, relativo a `origin` (unidades da forja).
static func rect(center: Vector2, size: Vector2, origin: Vector2 = Vector2.ZERO) -> Rect2:
	return Rect2((center - size * 0.5 - origin) * SCALE, size * SCALE)


static func icon_name(affinity: String, slot: String) -> String:
	var table: Dictionary = ICONS.get(affinity, ICONS[DEFAULT_AFFINITY])
	return str(table.get(slot, ""))


static func hud_texture(piece: String) -> Texture2D:
	return UiTheme.full_texture("hud/%s.png" % piece)


static func icon_texture(piece: String) -> Texture2D:
	return UiTheme.full_texture("icones/%s.png" % piece)


static func draw_piece(ci: CanvasItem, tex: Texture2D, area: Rect2, tint: Color = Color.WHITE) -> void:
	if tex != null:
		ci.draw_texture_rect(tex, area, false, tint)


## Véu de recarga: cobre a fração que falta, em sentido horário a partir das 12 h.
static func draw_veil(ci: CanvasItem, tex: Texture2D, area: Rect2, fraction: float) -> void:
	if tex == null or fraction <= 0.0:
		return
	if fraction >= VEIL_FULL:
		ci.draw_texture_rect(tex, area, false)
		return
	var points := veil_points(fraction)
	var verts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	for p in points:
		verts.append(area.position + (p + Vector2(0.5, 0.5)) * area.size)
		uvs.append(p + Vector2(0.5, 0.5))
		colors.append(Color.WHITE)
	ci.draw_polygon(verts, colors, uvs, tex)


## Leque no quadrado unitário centrado em zero: centro, depois a borda do quadrado
## das 12 h até `fraction` da volta, com os cantos incluídos.
static func veil_points(fraction: float) -> PackedVector2Array:
	var start := -PI * 0.5
	var sweep := clampf(fraction, 0.0, 1.0) * TAU
	var angles: Array[float] = []
	for i in VEIL_STEPS + 1:
		angles.append(start + sweep * float(i) / VEIL_STEPS)
	for k in 4:
		var corner := -PI * 0.75 + float(k) * PI * 0.5
		while corner < start:
			corner += TAU
		if corner < start + sweep:
			angles.append(corner)
	angles.sort()
	var out := PackedVector2Array([Vector2.ZERO])
	for a in angles:
		var d := Vector2(cos(a), sin(a))
		out.append(d * (0.5 / maxf(absf(d.x), absf(d.y))))
	return out


## Placa da tecla com a letra em creme, centrada em `center` (pixels locais).
static func draw_key(ci: CanvasItem, center: Vector2, text: String) -> void:
	var area := Rect2(center - KEY_PLATE * SCALE * 0.5, KEY_PLATE * SCALE)
	draw_piece(ci, hud_texture("tecla-placa"), area)
	var max_w := area.size.x - KEY_TEXT_MARGIN * 2.0
	draw_label(ci, center, text, KEY_FONT * SCALE, max_w)


## Texto creme com contorno escuro, centrado em `center`; encolhe para caber em `max_w`.
static func draw_label(ci: CanvasItem, center: Vector2, text: String, font_size: float, max_w: float = -1.0) -> void:
	if text == "":
		return
	var font := UiTheme.serif_font()
	var fs := int(font_size)
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	if max_w > 0.0 and w > max_w:
		fs = maxi(int(fs * max_w / w), 8)
		w = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var base := Vector2(center.x - w * 0.5, center.y + (font.get_ascent(fs) - font.get_descent(fs)) * 0.5)
	ci.draw_string_outline(font, base, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, TEXT_OUTLINE, SHADOW)
	ci.draw_string(font, base, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UiTheme.CREAM)
