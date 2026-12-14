class_name UiStatusPanel
extends UiBusWidget
## Retrato, placa com o nome, barras de PV e mana, marca de caído e equipe (canto superior
## esquerdo), montados sobre a arte da forja (painel-status, retrato-jogador, barras).

const FLASH_SECONDS := 0.25
const MAX_TEAM_ROWS := GameConst.MAX_PLAYERS - 1
const HP_FILL := "barra-vida"
const MANA_FILL := "barra-mana"
const TRACK := "barra-trilho"
const FLASH_TINT := Color(2.0, 2.0, 2.0, 1.0)
const PORTRAIT_SIZE := 112.0
const TEAM_PORTRAIT_SIZE := 60.0
const TEAM_BAR_SIZE := Vector2(60, 8)
const HEAD_BAR_SIZE := Vector2(214, 18)
const NAME_PLATE_SIZE := Vector2(150, 30)
const DOWNED_MARK_SIZE := 52.0
const DOWNED_ICON_SIZE := Vector2(24, 24)
const PORTRAIT_FONT := 40
const TEAM_FONT := 24
const TEAM_NAME_FONT := 17
const TEAM_CAPTION_WIDTH := 120.0
const HEAD_GAP := 12.0
const DOWNED_SUFFIX := " (caído)"

var portrait: Label
var name_label: Label
var hp_meter: UiArtMeter
var mana_meter: UiArtMeter
var state_label: Label
var state_icon: TextureRect
var team_box: HBoxContainer
var downed_mark: TextureRect
var _team_rows: Dictionary = {}   # id -> {"box", "label", "meter", "mark", "name", "downed"}
var _flash_left: float = 0.0


func _init() -> void:
	theme_type_variation = "HudStatus"
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", UiHudArt.px(Vector2(0, 10)).y)
	add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", UiHudArt.px(Vector2(HEAD_GAP, 0)).x)
	col.add_child(head)
	portrait = _make_portrait(PORTRAIT_SIZE, "retrato-jogador", PORTRAIT_FONT)
	head.add_child(portrait)
	downed_mark = _make_mark(portrait)
	head.add_child(_bars_column())
	var state_row := HBoxContainer.new()
	state_row.add_theme_constant_override("separation", UiHudArt.px(Vector2(6, 0)).x)
	col.add_child(state_row)
	state_icon = UiHudArt.icon(UiHudArt.symbol("caido"), DOWNED_ICON_SIZE)
	state_row.add_child(state_icon)
	state_label = Label.new()
	state_row.add_child(state_label)
	state_row.visible = false
	team_box = HBoxContainer.new()
	team_box.alignment = BoxContainer.ALIGNMENT_CENTER
	team_box.add_theme_constant_override("separation", UiHudArt.px(Vector2(14, 0)).x)
	col.add_child(team_box)
	_show_local("—", 0.0, 1.0, 0.0, 1.0)


func _bind_signals() -> void:
	_on(&"player_stats_changed", _on_stats)
	_on(&"player_damaged", _on_damaged)
	_on(&"player_downed", _on_downed)
	_on(&"player_revived", _on_revived)


func member_ids() -> Array:
	return _team_rows.keys()


func tick(delta: float) -> void:
	if _flash_left <= 0.0:
		return
	_flash_left -= delta
	if _flash_left <= 0.0:
		hp_meter.fill = Color.WHITE
		hp_meter.queue_redraw()


func _process(delta: float) -> void:
	tick(delta)


# --- Montagem ---

func _bars_column() -> VBoxContainer:
	var bars := VBoxContainer.new()
	bars.add_theme_constant_override("separation", UiHudArt.px(Vector2(0, 6)).y)
	var plate := PanelContainer.new()
	plate.theme_type_variation = "HudNamePlate"
	plate.custom_minimum_size = UiHudArt.px(NAME_PLATE_SIZE)
	plate.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	name_label = Label.new()
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	plate.add_child(name_label)
	bars.add_child(plate)
	hp_meter = UiArtMeter.new(HP_FILL, TRACK, UiHudArt.px(HEAD_BAR_SIZE))
	bars.add_child(hp_meter)
	mana_meter = UiArtMeter.new(MANA_FILL, TRACK, UiHudArt.px(HEAD_BAR_SIZE))
	bars.add_child(mana_meter)
	return bars


