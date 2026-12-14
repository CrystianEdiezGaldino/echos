class_name UiMeter
extends Control
## Barra horizontal com texto opcional, marcas e hachura opcional.

var value: float = 0.0
var max_value: float = 1.0
var fill: Color = Color.WHITE
var back: Color = Color(0, 0, 0, 0.55)
var border: Color = UiTheme.BRASS
var ticks: int = 0           # marcas internas (ex.: 3 para dividir 4 s em segundos)
var hatch: bool = false
var text: String = ""
var mark_fraction: float = -1.0   # linha de referência (ex.: histórico mínimo)
var font_size: int = UiTheme.FONT_SIZE_SMALL


func _init(p_fill: Color = Color.WHITE, p_size: Vector2 = Vector2(160, 18)) -> void:
	fill = p_fill
	custom_minimum_size = p_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func fraction() -> float:
	return 0.0 if max_value <= 0.0 else clampf(value / max_value, 0.0, 1.0)


func set_values(p_value: float, p_max: float, p_text: String = "") -> void:
	value = p_value
	max_value = p_max
	text = p_text
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	draw_rect(Rect2(0, 0, w, h), back)
	var fw := w * fraction()
	draw_rect(Rect2(0, 0, fw, h), fill)
	if hatch and fw > 4.0:
		_draw_hatch(fw, h)
	for i in range(1, ticks + 1):
		var x := w * float(i) / float(ticks + 1)
		draw_line(Vector2(x, 0), Vector2(x, h), Color(0, 0, 0, 0.7), 2.0)
	if mark_fraction >= 0.0:
		var mx := w * mark_fraction
		draw_line(Vector2(mx, -2), Vector2(mx, h + 2), UiTheme.CREAM, 2.0)
	draw_rect(Rect2(1, 1, w - 2, h - 2), border, false, 2.0)
	if text != "":
		_draw_text(w, h)


func _draw_hatch(fw: float, h: float) -> void:
	var d := -h
	while d < fw:
		var x0 := maxf(d, 0.0)
		var y0 := h - (x0 - d)
		var x1 := minf(d + h, fw)
		var y1 := h - (x1 - d)
		if x1 > x0:
			draw_line(Vector2(x0, y0), Vector2(x1, y1), Color(0, 0, 0, 0.35), 2.0)
		d += 7.0


func _draw_text(w: float, h: float) -> void:
	var font := get_theme_default_font()
	var y := (h - font.get_height(font_size)) * 0.5 + font.get_ascent(font_size)
	draw_string_outline(font, Vector2(0, y), text, HORIZONTAL_ALIGNMENT_CENTER, w, font_size, 4, UiTheme.INDIGO)
	draw_string(font, Vector2(0, y), text, HORIZONTAL_ALIGNMENT_CENTER, w, font_size, Color.WHITE)
