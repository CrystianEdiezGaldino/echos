class_name PaperStrip
extends ColorRect
## Faixa de papel (shader art/shaders/fx_faixa_papel.gdshader) para legenda e cartão.
## O tamanho vai para o shader em pixels, então a borda não se estica.

const SHADER := preload("res://art/shaders/fx_faixa_papel.gdshader")


func _init() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	material = mat
	color = Color.WHITE
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_strip(rect: Rect2) -> void:
	position = rect.position
	size = rect.size
	(material as ShaderMaterial).set_shader_parameter("size_px", rect.size)
