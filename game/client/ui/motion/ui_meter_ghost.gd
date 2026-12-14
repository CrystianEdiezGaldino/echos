class_name UiMeterGhost
extends Control
## Barra fantasma: filha de um UiMeter (ou qualquer Control com `value`, `max_value`, `fill`).
## Quando a barra perde valor, uma mancha clara fica onde a barra estava e escorre atrás
## do dano com atraso; o número do texto ("PV 214/300") conta até o novo valor.
## Não altera o valor real do medidor — só desenha por cima do trecho vazio e reescreve
## o texto durante a contagem (o texto final é sempre o que a Interface escreveu).

const HOLD_SECONDS := 0.35
const DRAIN_PER_SECOND := 1.0      # fração da barra por segundo
const COUNT_SECONDS := 0.3
const INSET := 2.0
const TINT_MIX := 0.6
const TINT_ALPHA := 1.0

var shown_value: float = 0.0       # valor numérico exibido (conta até o real)
var ghost_fraction: float = 0.0    # onde termina a mancha (>= fração real)
var _synced: bool = false
var _last_value: float = 0.0
var _last_max: float = 0.0
var _hold_left: float = 0.0
var _count_rate: float = 0.0
var _rewrite: bool = false
var _prefix: String = ""
var _max_text: String = ""
var _final_text: String = ""
var _written_text: String = ""
var _regex: RegEx = RegEx.create_from_string("^(.*?)(-?\\d+)\\s*/\\s*(\\d+)$")


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	show_behind_parent = true   # atrás do texto e da borda do medidor
	set_meta("_uim_overlay", true)


func _process(delta: float) -> void:
	step(delta)


func is_settled() -> bool:
	var meter := get_parent()
	if meter == null:
		return true
	return is_equal_approx(shown_value, float(meter.get("value"))) \
		and is_equal_approx(ghost_fraction, _fraction(meter))


func step(delta: float) -> void:
	var meter := get_parent()
	if meter == null or not meter.has_method("fraction"):
		return
	var value := float(meter.get("value"))
	var max_value := float(meter.get("max_value"))
	var frac := _fraction(meter)
	if not _synced:
		_synced = true
		_snap(meter, value, max_value, frac)
		return
	if value != _last_value or max_value != _last_max:
		_on_value_changed(meter, value, max_value, frac)
	if UiMotion.reduced_motion():
		_snap(meter, value, max_value, frac)
		return
	_advance(meter, delta, value, frac)
	queue_redraw()


func _fraction(meter: Object) -> float:
	var max_value := float(meter.get("max_value"))
	return 0.0 if max_value <= 0.0 else clampf(float(meter.get("value")) / max_value, 0.0, 1.0)


func _snap(meter: Object, value: float, max_value: float, frac: float) -> void:
	_last_value = value
	_last_max = max_value
	shown_value = value
	ghost_fraction = frac
	_hold_left = 0.0
	_finish_text(meter)
	queue_redraw()


func _on_value_changed(meter: Object, value: float, max_value: float, frac: float) -> void:
	var max_changed := max_value != _last_max
	var lost := value < _last_value and not max_changed
	_last_value = value
	_last_max = max_value
	_parse_text(meter)
	if lost:
		_hold_left = HOLD_SECONDS      # a mancha espera, depois escorre
	elif max_changed:
		ghost_fraction = frac
	else:
		ghost_fraction = maxf(ghost_fraction, frac)
	_count_rate = absf(value - shown_value) / COUNT_SECONDS


func _advance(meter: Object, delta: float, value: float, frac: float) -> void:
	if _hold_left > 0.0:
		_hold_left -= delta
	elif ghost_fraction > frac:
		ghost_fraction = move_toward(ghost_fraction, frac, DRAIN_PER_SECOND * delta)
	if shown_value != value:
		shown_value = move_toward(shown_value, value, _count_rate * delta)
		_write_text(meter)
	if shown_value == value:
		_finish_text(meter)


func _parse_text(meter: Object) -> void:
	var text := str(meter.get("text"))
	var m := _regex.search(text)
	_rewrite = m != null
	if _rewrite:
		_prefix = m.get_string(1)
		_max_text = m.get_string(3)
	_final_text = text
	_written_text = ""


func _write_text(meter: Object) -> void:
	if not _rewrite:
		return
	_written_text = "%s%d/%s" % [_prefix, int(round(shown_value)), _max_text]
	meter.set("text", _written_text)
	(meter as CanvasItem).queue_redraw()


## Devolve o texto escrito pela Interface, se ainda é o que a contagem deixou.
func _finish_text(meter: Object) -> void:
	if _written_text != "" and str(meter.get("text")) == _written_text:
		meter.set("text", _final_text)
		(meter as CanvasItem).queue_redraw()
	_written_text = ""


func _draw() -> void:
	var meter := get_parent()
	if meter == null or not meter.has_method("fraction"):
		return
	var frac := _fraction(meter)
	if ghost_fraction <= frac + 0.001:
		return
	var box := _track_box(meter)
	var fill: Color = meter.get("fill")
	var tint := Color(fill.lerp(UiTheme.CREAM, TINT_MIX), TINT_ALPHA)
	var x0 := maxf(box.position.x + box.size.x * frac, box.position.x + INSET)
	var x1 := minf(box.position.x + box.size.x * ghost_fraction, box.end.x - INSET)
	if x1 > x0:
		draw_rect(Rect2(x0, box.position.y + INSET, x1 - x0, box.size.y - INSET * 2.0), tint)


## Trilho do medidor (sem a faixa de texto, se houver); o medidor inteiro se não disser.
func _track_box(meter: Object) -> Rect2:
	if meter.has_method("track_box"):
		return meter.call("track_box")
	return Rect2(Vector2.ZERO, size)
