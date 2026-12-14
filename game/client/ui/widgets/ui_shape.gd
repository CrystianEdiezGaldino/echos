class_name UiShape
extends Control
## Ícone vetorial de sinalização. A forma carrega o significado; a cor só reforça.
## kinds: echo, echo_empty (contorno duplo) · time (anéis) · danger (hachura) · bell
##        check (confirmado) · blocked (círculo cortado) · no_history (tracejado) · cross (caído)

var kind: String = "echo"
var tint: Color = Color.WHITE


func _init(p_kind: String = "echo", p_tint: Color = Color.WHITE, p_size: float = 28.0) -> void:
	kind = p_kind
	tint = p_tint
	custom_minimum_size = Vector2(p_size, p_size)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_kind(p_kind: String, p_tint: Color) -> void:
	kind = p_kind
	tint = p_tint
	queue_redraw()


func _draw() -> void:
	var c := size * 0.5
	var r := minf(size.x, size.y) * 0.5 - 2.0
	_draw_backing(c)
	match kind:
		"echo": _draw_echo(c, r, true)
		"echo_empty": _draw_echo(c, r, false)
		"time": _draw_time(c, r)
		"danger": _draw_danger()
		"bell": _draw_bell()
		"check": _draw_check(c, r)
		"blocked": _draw_blocked(c, r)
		"no_history": _draw_no_history(c, r)
		"cross": _draw_cross(c, r)


## Fundo índigo: mantém o sinal saturado e legível sobre o papel claro.
func _draw_backing(c: Vector2) -> void:
	if kind == "danger":
		draw_rect(Rect2(Vector2.ZERO, size), UiTheme.INDIGO)
	else:
		draw_circle(c, minf(size.x, size.y) * 0.5, UiTheme.INDIGO)


func _draw_echo(c: Vector2, r: float, filled: bool) -> void:
	draw_arc(c, r, 0.0, TAU, 32, tint, 2.5, true)
	draw_arc(c, r * 0.62, 0.0, TAU, 32, tint, 2.0, true)
	if filled:
		draw_circle(c, r * 0.28, tint)


func _draw_time(c: Vector2, r: float) -> void:
	for f in [1.0, 0.7, 0.4]:
		draw_arc(c, r * f, 0.0, TAU, 32, tint, 2.5, true)
	draw_circle(c, r * 0.12, tint)


func _draw_danger() -> void:
	var w := size.x
	var h := size.y
	draw_rect(Rect2(1, 1, w - 2, h - 2), tint, false, 2.5)
	var step := 7.0
	var d := -h
	while d < w:
		var x0 := d
		var y0 := h
		var x1 := d + h
		var y1 := 0.0
		if x0 < 0.0:
			y0 = h + x0
			x0 = 0.0
		if x1 > w:
			y1 = x1 - w
			x1 = w
		if x1 > x0:
			draw_line(Vector2(x0, y0), Vector2(x1, y1), tint, 2.0)
		d += step


func _draw_bell() -> void:
	var s := minf(size.x, size.y)
	var o := (size - Vector2(s, s)) * 0.5
	var pts := PackedVector2Array([
		Vector2(0.5, 0.08), Vector2(0.68, 0.22), Vector2(0.72, 0.62), Vector2(0.9, 0.8),
		Vector2(0.1, 0.8), Vector2(0.28, 0.62), Vector2(0.32, 0.22)])
	for i in pts.size():
		pts[i] = o + pts[i] * s
	draw_colored_polygon(pts, tint)
	draw_circle(o + Vector2(0.5, 0.9) * s, s * 0.08, tint)


func _draw_check(c: Vector2, r: float) -> void:
	draw_arc(c, r, 0.0, TAU, 32, tint, 2.5, true)
	var pts := PackedVector2Array([c + Vector2(-0.5, 0.0) * r, c + Vector2(-0.12, 0.4) * r, c + Vector2(0.55, -0.4) * r])
	draw_polyline(pts, tint, 3.0, true)


func _draw_blocked(c: Vector2, r: float) -> void:
	draw_arc(c, r, 0.0, TAU, 32, tint, 2.5, true)
	var d := Vector2(0.7, 0.7) * r
	draw_line(c - d, c + d, tint, 3.0, true)


func _draw_no_history(c: Vector2, r: float) -> void:
	var n := 5
	for i in n:
		var a := TAU * float(i) / n
		draw_arc(c, r, a, a + TAU / n * 0.5, 6, tint, 2.5, true)
	draw_line(c + Vector2(-r * 0.4, 0), c + Vector2(r * 0.4, 0), tint, 2.5)


func _draw_cross(c: Vector2, r: float) -> void:
	var d := Vector2(0.6, 0.6) * r
	draw_line(c - d, c + d, tint, 3.0, true)
	draw_line(c + Vector2(-d.x, d.y), c + Vector2(d.x, -d.y), tint, 3.0, true)
