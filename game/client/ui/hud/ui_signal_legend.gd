class_name UiSignalLegend
extends UiBusWidget
## Legenda fixa dos três sinais nos soquetes da arte (painel-legenda-sinais): eco, tempo, perigo.

## [sinal, texto, símbolo]
const ENTRIES := [
	["echo", "Eco", "placa-espiral"],
	["time", "Tempo", "ampulheta"],
	["danger", "Perigo", "perigo"],
]
const ICON_SIZE := Vector2(26, 26)
const ROW_HEIGHT := 32.0
const ICON_GAP := 8.0
const PANEL_SIZE := Vector2(200, 128)


func _init() -> void:
	theme_type_variation = "HudSignals"
	# Tamanho da peça: sem isto o nine-slice encolhe e os soquetes saem de baixo dos ícones.
	custom_minimum_size = UiHudArt.px(PANEL_SIZE)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	add_child(col)
	for entry in ENTRIES:
		var row := HBoxContainer.new()
		row.custom_minimum_size = UiHudArt.px(Vector2(0, ROW_HEIGHT))
		row.add_theme_constant_override("separation", UiHudArt.px(Vector2(ICON_GAP, 0)).x)
		col.add_child(row)
		var icon := UiHudArt.icon(UiHudArt.symbol(entry[2]), ICON_SIZE)
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(icon)
		var label := Label.new()
		label.text = entry[1]
		label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(label)


func entry_texts() -> PackedStringArray:
	var out := PackedStringArray()
	for entry in ENTRIES:
		out.append(entry[1])
	return out
