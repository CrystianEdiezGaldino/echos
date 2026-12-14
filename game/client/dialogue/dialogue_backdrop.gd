class_name DialogueBackdrop
extends ColorRect
## Escurece e desfoca a cena enquanto o diálogo está aberto (shader de tela).

const SHADER := preload("res://client/dialogue/dialogue_backdrop.gdshader")

var strength: float = 0.0:
	set(value):
		strength = clampf(value, 0.0, 1.0)
		(material as ShaderMaterial).set_shader_parameter("strength", strength)
		visible = strength > 0.0


func _init() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("tint", DialogueSkin.DIM)
	material = mat
	color = Color.WHITE
	mouse_filter = Control.MOUSE_FILTER_STOP  # o clique não atravessa para o mundo
	set_anchors_preset(Control.PRESET_TOP_LEFT)  # o DialogueBox dá o tamanho
	visible = false


func fade_to(target: float, seconds: float) -> Tween:
	var tw := create_tween()
	tw.set_ease(Tween.EASE_OUT)
	tw.set_trans(Tween.TRANS_QUAD)
	tw.tween_property(self, "strength", target, seconds)
	return tw
