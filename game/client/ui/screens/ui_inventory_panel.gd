class_name UiInventoryPanel
extends PanelContainer
## Inventário aberto com Tab. Nunca pausa o jogo: só mostra e recebe foco do teclado.
## Os dados vêm de fora via `set_items` / `set_currency` (Progressão é dona do conteúdo).
## Fica sobre pergaminho claro: o texto usa as variações "Paper*" do tema do HUD (tinta escura,
## sem contorno), para não sair borrado sobre o papel.

signal closed

const COLUMNS := 6
const SLOT_COUNT := 24
const SLOT_SIZE := Vector2(76, 76)
const COIN_ICON_SIZE := Vector2(36, 36)
const SLOT_FILES := {
	"comum": "inventario/espaco-comum.png",
	"raro": "inventario/espaco-raro.png",
	"reliquia": "inventario/espaco-reliquia.png",
}
const RARITY_MARK := {"comum": "", "raro": "◇", "reliquia": "★"}
const SLOT_NAME_CHARS := 8
const SLOT_FONT := 18
const GRID_GAP := 6
const COIN_GAP := 14
const COLUMN_GAP := 10
const HINT_TEXT := "Setas navegam · Tab ou Esc fecham · o jogo continua"

var slots: Array[Button] = []
var shells_label: Label
var fragments_label: Label
var items: Array = []


func _init() -> void:
	theme_type_variation = "PaperPanel"
	visible = false
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", COLUMN_GAP)
	add_child(col)
	var title := Label.new()
	title.text = "Inventário"
	title.theme_type_variation = "PaperTitle"
	col.add_child(title)
	var coins := HBoxContainer.new()
	coins.add_theme_constant_override("separation", COIN_GAP)
	col.add_child(coins)
	shells_label = _coin_row(coins, "inventario/moeda-concha.png")
	fragments_label = _coin_row(coins, "inventario/moeda-fragmento.png")
	var grid := GridContainer.new()
	grid.columns = COLUMNS
	grid.add_theme_constant_override("h_separation", GRID_GAP)
	grid.add_theme_constant_override("v_separation", GRID_GAP)
	col.add_child(grid)
	for i in SLOT_COUNT:
		var slot := _make_slot()
		grid.add_child(slot)
		slots.append(slot)
	var hint := Label.new()
	hint.theme_type_variation = "PaperHint"
	hint.text = HINT_TEXT
	col.add_child(hint)
	set_currency(0, 0)
	set_items([])


func _make_slot() -> Button:
	var b := Button.new()
	b.custom_minimum_size = SLOT_SIZE
	b.expand_icon = true
	b.clip_text = true
	b.add_theme_font_size_override("font_size", SLOT_FONT)
	b.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	b.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
	b.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
	b.add_theme_stylebox_override("focus", UiTheme.flat(Color(0, 0, 0, 0), UiTheme.HC_FOCUS, 4, 6, 0))
	# A arte do espaço é escura: o nome do item fica claro, com o contorno do HUD.
	for color_name in ["font_color", "font_focus_color", "font_hover_color"]:
		b.add_theme_color_override(color_name, UiTheme.CREAM)
	return b


func _coin_row(parent: Control, file: String) -> Label:
	var row := HBoxContainer.new()
	var icon := TextureRect.new()
	icon.texture = UiTheme.half_texture(file)
	icon.custom_minimum_size = COIN_ICON_SIZE
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(icon)
	var label := Label.new()
	label.theme_type_variation = "PaperCoin"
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
			slots[i].text = "%s%s" % [RARITY_MARK.get(rarity, ""), str(item.get("name", "")).substr(0, SLOT_NAME_CHARS)]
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
