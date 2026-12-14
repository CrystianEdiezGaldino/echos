class_name UiScale
extends RefCounted
## Escala de interface 80–150%: a raiz da UI ganha `scale` e tamanho = viewport / escala.

const SCALE_MIN := 0.8
const SCALE_MAX := 1.5


static func clamp_scale(value: float) -> float:
	return clampf(value, SCALE_MIN, SCALE_MAX)


static func logical_size(viewport_size: Vector2, ui_scale: float) -> Vector2:
	return viewport_size / clamp_scale(ui_scale)


static func apply(root: Control, viewport_size: Vector2, ui_scale: float) -> void:
	var s := clamp_scale(ui_scale)
	root.set_anchors_preset(Control.PRESET_TOP_LEFT)
	root.pivot_offset = Vector2.ZERO
	root.position = Vector2.ZERO
	root.scale = Vector2(s, s)
	root.size = viewport_size / s
