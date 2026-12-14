class_name StorePreview
extends Control
## Prévia desenhada do item no avatar ou em combate. Só apresentação: usa cores de aquarela
## do produto e nunca as cores de perigo, eco e tempo.

const MODE_AVATAR := "avatar"
const MODE_COMBAT := "combat"
const SKIN := Color("#E3B791")
const SHADOW := Color(0, 0, 0, 0.18)
const BOB_SPEED := 2.2
const BOB_SIZE := 5.0

var item: Dictionary = {}
var mode := MODE_AVATAR
var _t := 0.0


func _init() -> void:
	custom_minimum_size = Vector2(420, 300)
	clip_contents = true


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


func _draw() -> void:
	var w := size.x
	var h := size.y
	draw_rect(Rect2(Vector2.ZERO, size), Color("#7DB6C8") if mode == MODE_AVATAR else Color("#9AA89A"))
	draw_rect(Rect2(0, h * 0.72, w, h * 0.28), Color("#D8C7A3") if mode == MODE_AVATAR else Color("#8E8A72"))
	var base := Vector2(w * (0.5 if mode == MODE_AVATAR else 0.36), h * 0.78)
	if mode == MODE_COMBAT:
		_draw_dummy(Vector2(w * 0.72, h * 0.78))
	_draw_avatar(base)
	_draw_caption(w, h)


func _draw_dummy(base: Vector2) -> void:
	draw_circle(base, 38.0, SHADOW)
	draw_rect(Rect2(base + Vector2(-26, -120), Vector2(52, 110)), Color("#6E7A74"))
	draw_circle(base + Vector2(0, -140), 24.0, Color("#6E7A74"))


func _draw_avatar(base: Vector2) -> void:
	var kind := String(item.get("kind", ""))
	var bob := sin(_t * BOB_SPEED) * BOB_SIZE
	var accent := _accent()
	draw_circle(base, 44.0, SHADOW)
	var top := base + Vector2(0, -150 + bob)
	var body_color := accent if kind in ["outfit", "cape", "awakening"] else Color("#4E5F8F")
	draw_rect(Rect2(top + Vector2(-30, 28), Vector2(60, 90)), body_color)
	draw_circle(top, 28.0, SKIN)
	draw_rect(Rect2(top + Vector2(-30, 112), Vector2(24, 34)), Color("#5B4636"))
	draw_rect(Rect2(top + Vector2(6, 112), Vector2(24, 34)), Color("#5B4636"))
	if kind == "outfit":
		draw_rect(Rect2(top + Vector2(-38, -30), Vector2(76, 12)), accent.darkened(0.2))
		draw_rect(Rect2(top + Vector2(-22, -52), Vector2(44, 26)), accent.darkened(0.2))
	var arm_swing := sin(_t * 5.0) * 0.7 if kind == "emote" else 0.0
	var shoulder := top + Vector2(30, 40)
	draw_line(shoulder, shoulder + Vector2(34, -30).rotated(arm_swing), SKIN, 12.0)
	draw_line(top + Vector2(-30, 40), top + Vector2(-56, 80), SKIN, 12.0)
	if kind == "track":
		_draw_music(top + Vector2(60, -40), accent)


func _draw_music(origin: Vector2, color: Color) -> void:
	for i in 3:
		var r := 16.0 + i * 12.0 + fmod(_t * 14.0, 12.0)
		draw_arc(origin, r, -0.9, 0.9, 12, Color(color, 0.8 - i * 0.2), 3.0)
	draw_circle(origin + Vector2(-6, 6), 7.0, color)
	draw_line(origin + Vector2(0, 6), origin + Vector2(0, -24), color, 3.0)


func _draw_caption(w: float, h: float) -> void:
	var font := ThemeDB.fallback_font
	var text := "Prévia no seu avatar" if mode == MODE_AVATAR else "Prévia em combate"
	draw_string(font, Vector2(14, 28), text, HORIZONTAL_ALIGNMENT_LEFT, w - 28, UiTheme.FONT_SIZE_SMALL, UiTheme.INDIGO)
	if item.is_empty():
		draw_string(font, Vector2(14, h - 14), "Escolha um item", HORIZONTAL_ALIGNMENT_LEFT, w - 28, UiTheme.FONT_SIZE_SMALL, UiTheme.INDIGO)
