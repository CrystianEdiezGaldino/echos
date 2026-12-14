class_name UiBackdrop
extends Control
## Fundo das telas de menu: usa res://art/ui/telas/fundo-menu.png quando o arquivo existir;
## senão, um degradê azul suave com vinheta. Não quebra se o arquivo faltar.

const ART_PATH := "res://art/ui/telas/fundo-menu.png"
const TOP_COLOR := Color("#3A6F8F")
const BOTTOM_COLOR := Color("#16294A")
const VIGNETTE_CLEAR := Color(0.02, 0.03, 0.06, 0.0)
const VIGNETTE_EDGE := Color(0.02, 0.03, 0.06, 0.45)
const VIGNETTE_START := 0.62
const GRADIENT_RESOLUTION := 256


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_layer(_base_texture(), TextureRect.STRETCH_KEEP_ASPECT_COVERED))
	add_child(_layer(_vignette_texture(), TextureRect.STRETCH_SCALE))


static func has_art() -> bool:
	return ResourceLoader.exists(ART_PATH)


static func _layer(tex: Texture2D, mode: TextureRect.StretchMode) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = tex
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = mode
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect


static func _base_texture() -> Texture2D:
	if has_art():
		var art := load(ART_PATH) as Texture2D
		if art != null:
			return art
	var grad := Gradient.new()
	grad.set_colors(PackedColorArray([TOP_COLOR, BOTTOM_COLOR]))
	grad.set_offsets(PackedFloat32Array([0.0, 1.0]))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_LINEAR
	tex.fill_from = Vector2(0.5, 0.0)
	tex.fill_to = Vector2(0.5, 1.0)
	tex.width = GRADIENT_RESOLUTION
	tex.height = GRADIENT_RESOLUTION
	return tex


static func _vignette_texture() -> Texture2D:
	var grad := Gradient.new()
	grad.set_colors(PackedColorArray([VIGNETTE_CLEAR, VIGNETTE_CLEAR, VIGNETTE_EDGE]))
	grad.set_offsets(PackedFloat32Array([0.0, VIGNETTE_START, 1.0]))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = GRADIENT_RESOLUTION
	tex.height = GRADIENT_RESOLUTION
	return tex
