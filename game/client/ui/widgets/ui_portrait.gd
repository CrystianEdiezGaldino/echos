class_name UiPortrait
extends Control
## Retrato de personagem: usa res://art/ui/retratos/<id>.png quando existir;
## senão, a inicial do nome num círculo dourado.

const PORTRAIT_DIR := "res://art/ui/retratos/"
const RING_WIDTH := 4.0
const RING_INSET := 2.0
const INITIAL_RATIO := 0.52
const DISC_COLOR := Color("#1B2B48")
const GOLD := Color("#C9A25A")
const LETTER_COLOR := Color("#F4ECDC")
const FALLBACK_INITIAL := "?"

var texture: Texture2D
var initial: String = FALLBACK_INITIAL


func setup(id: String, display_name: String, diameter: float) -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	custom_minimum_size = Vector2(diameter, diameter)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	initial = display_name.substr(0, 1).to_upper() if display_name != "" else FALLBACK_INITIAL
	texture = _load_texture(id)
	if not resized.is_connected(queue_redraw):
		resized.connect(queue_redraw)
	queue_redraw()


static func portrait_path(id: String) -> String:
	return PORTRAIT_DIR + id + ".png"


static func _load_texture(id: String) -> Texture2D:
	if id == "":
		return null
	var path := portrait_path(id)
	if not ResourceLoader.exists(path):
		return null
	return load(path) as Texture2D


func _draw() -> void:
	var radius := minf(size.x, size.y) * 0.5
	var center := size * 0.5
	if texture != null:
		draw_texture_rect(texture, Rect2(Vector2.ZERO, size), false)
	else:
		_draw_initial(center, radius)
	draw_arc(center, radius - RING_INSET - RING_WIDTH * 0.5, 0.0, TAU, 64, GOLD, RING_WIDTH, true)


func _draw_initial(center: Vector2, radius: float) -> void:
	draw_circle(center, radius, GOLD)
	draw_circle(center, radius - RING_WIDTH * 2.0, DISC_COLOR)
	var font := UiTheme.serif_font()
	var font_size := int(radius * INITIAL_RATIO * 2.0)
	var text_size := font.get_string_size(initial, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var baseline := center.y + (font.get_ascent(font_size) - font.get_descent(font_size)) * 0.5
	draw_string(font, Vector2(center.x - text_size.x * 0.5, baseline), initial,
		HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, LETTER_COLOR)
