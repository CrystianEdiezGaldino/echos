class_name UiInventoryPanel
extends PanelContainer
## Inventário aberto com Tab. Nunca pausa o jogo: só mostra e recebe foco do teclado.
## Os dados vêm de fora via `set_items` / `set_currency` (Progressão é dona do conteúdo).

signal closed

const COLUMNS := 6
const SLOT_COUNT := 24
const SLOT_FILES := {
	"comum": "inventario/espaco-comum.png",
	"raro": "inventario/espaco-raro.png",
	"reliquia": "inventario/espaco-reliquia.png",
}
const RARITY_MARK := {"comum": "", "raro": "◇", "reliquia": "★"}

var slots: Array[Button] = []
var shells_label: Label
var fragments_label: Label
var items: Array = []


func _init() -> void:
	theme_type_variation = "PaperPanel"
	visible = false
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	add_child(col)
	var title := Label.new()
	title.text = "Inventário"
	title.theme_type_variation = "TitleLabel"
	title.add_theme_color_override("font_color", UiTheme.INK)
	col.add_child(title)
	var coins := HBoxContainer.new()
	coins.add_theme_constant_override("separation", 14)
	col.add_child(coins)
	shells_label = _coin_row(coins, "inventario/moeda-concha.png")
	fragments_label = _coin_row(coins, "inventario/moeda-fragmento.png")
	var grid := GridContainer.new()
	grid.columns = COLUMNS
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	col.add_child(grid)
	for i in SLOT_COUNT:
		var b := Button.new()
		b.custom_minimum_size = Vector2(76, 76)
		b.expand_icon = true
		b.clip_text = true
		b.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
		b.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
		b.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
		b.add_theme_stylebox_override("focus", UiTheme.flat(Color(0, 0, 0, 0), UiTheme.HC_FOCUS, 4, 6, 0))
		b.add_theme_color_override("font_color", UiTheme.INK)
		b.add_theme_color_override("font_focus_color", UiTheme.INK)
		b.add_theme_color_override("font_hover_color", UiTheme.INK)
		grid.add_child(b)
		slots.append(b)
	var hint := Label.new()
	hint.theme_type_variation = "HintLabel"
	hint.add_theme_color_override("font_color", UiTheme.INK)
	hint.text = "Setas navegam · Tab ou Esc fecham · o jogo continua"
	col.add_child(hint)
	set_currency(0, 0)
	set_items([])


func _coin_row(parent: Control, file: String) -> Label:
	var row := HBoxContainer.new()
	var icon := TextureRect.new()
	icon.texture = UiTheme.half_texture(file)
	icon.custom_minimum_size = Vector2(32, 32)
	row.add_child(icon)
	var label := Label.new()
	label.add_theme_color_override("font_color", UiTheme.INK)
	row.add_child(label)
	parent.add_child(row)
	return label


func set_currency(shells: int, fragments: int) -> void:
	shells_label.text = " %d" % shells
	fragments_label.text = " %d" % fragments


## items: [{name: String, rarity: "comum"|"raro"|"reliquia"}]
func set_items(p_items: Array) -> void:
	items = p_items
	for i in slots.size():
		var item: Dictionary = p_items[i] if i < p_items.size() else {}
		var rarity := str(item.get("rarity", "comum"))
		var tex := UiTheme.half_texture(SLOT_FILES.get(rarity, SLOT_FILES["comum"]))
		slots[i].icon = tex
		slots[i].text = ""
		slots[i].tooltip_text = str(item.get("name", ""))
		if not item.is_empty():
			slots[i].text = "%s%s" % [RARITY_MARK.get(rarity, ""), str(item.get("name", "")).substr(0, 8)]
		slots[i].icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		slots[i].vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER


func open() -> void:
	visible = true
	slots[0].grab_focus()


func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()
