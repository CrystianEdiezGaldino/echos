class_name UiFlow
extends UiRoot
## Esqueleto navegável só por teclado: seleção → porto → mapa → confirmação → partida
## → resumo; mais reconexão e derrota. O Núcleo escuta os sinais e decide o que acontece.

signal state_changed(state: String)
signal character_selected(character_id: String)
signal expedition_started(expedition_id: String, mode: String)
signal retry_requested
signal return_to_port_requested
signal reconnect_requested

const CHARACTERS := [
	{"id": "aria", "name": "Aria", "role": "Duelista"},
	{"id": "bram", "name": "Bram", "role": "Guardião"},
	{"id": "iris", "name": "Íris", "role": "Tecelã do tempo"},
]
const SUMMARY_SECTIONS := [["character", "Personagem"], ["journal", "Diário"], ["pass", "Passe"], ["account", "Conta"]]

var state: String = ""
var bus: Node
var selected_character: Dictionary = CHARACTERS[0]
var character_progress: Dictionary = {}   # id -> texto (ex.: "Nível 3")
var current_expedition: Dictionary = {}   # {expedition_id, mode, name}
var party: Array = []                     # [{name, ready}]
var summary: Dictionary = {}
var screen: UiScreen
var _stage: Control
var _options_return: String = "port"


func _init(p_bus: Node = null) -> void:
	kind = "menu"
	bus = p_bus
	mouse_filter = Control.MOUSE_FILTER_STOP


func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = UiTheme.INDIGO
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	_stage = Control.new()
	_stage.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_stage)
	super._ready()
	if bus == null:
		bus = UiTheme.default_bus()
	if bus != null:
		bus.connect(&"reward_summary", show_summary)
	go("selection")


func go(new_state: String) -> void:
	visible = new_state != "playing"
	state = new_state
	var had_screen := screen != null
	if screen != null:
		screen.queue_free()
		screen = null
	if new_state == "playing":
		if had_screen:
			UiSfx.play("painel-fechar")
		expedition_started.emit(current_expedition.get("expedition_id", ""), current_expedition.get("mode", "solo"))
		state_changed.emit(state)
		return
	screen = _build(new_state)
	_stage.add_child(screen)
	if had_screen:
		UiSfx.play("pagina")
	screen.navigate.connect(go)
	screen.action.connect(_on_action)
	screen.focus_first.call_deferred()
	state_changed.emit(state)


func show_summary(data: Dictionary) -> void:
	summary = data
	go("summary")


func show_defeat() -> void:
	go("defeat")


func show_reconnect() -> void:
	go("reconnect")


func set_party(p_party: Array) -> void:
	party = p_party


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not event.is_action_pressed("ui_cancel") or screen == null:
		return
	var back := _back_target()
	if back != "":
		get_viewport().set_input_as_handled()
		UiSfx.play("voltar")
		go(back)


func _back_target() -> String:
	match state:
		"port": return "selection"
		"map": return "port"
		"confirm": return "map"
		"options": return _options_return
	return ""


func _on_action(action_name: String, data: Dictionary) -> void:
	if action_name == "expedition_selected":
		current_expedition = data
		party = _default_party(str(data.get("mode", "solo")))


func _default_party(mode: String) -> Array:
	var out: Array = [{"name": selected_character["name"], "ready": true}]
	if mode == "group":
		out.append({"name": "Aguardando jogador", "ready": false})
		out.append({"name": "Aguardando jogador", "ready": false})
	return out


func _build(new_state: String) -> UiScreen:
	match new_state:
		"selection": return _build_selection()
		"port": return _build_port()
		"map": return UiMapScreen.new()
		"confirm": return _build_confirm()
		"summary": return _build_summary()
		"reconnect": return _build_reconnect()
		"defeat": return _build_defeat()
		"options": return _build_options()
	push_error("UiFlow: estado desconhecido %s" % new_state)
	return _build_port()


func _build_selection() -> UiScreen:
	var s := UiScreen.new("Escolha seu personagem", Vector2(700, 0))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	s.body.add_child(row)
	for c in CHARACTERS:
		var progress := str(character_progress.get(c["id"], "Nível 1"))
		var b := s.add_button("%s\n%s\n%s" % [c["name"], c["role"], progress], func() -> void: _pick(c), row)
		b.custom_minimum_size = Vector2(200, 130)
	s.add_text("Setas escolhem · Enter confirma", true)
	s.add_button("Opções", func() -> void: _open_options("selection"))
	return s


func _pick(c: Dictionary) -> void:
	selected_character = c
	character_selected.emit(c["id"])
	go("port")


func _open_options(from_state: String) -> void:
	_options_return = from_state
	go("options")


func _build_port() -> UiScreen:
	var s := UiScreen.new("Porto das Sete Velas", Vector2(560, 0))
	s.add_text("Personagem: %s · %s" % [selected_character["name"], selected_character["role"]])
	s.add_button("Mapa de expedição", func() -> void: go("map"))
	s.add_button("Opções", func() -> void: _open_options("port"))
	s.add_button("Trocar personagem", func() -> void: go("selection"))
	return s


func _build_confirm() -> UiScreen:
	var s := UiScreen.new("Grupo pronto", Vector2(620, 0))
	var mode := str(current_expedition.get("mode", "solo"))
	s.add_text("%s · %s" % [current_expedition.get("name", "Expedição"), "Solo" if mode == "solo" else "Grupo"])
	for member in party:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var icon := TextureRect.new()
		icon.texture = UiTheme.half_texture("grupo/pronto-sim.png" if member["ready"] else "grupo/pronto-aguardando.png")
		icon.custom_minimum_size = Vector2(36, 36)
		row.add_child(icon)
		var label := Label.new()
		label.text = "%s · %s" % [member["name"], "Pronto" if member["ready"] else "Aguardando"]
		row.add_child(label)
		s.body.add_child(row)
	s.add_button("Partir", func() -> void: go("playing"))
	s.add_button("Voltar", func() -> void: go("map"))
	return s


func _build_summary() -> UiScreen:
	var s := UiScreen.new("Resumo da expedição", Vector2(640, 0))
	for section in SUMMARY_SECTIONS:
		var title := s.add_text(section[1])
		title.theme_type_variation = "TitleLabel"
		title.add_theme_font_size_override("font_size", 22)
		s.add_text(_summary_text(summary.get(section[0], null)), true)
	s.add_button("Voltar ao porto", func() -> void: _to_port())
	return s


func _summary_text(value: Variant) -> String:
	if value == null:
		return "Sem alterações."
	if value is Dictionary:
		var lines := PackedStringArray()
		for k in value.keys():
			lines.append("%s: %s" % [k, value[k]])
		return "\n".join(lines)
	return str(value)


func _build_reconnect() -> UiScreen:
	var s := UiScreen.new("Conexão perdida", Vector2(560, 0))
	s.add_text("Não foi possível falar com o servidor. Seu progresso está salvo.")
	s.add_button("Tentar reconectar", func() -> void: reconnect_requested.emit())
	s.add_button("Voltar ao porto", func() -> void: _to_port())
	return s


func _build_defeat() -> UiScreen:
	var s := UiScreen.new("Derrota", Vector2(560, 0))
	s.add_text("O grupo caiu. Tente de novo ou volte ao porto.")
	s.add_button("Repetir", func() -> void:
		retry_requested.emit()
		go("playing"))
	s.add_button("Voltar", func() -> void: _to_port())
	return s


func _build_options() -> UiScreen:
	var s := UiOptions.new()
	s.closed.connect(func() -> void: go(_options_return))
	return s


func _to_port() -> void:
	return_to_port_requested.emit()
	go("port")
