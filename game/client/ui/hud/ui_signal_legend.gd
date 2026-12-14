class_name UiSignalLegend
extends UiBusWidget
## Legenda fixa dos três sinais: eco (contorno duplo), tempo (anéis), perigo (hachura).

const ENTRIES := [
	["echo", "Eco · contorno duplo"],
	["time", "Tempo · anéis"],
	["danger", "Perigo · hachura"],
]


func _init() -> void:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	add_child(col)
	var colors := {"echo": GameConst.COLOR_ECHO, "time": GameConst.COLOR_TIME, "danger": GameConst.COLOR_DANGER}
	for entry in ENTRIES:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		col.add_child(row)
		row.add_child(UiShape.new(entry[0], colors[entry[0]], 22.0))
		var label := Label.new()
		label.theme_type_variation = "HintLabel"
		label.text = entry[1]
		row.add_child(label)


func entry_texts() -> PackedStringArray:
	var out := PackedStringArray()
	for entry in ENTRIES:
		out.append(entry[1])
	return out
