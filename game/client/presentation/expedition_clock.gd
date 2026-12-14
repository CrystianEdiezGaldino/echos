class_name ExpeditionClock
extends Control
## Relógio discreto do eclipse (campanha). Mostra o tempo restante no canto superior direito e, em
## cada aviso do servidor (5 min, 2 min, 30 s), uma linha curta no alto da tela. Ao zerar, a tela se
## desfaz em aguada (véu da narração) e o Retornante volta à ponte.
## Só apresentação: o servidor manda expedition_timer_changed, expedition_timer_warning e expedition_expired.
## Sem eventos (relógio calmo ou fora da campanha), não aparece.

const WARNING_TEXT := {300.0: "Faltam cinco minutos", 120.0: "Faltam dois minutos", 30.0: "Faltam trinta segundos"}
const WARNING_SECONDS := 4.0       # s que o aviso fica na tela
const WARNING_FADE := 0.4          # s de entrada e de saída do aviso
const AGUADA_IN := 0.9             # s para a tela se desfazer em papel
const AGUADA_HOLD := 0.5           # s com o papel inteiro antes de voltar à cena
const CLOCK_RIGHT_MARGIN := 24.0
const CLOCK_TOP := 16.0
const CLOCK_FONT_SIZE := 18
const WARNING_FONT_SIZE := 26
const MINUTE := 60

var _clock_label: Label
var _warning_label: Label
var _warning_tween: Tween


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	_clock_label = Label.new()
	_clock_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_clock_label.offset_left = -260.0
	_clock_label.offset_right = -CLOCK_RIGHT_MARGIN
	_clock_label.offset_top = CLOCK_TOP
	_clock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_clock_label.add_theme_font_size_override("font_size", CLOCK_FONT_SIZE)
	_clock_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clock_label.visible = false
	add_child(_clock_label)
	_warning_label = Label.new()
	_warning_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_warning_label.offset_top = CLOCK_TOP + 40.0
	_warning_label.offset_left = -360.0
	_warning_label.offset_right = 360.0
	_warning_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_warning_label.add_theme_font_size_override("font_size", WARNING_FONT_SIZE)
	_warning_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_warning_label.modulate.a = 0.0
	add_child(_warning_label)
	EventBus.expedition_timer_changed.connect(show_seconds_left)
	EventBus.expedition_timer_warning.connect(show_warning)
	EventBus.expedition_expired.connect(on_expired)


func _exit_tree() -> void:
	if EventBus.expedition_timer_changed.is_connected(show_seconds_left):
		EventBus.expedition_timer_changed.disconnect(show_seconds_left)
	if EventBus.expedition_timer_warning.is_connected(show_warning):
		EventBus.expedition_timer_warning.disconnect(show_warning)
	if EventBus.expedition_expired.is_connected(on_expired):
		EventBus.expedition_expired.disconnect(on_expired)
	if _warning_tween != null and _warning_tween.is_valid():
		_warning_tween.kill()


## Formato m:ss (sempre para cima, para não mostrar 00:00 antes do fim).
static func format_time(seconds: float) -> String:
	var total := int(ceilf(maxf(seconds, 0.0)))
	return "%d:%02d" % [total / MINUTE, total % MINUTE]


## Texto do relógio e do aviso (para testes e para a tela).
func clock_text() -> String:
	return _clock_label.text


func warning_text() -> String:
	return _warning_label.text


func clock_visible() -> bool:
	return _clock_label.visible


func show_seconds_left(seconds: float) -> void:
	_clock_label.text = "Eclipse  %s" % format_time(seconds)
	_clock_label.visible = true


## Aviso do servidor: o texto vem da tabela; um tempo fora dela mostra os segundos.
func show_warning(seconds: float) -> void:
	_warning_label.text = WARNING_TEXT.get(seconds, "Faltam %d segundos" % int(seconds))
	if _warning_tween != null and _warning_tween.is_valid():
		_warning_tween.kill()
	_warning_tween = create_tween()
	_warning_tween.tween_property(_warning_label, "modulate:a", 1.0, WARNING_FADE)
	_warning_tween.tween_interval(WARNING_SECONDS)
	_warning_tween.tween_property(_warning_label, "modulate:a", 0.0, WARNING_FADE)


## Zerado: aguada da narração (papel por bordas), a volta à ponte acontece no servidor.
func on_expired() -> void:
	_clock_label.visible = false
	var layer := get_tree().get_first_node_in_group(NarrationLayer.GROUP) as NarrationLayer
	if layer == null:
		return
	var tw := layer.veil.dissolve(AGUADA_IN)
	tw.tween_interval(AGUADA_HOLD)
	tw.tween_callback(layer.veil.reset)