## Retrato: o Label leva a inicial e a moldura da arte cobre por cima (o miolo é transparente).
func _make_portrait(diameter: float, piece: String, font_px: int) -> Label:
	var label := Label.new()
	label.custom_minimum_size = UiHudArt.px(Vector2(diameter, diameter))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_px)
	var frame := UiHudArt.icon(UiHudArt.hud(piece), Vector2(diameter, diameter))
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	label.add_child(frame)
	return label


func _make_mark(host: Control) -> TextureRect:
	var mark := UiHudArt.icon(UiHudArt.hud("marca-caido"), Vector2(DOWNED_MARK_SIZE, DOWNED_MARK_SIZE))
	mark.size = mark.custom_minimum_size
	mark.position = (host.custom_minimum_size - mark.size) * 0.5
	mark.visible = false
	host.add_child(mark)
	return mark


# --- Dados ---

func _on_stats(p_id: String, stats: Dictionary) -> void:
	if local_id == "":
		local_id = p_id
	if p_id == local_id:
		_show_local(str(stats.get("name", p_id)), float(stats.get("hp", 0.0)), float(stats.get("hp_max", 1.0)),
			float(stats.get("mana", 0.0)), float(stats.get("mana_max", 1.0)))
		return
	_update_member(p_id, stats)


func _show_local(p_name: String, hp: float, hp_max: float, mana: float, mana_max: float) -> void:
	name_label.text = p_name
	portrait.text = p_name.substr(0, 1).to_upper()
	hp_meter.set_values(hp, hp_max, "PV %d/%d" % [int(hp), int(hp_max)])
	mana_meter.set_values(mana, mana_max, "Mana %d/%d" % [int(mana), int(mana_max)])


func _update_member(p_id: String, stats: Dictionary) -> void:
	if not _team_rows.has(p_id):
		if _team_rows.size() >= MAX_TEAM_ROWS:
			return
		_team_rows[p_id] = _make_row()
	var row: Dictionary = _team_rows[p_id]
	var hp := float(stats.get("hp", 0.0))
	var hp_max := float(stats.get("hp_max", 1.0))
	row["name"] = str(stats.get("name", p_id))
	(row["portrait"] as Label).text = str(row["name"]).substr(0, 1).to_upper()
	_refresh_row_label(row)
	(row["meter"] as UiArtMeter).set_values(hp, hp_max)


func _make_row() -> Dictionary:
	var card := VBoxContainer.new()
	card.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_theme_constant_override("separation", UiHudArt.px(Vector2(0, 4)).y)
	var portrait_label := _make_portrait(TEAM_PORTRAIT_SIZE, "retrato-grupo", TEAM_FONT)
	card.add_child(portrait_label)
	var mark := _make_mark(portrait_label)
	var meter := UiArtMeter.new(HP_FILL, TRACK, UiHudArt.px(TEAM_BAR_SIZE))
	card.add_child(meter)
	var caption := Label.new()
	caption.add_theme_font_size_override("font_size", TEAM_NAME_FONT)
	caption.clip_text = true
	caption.custom_minimum_size = Vector2(UiHudArt.px(Vector2(TEAM_CAPTION_WIDTH, 0)).x, 0)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card.add_child(caption)
	for child in card.get_children():
		(child as Control).size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	team_box.add_child(card)
	return {"box": card, "label": caption, "meter": meter, "mark": mark, "portrait": portrait_label,
		"name": "", "downed": false}


func _refresh_row_label(row: Dictionary) -> void:
	var base := str(row["name"])
	var downed := bool(row["downed"])
	(row["label"] as Label).text = base + (DOWNED_SUFFIX if downed else "")
	(row["mark"] as TextureRect).visible = downed


func _on_damaged(p_id: String, _amount: int, _source: String) -> void:
	if not _is_local(p_id) or bool(UiTheme.setting("reduce_flashes", false)):
		return
	_flash_left = FLASH_SECONDS
	hp_meter.fill = FLASH_TINT
	hp_meter.queue_redraw()


func _on_downed(p_id: String, seconds_left: float) -> void:
	if _is_local(p_id):
		state_label.text = "Caído · %d s" % int(ceil(seconds_left))
		state_label.get_parent().visible = true
		downed_mark.visible = true
		return
	if _team_rows.has(p_id):
		_team_rows[p_id]["downed"] = true
		_refresh_row_label(_team_rows[p_id])


func _on_revived(p_id: String) -> void:
	if _is_local(p_id):
		state_label.get_parent().visible = false
		downed_mark.visible = false
		return
	if _team_rows.has(p_id):
		_team_rows[p_id]["downed"] = false
		_refresh_row_label(_team_rows[p_id])
