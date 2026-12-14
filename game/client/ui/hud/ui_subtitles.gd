class_name UiSubtitles
extends UiBusWidget
## Legendas com direção do som (<< esquerda, >> direita, ^ à frente, v atrás), na faixa-legenda.

const DIRECTION_THRESHOLD := 0.35
const LABEL_MIN_WIDTH := 600.0

var label: Label
var left: float = 0.0
var view_right: Vector3 = Vector3.RIGHT
var view_forward: Vector3 = Vector3.FORWARD


func _init() -> void:
	theme_type_variation = "HudLegend"
	label = Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = UiHudArt.px(Vector2(LABEL_MIN_WIDTH, 0))
	add_child(label)
	visible = false


func _bind_signals() -> void:
	_on(&"subtitle", _on_subtitle)


func direction_marker(direction: Vector3) -> String:
	var flat := Vector3(direction.x, 0.0, direction.z)
	if flat.length() < 0.001:
		return ""
	flat = flat.normalized()
	var side := flat.dot(view_right)
	var front := flat.dot(view_forward)
	if absf(side) >= DIRECTION_THRESHOLD and absf(side) >= absf(front) * 0.6:
		return "<< " if side < 0.0 else ">> "
	return "^ " if front >= 0.0 else "v "


func tick(delta: float) -> void:
	if left > 0.0:
		left -= delta
		if left <= 0.0:
			visible = false


func _process(delta: float) -> void:
	tick(delta)


func _on_subtitle(text: String, direction: Vector3, duration: float) -> void:
	if not bool(UiTheme.setting("subtitles", true)):
		return
	label.text = direction_marker(direction) + text
	left = maxf(duration, 0.5)
	visible = true
