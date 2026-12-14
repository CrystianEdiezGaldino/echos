class_name UiTopCenter
extends UiBusWidget
## Topo central: tempo da expedição (anéis), sino nos últimos 30 s e vida do chefe.

const BELL_SECONDS := 30.0
const WARNING_CAPTION_SECONDS := 4.0
const PULSE_HZ := 1.5

var seconds_left: float = -1.0
var time_label: Label
var bell_icon: UiShape
var bell_label: Label
var caption_label: Label
var boss_name: Label
var boss_meter: UiMeter
var boss_phase: Label
var _boss_box: VBoxContainer
var _bell_row: HBoxContainer
var _caption_left: float = 0.0
var _pulse_t: float = 0.0


func _init() -> void:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	add_child(col)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	col.add_child(row)
	row.add_child(UiShape.new("time", GameConst.COLOR_TIME, 28.0))
	time_label = Label.new()
	time_label.add_theme_font_size_override("font_size", UiTheme.FONT_SIZE_TITLE)
	time_label.add_theme_color_override("font_color", GameConst.COLOR_TIME)
	row.add_child(time_label)
	_bell_row = HBoxContainer.new()
	_bell_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_bell_row.add_theme_constant_override("separation", 8)
	_bell_row.visible = false
	col.add_child(_bell_row)
	bell_icon = UiShape.new("bell", GameConst.COLOR_TIME, 26.0)
	_bell_row.add_child(bell_icon)
	bell_label = Label.new()
	bell_label.text = "Sino · últimos 30 s"
	bell_label.add_theme_color_override("font_color", GameConst.COLOR_TIME)
	_bell_row.add_child(bell_label)
	caption_label = Label.new()
	caption_label.theme_type_variation = "HintLabel"
	caption_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption_label.visible = false
	col.add_child(caption_label)
	_boss_box = VBoxContainer.new()
	_boss_box.visible = false
	col.add_child(_boss_box)
	boss_name = Label.new()
	boss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_box.add_child(boss_name)
	boss_meter = UiMeter.new(Color("#8A52AD"), Vector2(420, 20))
	boss_meter.hatch = true
	_boss_box.add_child(boss_meter)
	boss_phase = Label.new()
	boss_phase.theme_type_variation = "HintLabel"
	boss_phase.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_box.add_child(boss_phase)
	visible = false


func _bind_signals() -> void:
	_on(&"expedition_timer_changed", _on_timer)
	_on(&"expedition_timer_warning", _on_warning)
	_on(&"boss_state_changed", _on_boss)


func format_time(seconds: float) -> String:
	var total := maxi(int(ceil(seconds)), 0)
	return "%02d:%02d" % [total / 60, total % 60]


func bell_visible() -> bool:
	return _bell_row.visible


func boss_visible() -> bool:
	return _boss_box.visible


func tick(delta: float) -> void:
	if _caption_left > 0.0:
		_caption_left -= delta
		caption_label.visible = _caption_left > 0.0
	if _bell_row.visible and not bool(UiTheme.setting("reduce_flashes", false)):
		_pulse_t += delta
		bell_icon.modulate.a = 0.55 + 0.45 * (0.5 + 0.5 * sin(_pulse_t * TAU * PULSE_HZ))
	else:
		bell_icon.modulate.a = 1.0


func _process(delta: float) -> void:
	tick(delta)


func _on_timer(p_seconds: float) -> void:
	seconds_left = p_seconds
	time_label.text = format_time(p_seconds)
	_bell_row.visible = p_seconds <= BELL_SECONDS
	_refresh_visible()


func _on_warning(p_seconds: float) -> void:
	caption_label.text = "Faltam %s" % (("%d s" % int(p_seconds)) if p_seconds < 60.0 else ("%d min" % int(round(p_seconds / 60.0))))
	caption_label.visible = true
	_caption_left = WARNING_CAPTION_SECONDS
	_refresh_visible()


func _on_boss(_id: String, p_name: String, hp: int, hp_max: int, phase: int) -> void:
	_boss_box.visible = hp_max > 0 and hp > 0
	boss_name.text = p_name
	boss_meter.set_values(hp, hp_max, "%d/%d" % [hp, hp_max])
	boss_phase.text = "Fase %d" % phase
	_refresh_visible()


func _refresh_visible() -> void:
	visible = seconds_left >= 0.0 or _boss_box.visible or caption_label.visible
