class_name UiObjectivePanel
extends UiBusWidget
## Objetivo atual abaixo do painel de status (etiqueta-objetivo). Ex.: "Ative os altares · 2/3".

const LABEL_MIN_WIDTH := 240.0
const LABEL_MIN_HEIGHT := 32.0

var label: Label


func _init() -> void:
	theme_type_variation = "HudObjective"
	label = Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = UiHudArt.px(Vector2(LABEL_MIN_WIDTH, 0))
	add_child(label)
	custom_minimum_size = UiHudArt.px(Vector2(LABEL_MIN_WIDTH, LABEL_MIN_HEIGHT))
	visible = false


func _bind_signals() -> void:
	_on(&"objective_changed", _on_objective)


func _on_objective(text: String) -> void:
	label.text = text
	visible = text != ""
