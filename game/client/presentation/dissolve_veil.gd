class_name DissolveVeil
extends ColorRect
## Véu de aguada da narração: a tela se desfaz em papel das bordas para dentro
## (art/shaders/fx_desfazer_aguada.gdshader). progress 0 = invisível, 1 = papel inteiro.

const SHADER := preload("res://art/shaders/fx_desfazer_aguada.gdshader")

var progress: float = 0.0:
	set(value):
		progress = clampf(value, 0.0, 1.0)
		(material as ShaderMaterial).set_shader_parameter("progress", progress)


func _init() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	material = mat
	color = Color.WHITE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


## Anima do papel ausente ao papel inteiro. Devolve o tween para quem espera o fim.
func dissolve(seconds: float) -> Tween:
	visible = true
	progress = 0.0
	var tw := create_tween()
	tw.set_trans(Tween.TRANS_SINE)
	tw.set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(self, "progress", 1.0, seconds)
	return tw


func reset() -> void:
	progress = 0.0
	visible = false
