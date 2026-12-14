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
const REWARD_ITEMS := [["shells", "conchas", "simbolos/concha.png"], ["fragments", "fragmentos", "simbolos/fragmento.png"]]
const CARD_GAP := 18
const CARD_MIN_WIDTH := 220.0
const CARD_MAX_WIDTH := 360.0
const CARDS_RESERVED_WIDTH := 260.0
const PANEL_SELECTION := 1000.0
const PANEL_PORT := 720.0
const PANEL_CONFIRM := 960.0
const PANEL_SUMMARY := 860.0
const PANEL_SMALL := 640.0
# Cartão de membro um pouco maior que o desenho base (200 × 260), sem estourar a tela a 150%.
const MEMBER_SCALE := 1.15
const MEMBER_CARD_SIZE := Vector2(200, 260) * MEMBER_SCALE
const MEMBER_PORTRAIT_SIZE := 100.0 * MEMBER_SCALE
const MEMBER_PORTRAIT_POS := Vector2(50, 46) * MEMBER_SCALE
const MEMBER_NAME_POS := Vector2(17, 184) * MEMBER_SCALE
const MEMBER_NAME_SIZE_BOX := Vector2(166, 32) * MEMBER_SCALE
const MEMBER_NAME_SIZE := 22
const MEMBER_STATE_POS := Vector2(0, 222) * MEMBER_SCALE
const MEMBER_STATE_HEIGHT := 34.0 * MEMBER_SCALE
const MEMBER_STATE_SIZE := 22
const MEMBER_ICON_SIZE := 32
const PORT_PORTRAIT_SIZE := 120.0
const REWARD_ICON_SIZE := 56
const SECTION_TITLE_SIZE := 26
const HINT_SELECTION := "Setas escolhem · Enter confirma"
const HINT_CONFIRM := "Setas escolhem · Enter confirma · Esc volta ao mapa"
const HINT_PORT := "Setas escolhem · Enter confirma · Esc volta"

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
	add_child(UiBackdrop.new())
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
	var out: Array = [{"id": selected_character.get("id", ""), "name": selected_character["name"], "ready": true}]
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


func _card_width() -> float:
	var available := (UiScreen.available_size().x - CARDS_RESERVED_WIDTH) / float(CHARACTERS.size())
	return clampf(available - CARD_GAP, CARD_MIN_WIDTH, CARD_MAX_WIDTH)


func _build_selection() -> UiScreen:
	var s := UiScreen.new("Escolha seu personagem", Vector2(UiScreen.fit_width(PANEL_SELECTION), 0))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", CARD_GAP)
	s.body.add_child(row)
	for c in CHARACTERS:
		var progress := str(character_progress.get(c["id"], "Nível 1"))
		var card := UiCharacterCard.new()
		card.setup(c, progress, _card_width())
		card.pressed.connect(func() -> void: _pick(c))
		row.add_child(card)
		s.register_focus(card)
	s.add_hint(HINT_SELECTION)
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
	var s := UiScreen.new("Porto das Sete Velas", Vector2(UiScreen.fit_width(PANEL_PORT), 0))
	s.body.add_child(_character_strip())
	s.add_primary_button("Mapa de expedição", func() -> void: go("map"))
	s.add_button("Trocar personagem", func() -> void: go("selection"))
	s.add_button("Opções", func() -> void: _open_options("port"))
	s.add_hint(HINT_PORT)
	return s


func _character_strip() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 24)
	var portrait := UiPortrait.new()
	portrait.setup(str(selected_character["id"]), str(selected_character["name"]), PORT_PORTRAIT_SIZE)
	row.add_child(portrait)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(col)
	col.add_child(UiScreen.text_label(str(selected_character["name"]), 32, UiTheme.INK, true))
	col.add_child(UiScreen.text_label(str(selected_character["role"]), 22, UiTheme.INK))
	return row


func _build_confirm() -> UiScreen:
	var s := UiScreen.new("Grupo pronto", Vector2(UiScreen.fit_width(PANEL_CONFIRM), 0))
	var mode := str(current_expedition.get("mode", "solo"))
	var header := s.add_text("%s · %s" % [current_expedition.get("name", "Expedição"), "Solo" if mode == "solo" else "Grupo"])
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	s.body.add_child(row)
	var members := party if not party.is_empty() else _default_party(mode)
	for member in members:
		row.add_child(_member_card(member))
	s.add_primary_button("Partir", func() -> void: go("playing"))
	s.add_button("Voltar", func() -> void: go("map"))
	s.add_hint(HINT_CONFIRM)
	return s


