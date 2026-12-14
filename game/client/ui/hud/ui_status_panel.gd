class_name UiStatusPanel
extends UiBusWidget
## Retrato, PV, mana, estado caído e equipe (canto superior esquerdo).

const FLASH_SECONDS := 0.25
const MAX_TEAM_ROWS := GameConst.MAX_PLAYERS - 1
const HP_COLOR := UiTheme.IDENTITY_RED
const MANA_COLOR := UiTheme.TURQUOISE

var portrait: Label
var name_label: Label
var hp_meter: UiMeter
var mana_meter: UiMeter
var state_label: Label
var state_icon: UiShape
var team_box: VBoxContainer
var _team_rows: Dictionary = {}   # id -> {"box": Control, "label": Label, "meter": UiMeter, "downed": bool}
var _flash_left: float = 0.0


func _init() -> void:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	add_child(col)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	col.add_child(head)
	portrait = Label.new()
	portrait.custom_minimum_size = Vector2(64, 64)
	portrait.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	portrait.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	portrait.add_theme_font_size_override("font_size", UiTheme.FONT_SIZE_TITLE)
	portrait.add_theme_stylebox_override("normal", UiTheme.flat(UiTheme.DENIM, UiTheme.BRASS, 3, 32, 2))
	head.add_child(portrait)
	var bars := VBoxContainer.new()
	bars.add_theme_constant_override("separation", 4)
	head.add_child(bars)
	name_label = Label.new()
	bars.add_child(name_label)
	hp_meter = UiMeter.new(HP_COLOR, Vector2(210, 20))
	bars.add_child(hp_meter)
	mana_meter = UiMeter.new(MANA_COLOR, Vector2(210, 16))
	bars.add_child(mana_meter)
	var state_row := HBoxContainer.new()
	col.add_child(state_row)
	state_icon = UiShape.new("cross", UiTheme.CREAM, 20.0)
	state_row.add_child(state_icon)
	state_label = Label.new()
	state_row.add_child(state_label)
	state_row.visible = false
	team_box = VBoxContainer.new()
	team_box.add_theme_constant_override("separation", 2)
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
		hp_meter.fill = HP_COLOR
		hp_meter.queue_redraw()


func _process(delta: float) -> void:
	tick(delta)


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
	(row["label"] as Label).text = str(stats.get("name", p_id))
	(row["meter"] as UiMeter).set_values(hp, hp_max, "%d" % int(hp))


func _make_row() -> Dictionary:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	var label := Label.new()
	label.theme_type_variation = "HintLabel"
	label.custom_minimum_size = Vector2(110, 0)
	box.add_child(label)
	var meter := UiMeter.new(HP_COLOR, Vector2(110, 14))
	box.add_child(meter)
	team_box.add_child(box)
	return {"box": box, "label": label, "meter": meter, "downed": false}


func _on_damaged(p_id: String, _amount: int, _source: String) -> void:
	if not _is_local(p_id) or bool(UiTheme.setting("reduce_flashes", false)):
		return
	_flash_left = FLASH_SECONDS
	hp_meter.fill = Color.WHITE
	hp_meter.queue_redraw()


func _on_downed(p_id: String, seconds_left: float) -> void:
	if _is_local(p_id):
		state_label.text = "Caído · %d s" % int(ceil(seconds_left))
		state_label.get_parent().visible = true
		return
	if _team_rows.has(p_id):
		(_team_rows[p_id]["label"] as Label).text = "%s (caído)" % str(_team_rows[p_id]["label"].text).replace(" (caído)", "")
		_team_rows[p_id]["downed"] = true


func _on_revived(p_id: String) -> void:
	if _is_local(p_id):
		state_label.get_parent().visible = false
		return
	if _team_rows.has(p_id):
		(_team_rows[p_id]["label"] as Label).text = str(_team_rows[p_id]["label"].text).replace(" (caído)", "")
		_team_rows[p_id]["downed"] = false
