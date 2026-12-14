class_name UiStaminaBar
extends UiBusWidget
## Vigor perto do avatar (trilho e preenchimento da arte, em meia escala): só aparece durante
## o gasto e some um instante depois de encher.

const HIDE_DELAY := 1.0
const METER_SIZE := Vector2(120, 9)

var meter: UiArtMeter
var stamina: float = 1.0
var stamina_max: float = 1.0
var _full_for: float = 0.0


func _init() -> void:
	meter = UiArtMeter.new("barra-vigor", "barra-trilho", UiHudArt.px(METER_SIZE))
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	add_child(meter)
	visible = false


func _bind_signals() -> void:
	_on(&"player_stats_changed", _on_stats)


func tick(delta: float) -> void:
	if not visible:
		return
	if stamina >= stamina_max:
		_full_for += delta
		if _full_for >= HIDE_DELAY:
			visible = false


func _process(delta: float) -> void:
	tick(delta)


func _on_stats(p_id: String, stats: Dictionary) -> void:
	if not _is_local(p_id) or not stats.has("stamina"):
		return
	stamina = float(stats["stamina"])
	stamina_max = float(stats.get("stamina_max", GameConst.BASE_STAMINA))
	meter.set_values(stamina, stamina_max)
	if stamina < stamina_max:
		visible = true
		_full_for = 0.0
