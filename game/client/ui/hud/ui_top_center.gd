class_name UiTopCenter
extends UiBusWidget
## Topo central: relógio da expedição (relogio), sino nos últimos 30 s e vida do chefe
## (moldura chefe-moldura com a barra chefe-barra no canal).

const BELL_SECONDS := 30.0
const WARNING_CAPTION_SECONDS := 4.0
const PULSE_HZ := 1.5
const CLOCK_SIZE := Vector2(132, 36)
const BELL_SIZE := Vector2(32, 32)
const BOSS_FRAME_SIZE := Vector2(492, 62)
const BOSS_CHANNEL := Rect2(0.12, 0.42, 0.837, 0.16)
const BOSS_FILL := "chefe-barra"
const CLOCK_FONT := 40
const BOSS_NAME_FONT := 26
const CAPTION_FONT := 22
const SEAL_FONT := 18
const BOSS_MIN_WIDTH := 260.0       # px do HUD: a barra do chefe nunca encolhe abaixo disso
const BOSS_NAME_MIN_FONT := 16
const NAME_PLATE_PAD := 80.0        # px: margens da placa do nome, somadas à largura do texto
const ROW_GAP := 12.0

var seconds_left: float = -1.0
var time_label: Label
var bell_icon: TextureRect
var bell_label: Label
var caption_label: Label
var boss_name: Label
var boss_meter: UiArtMeter
var boss_phase: Label
var _boss_box: VBoxContainer
var _bell_row: HBoxContainer
var _caption_left: float = 0.0
var _pulse_t: float = 0.0
var _boss_frame: Control
var _boss_moldura: TextureRect
var _boss_width: float = 0.0


func _init() -> void:
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", UiHudArt.px(Vector2(0, 4)).y)
	add_child(col)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", UiHudArt.px(Vector2(ROW_GAP, 0)).x)
	col.add_child(row)
	row.add_child(_make_clock())
	_bell_row = HBoxContainer.new()
	_bell_row.visible = false
	row.add_child(_bell_row)
	bell_icon = UiHudArt.icon(UiHudArt.hud("relogio-sino"), BELL_SIZE)
	_bell_row.add_child(bell_icon)
	bell_label = Label.new()
	bell_label.text = "Sino · últimos 30 s"
	bell_label.visible = false
	_bell_row.add_child(bell_label)
	caption_label = Label.new()
	caption_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption_label.add_theme_font_size_override("font_size", CAPTION_FONT)
	caption_label.visible = false
	col.add_child(caption_label)
	_boss_box = VBoxContainer.new()
	_boss_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_boss_box.visible = false
	col.add_child(_boss_box)
	_build_boss()
	visible = false


func _make_clock() -> PanelContainer:
	var plate := PanelContainer.new()
	plate.theme_type_variation = "HudTime"
	plate.custom_minimum_size = UiHudArt.px(CLOCK_SIZE)
	time_label = Label.new()
	time_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	time_label.add_theme_font_size_override("font_size", CLOCK_FONT)
	plate.add_child(time_label)
	return plate


func _build_boss() -> void:
	var plate := PanelContainer.new()
	plate.theme_type_variation = UiHudTheme.TITLE_VARIATION
	plate.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	boss_name = Label.new()
	boss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_name.add_theme_font_size_override("font_size", BOSS_NAME_FONT)
	plate.add_child(boss_name)
	_boss_box.add_child(plate)
	_boss_frame = Control.new()
	_boss_frame.custom_minimum_size = UiHudArt.px(BOSS_FRAME_SIZE)
	_boss_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_moldura = UiHudArt.icon(UiHudArt.hud("chefe-moldura"), BOSS_FRAME_SIZE)
	_boss_moldura.set_anchors_preset(Control.PRESET_FULL_RECT)
	_boss_frame.add_child(_boss_moldura)
	var canal := UiHudArt.px(BOSS_FRAME_SIZE)
	boss_meter = UiArtMeter.new(BOSS_FILL, "", Vector2(canal.x * BOSS_CHANNEL.size.x, canal.y * BOSS_CHANNEL.size.y), Rect2(0, 0, 1, 1))
	boss_meter.position = Vector2(canal.x * BOSS_CHANNEL.position.x, canal.y * BOSS_CHANNEL.position.y)
	_boss_frame.add_child(boss_meter)
	_boss_box.add_child(_boss_frame)
	_boss_box.add_child(_build_phase_row())


## Cabe a barra do chefe na largura dada (px do HUD), sem passar do espaço entre o painel de
## status e o minimapa. Abaixo de BOSS_MIN_WIDTH fica no mínimo; a moldura mantém a proporção.
func fit_width(max_width: float) -> void:
	var full := UiHudArt.px(BOSS_FRAME_SIZE)
	var width := clampf(max_width, BOSS_MIN_WIDTH, full.x)
	if is_equal_approx(width, _boss_width):
		return
	_boss_width = width
	var height := full.y * width / full.x
	_boss_frame.custom_minimum_size = Vector2(width, height)
	_boss_moldura.custom_minimum_size = Vector2.ZERO
	boss_meter.custom_minimum_size = Vector2.ZERO
	boss_meter.position = Vector2(width * BOSS_CHANNEL.position.x, height * BOSS_CHANNEL.position.y)
	boss_meter.size = Vector2(width * BOSS_CHANNEL.size.x, height * BOSS_CHANNEL.size.y)
	_fit_name(width)


## Reduz a fonte do nome até caber na placa (a placa acompanha a largura da barra).
func _fit_name(frame_width: float) -> void:
	var font := boss_name.get_theme_font("font")
	var max_text := frame_width - NAME_PLATE_PAD
	var font_px := BOSS_NAME_FONT
	while font_px > BOSS_NAME_MIN_FONT and font.get_string_size(boss_name.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_px).x > max_text:
		font_px -= 1
	boss_name.add_theme_font_size_override("font_size", font_px)


## Fase do chefe como selo pequeno, encostado no canto direito da moldura.
func _build_phase_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	var seal := PanelContainer.new()
	seal.theme_type_variation = UiHudTheme.SEAL_VARIATION
	boss_phase = Label.new()
	boss_phase.add_theme_font_size_override("font_size", SEAL_FONT)
	seal.add_child(boss_phase)
	row.add_child(seal)
	return row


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
	_fit_name(_boss_width if _boss_width > 0.0 else UiHudArt.px(BOSS_FRAME_SIZE).x)
	boss_meter.set_values(hp, hp_max, "%d/%d" % [hp, hp_max])
	boss_phase.text = "Fase %d" % phase
	_refresh_visible()


func _refresh_visible() -> void:
	visible = seconds_left >= 0.0 or _boss_box.visible or caption_label.visible
