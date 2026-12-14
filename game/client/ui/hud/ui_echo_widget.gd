class_name UiEchoWidget
extends UiBusWidget
## ⚠ BARRA DE TÉCNICAS TRANCADA. O criador aprovou este visual e pediu, em 13/12/2026, que ele
## não seja mexido em hipótese nenhuma. Não altere este arquivo, as medidas, a ordem de desenho
## nem as peças de art/ui/hud e art/ui/icones que ele usa, sem pedido explícito do criador.
## O teste tests/ui/test_skillbar_lock.gd falha se algo mudar (regra 8 do CONTRATOS.md).
## Eco (V) com a arte da forja: ícone com placa da tecla, duas cargas e quatro pontos de
## histórico (um por segundo). Acima dele, uma legenda curta aparece só quando há algo a
## dizer: resultado do último V, ponto seguro ou falta de cargas, cada um com texto e forma próprios.
## Encaixado na barra de técnicas por UiAbilityBar.attach_echo.

const RESULT_SECONDS := 1.6
const READY_TEXT := "Eco pronto"
const NO_CHARGES_TEXT := "Sem cargas"
const SAFE_TEXT := "Ponto seguro"
const RESULT_TEXTS := {
	"no_history": "Sem histórico",
	"blocked": "Caminho bloqueado",
	"confirmed": "Eco confirmado",
	"no_charges": "Sem cargas",
	"already_active": "Eco já ativo",
}
const RESULT_SHAPES := {
	"no_history": "no_history",
	"blocked": "blocked",
	"confirmed": "check",
	"no_charges": "no_history",
	"already_active": "check",
}
const CAPTION_HEIGHT := 34.0
const CAPTION_GAP := 6.0
const ICON_SIZE := 28.0
const CAPTION_FONT := 24

var charges: int = 0
var history_seconds: float = 0.0
var safe_point: bool = false
var result: String = ""
var result_left: float = 0.0
var key_text: String = ""
var caption: HBoxContainer
var state_label: Label
var state_icon: UiShape
var canvas: Control


func _init() -> void:
	theme_type_variation = ""
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	custom_minimum_size = UiSkillArt.ECHO_AREA.size * UiSkillArt.SCALE
	pivot_offset = custom_minimum_size * 0.5
	canvas = Control.new()
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.draw.connect(_draw_echo)
	add_child(canvas)
	_build_caption()
	key_text = UiKeys.label("echo")
	_refresh()


func _build_caption() -> void:
	caption = HBoxContainer.new()
	caption.alignment = BoxContainer.ALIGNMENT_CENTER
	caption.add_theme_constant_override("separation", 6)
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption.position = Vector2(0, -CAPTION_HEIGHT - CAPTION_GAP)
	caption.size = Vector2(custom_minimum_size.x, CAPTION_HEIGHT)
	canvas.add_child(caption)
	state_icon = UiShape.new("echo", GameConst.COLOR_ECHO, ICON_SIZE)
	caption.add_child(state_icon)
	state_label = Label.new()
	state_label.add_theme_font_override("font", UiTheme.serif_font())
	state_label.add_theme_font_size_override("font_size", CAPTION_FONT)
	state_label.add_theme_color_override("font_color", UiTheme.CREAM)
	state_label.add_theme_color_override("font_outline_color", UiTheme.INDIGO)
	state_label.add_theme_constant_override("outline_size", 6)
	caption.add_child(state_label)


func _bind_signals() -> void:
	_on(&"echo_state_changed", _on_state)
	_on(&"echo_result", _on_result)
	var settings := UiTheme.settings_node()
	if settings != null and not settings.changed.is_connected(_on_setting):
		settings.changed.connect(_on_setting)


func state_text() -> String:
	if result != "":
		return RESULT_TEXTS.get(result, result)
	if safe_point and charges > 0:
		return SAFE_TEXT
	return READY_TEXT if charges > 0 else NO_CHARGES_TEXT


## Fração do histórico de 4 s já guardado (0 a 1).
func history_fraction() -> float:
	return clampf(history_seconds / GameConst.ECHO_SECONDS, 0.0, 1.0)


## Pontos acesos: um por segundo de histórico.
func lit_dots() -> int:
	return clampi(int(floor(history_seconds + 0.001)), 0, UiSkillArt.DOT_X.size())


func tick(delta: float) -> void:
	if result_left <= 0.0:
		return
	result_left -= delta
	if result_left <= 0.0:
		result = ""
		_refresh()


func _process(delta: float) -> void:
	tick(delta)


func _on_state(p_id: String, p_charges: int, p_history: float, p_safe: bool) -> void:
	if not _is_local(p_id):
		return
	charges = p_charges
	history_seconds = p_history
	safe_point = p_safe
	_refresh()


func _on_result(p_id: String, p_result: String) -> void:
	if not _is_local(p_id):
		return
	result = p_result
	result_left = RESULT_SECONDS
	_refresh()


func _on_setting(key: String, _v: Variant) -> void:
	if key == "bindings":
		key_text = UiKeys.label("echo")
		canvas.queue_redraw()


func _refresh() -> void:
	state_label.text = state_text()
	state_icon.visible = result != ""
	if result != "":
		state_icon.set_kind(RESULT_SHAPES.get(result, "echo"), GameConst.COLOR_ECHO)
	elif safe_point and charges > 0:
		state_icon.visible = true
		state_icon.set_kind("time", GameConst.COLOR_TIME)
	caption.visible = result != "" or safe_point or charges <= 0
	canvas.queue_redraw()


func _draw_echo() -> void:
	var origin := UiSkillArt.ECHO_AREA.position
	var icon_tint := Color.WHITE if charges > 0 else UiSkillArt.DIM
	var icon_area := UiSkillArt.rect(UiSkillArt.ECHO_CENTER, UiSkillArt.ECHO_ICON, origin)
	UiSkillArt.draw_piece(canvas, UiSkillArt.hud_texture("eco-icone"), icon_area, icon_tint)
	for i in UiSkillArt.CHARGE_CENTERS.size():
		var piece := "eco-carga-cheia" if i < charges else "eco-carga-vazia"
		var area := UiSkillArt.rect(UiSkillArt.CHARGE_CENTERS[i], UiSkillArt.CHARGE, origin)
		UiSkillArt.draw_piece(canvas, UiSkillArt.hud_texture(piece), area)
	var lit := lit_dots()
	for i in UiSkillArt.DOT_X.size():
		var piece := "eco-ponto-aceso" if i < lit else "eco-ponto-apagado"
		var center := Vector2(UiSkillArt.DOT_X[i], UiSkillArt.DOT_Y)
		UiSkillArt.draw_piece(canvas, UiSkillArt.hud_texture(piece), UiSkillArt.rect(center, UiSkillArt.DOT, origin))
	var key_center := (Vector2(UiSkillArt.ECHO_CENTER.x, UiSkillArt.KEY_Y) - origin) * UiSkillArt.SCALE
	UiSkillArt.draw_key(canvas, key_center, key_text)
