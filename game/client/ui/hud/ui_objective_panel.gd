class_name UiObjectivePanel
extends UiBusWidget
## Objetivo atual abaixo do retrato. Ex.: "Ative os altares · 2/3".

var label: Label


func _init() -> void:
	label = Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(280, 0)
	add_child(label)
	visible = false


func _bind_signals() -> void:
	_on(&"objective_changed", _on_objective)


func _on_objective(text: String) -> void:
	label.text = "◆ " + text if text != "" else ""
	visible = text != ""