## Cartão do membro: o PNG já traz o círculo do retrato e a placa do nome; posições seguem a arte (400x520).
func _member_card(member: Dictionary) -> Control:
	var card := TextureRect.new()
	card.texture = UiTheme.half_texture("grupo/cartao-membro.png")
	card.custom_minimum_size = MEMBER_CARD_SIZE
	card.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	card.stretch_mode = TextureRect.STRETCH_SCALE
	card.add_child(_member_portrait(member))
	card.add_child(_member_name(member))
	card.add_child(_state_row(bool(member.get("ready", false))))
	return card


func _member_portrait(member: Dictionary) -> UiPortrait:
	var portrait := UiPortrait.new()
	portrait.setup(str(member.get("id", "")), str(member.get("name", "")), MEMBER_PORTRAIT_SIZE)
	portrait.position = MEMBER_PORTRAIT_POS
	return portrait


func _member_name(member: Dictionary) -> Label:
	var label := UiScreen.text_label(str(member.get("name", "")), MEMBER_NAME_SIZE, UiTheme.CREAM, true)
	label.position = MEMBER_NAME_POS
	label.size = MEMBER_NAME_SIZE_BOX
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _state_row(ready: bool) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.position = MEMBER_STATE_POS
	row.size = Vector2(MEMBER_CARD_SIZE.x, MEMBER_STATE_HEIGHT)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var icon := TextureRect.new()
	icon.texture = UiTheme.full_texture("grupo/pronto-sim.png" if ready else "grupo/pronto-aguardando.png")
	icon.custom_minimum_size = Vector2(MEMBER_ICON_SIZE, MEMBER_ICON_SIZE)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)
	row.add_child(UiScreen.text_label("Pronto" if ready else "Aguardando", MEMBER_STATE_SIZE, UiTheme.CREAM))
	return row


func _build_summary() -> UiScreen:
	var s := UiScreen.new("Resumo da expedição", Vector2(UiScreen.fit_width(PANEL_SUMMARY), 0))
	var unchanged := PackedStringArray()
	for section in SUMMARY_SECTIONS:
		var value: Variant = summary.get(section[0], null)
		if value == null:
			unchanged.append(section[1])
			continue
		var title := s.add_text(section[1])
		title.theme_type_variation = "TitleLabel"
		title.add_theme_font_size_override("font_size", SECTION_TITLE_SIZE)
		s.add_text(_summary_text(value))
	var rewards: Variant = summary.get("rewards", null)
	if rewards is Dictionary and not (rewards as Dictionary).is_empty():
		_add_rewards(s, rewards)
	if unchanged.size() == SUMMARY_SECTIONS.size():
		s.add_hint("Nada mudou nesta expedição.")
	elif not unchanged.is_empty():
		s.add_hint("Sem alterações: %s." % ", ".join(unchanged))
	s.add_primary_button("Voltar ao porto", func() -> void: _to_port())
	return s


func _add_rewards(s: UiScreen, rewards: Dictionary) -> void:
	var title := s.add_text("Recompensas")
	title.theme_type_variation = "TitleLabel"
	title.add_theme_font_size_override("font_size", SECTION_TITLE_SIZE)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 40)
	s.body.add_child(row)
	for item in REWARD_ITEMS:
		if rewards.has(item[0]):
			row.add_child(_reward_chip(int(rewards[item[0]]), str(item[1]), str(item[2])))


func _reward_chip(amount: int, label_text: String, icon_path: String) -> HBoxContainer:
	var chip := HBoxContainer.new()
	chip.add_theme_constant_override("separation", 12)
	var icon := TextureRect.new()
	icon.texture = UiTheme.full_texture(icon_path)
	icon.custom_minimum_size = Vector2(REWARD_ICON_SIZE, REWARD_ICON_SIZE)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	chip.add_child(icon)
	chip.add_child(UiScreen.text_label("%d %s" % [amount, label_text], 26, UiTheme.INK, true))
	return chip


func _summary_text(value: Variant) -> String:
	if value is Dictionary:
		var lines := PackedStringArray()
		for k in value.keys():
			lines.append("%s: %s" % [k, value[k]])
		return "\n".join(lines)
	return str(value)


func _build_reconnect() -> UiScreen:
	var s := UiScreen.new("Conexão perdida", Vector2(UiScreen.fit_width(PANEL_SMALL), 0))
	s.add_text("Não foi possível falar com o servidor. Seu progresso está salvo.")
	s.add_primary_button("Tentar reconectar", func() -> void: reconnect_requested.emit())
	s.add_button("Voltar ao porto", func() -> void: _to_port())
	return s


func _build_defeat() -> UiScreen:
	var s := UiScreen.new("Derrota", Vector2(UiScreen.fit_width(PANEL_SMALL), 0))
	s.add_text("O grupo caiu. Tente de novo ou volte ao porto.")
	s.add_primary_button("Repetir", func() -> void:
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
