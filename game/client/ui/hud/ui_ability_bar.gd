class_name UiAbilityBar
extends UiBusWidget
## ⚠ BARRA DE TÉCNICAS TRANCADA. O criador aprovou este visual e pediu, em 13/12/2026, que ele
## não seja mexido em hipótese nenhuma. Não altere este arquivo, as medidas, a ordem de desenho
## nem as peças de art/ui/hud e art/ui/icones que ele usa, sem pedido explícito do criador.
## O teste tests/ui/test_skillbar_lock.gd falha se algo mudar (regra 8 do CONTRATOS.md).
## Barra de técnicas da forja: painel azul-marinho com Q/R/F/C, o despertar (T) e o
## lugar do eco (V). Recargas chegam por `ability_cooldowns_changed`; o eco é um
## UiEchoWidget encaixado com `attach_echo`.

const SLOTS := ["q", "r", "f", "c", "t"]
const ACTIONS := {"q": "ability_q", "r": "ability_r", "f": "ability_f", "c": "ability_c", "t": "awaken"}
const ALIASES := {"awaken": "t"}

var cooldowns: Dictionary = {}   # slot -> segundos restantes
var t_ready: bool = false
var affinity: String = UiSkillArt.DEFAULT_AFFINITY
var canvas: Control
var _max_seen: Dictionary = {}
var _slot_nodes: Dictionary = {}  # slot -> UiAbilitySlot


func _init() -> void:
	theme_type_variation = ""
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	canvas = Control.new()
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.custom_minimum_size = UiSkillArt.PANEL * UiSkillArt.SCALE
	canvas.draw.connect(_draw_panel)
	add_child(canvas)
	for slot in SLOTS:
		var node := UiAbilitySlot.new(slot, ACTIONS[slot])
		_slot_nodes[slot] = node
		canvas.add_child(node)
	set_affinity(affinity)


func _bind_signals() -> void:
	_on(&"ability_cooldowns_changed", _on_cooldowns)
	var settings := UiTheme.settings_node()
	if settings != null and not settings.changed.is_connected(_on_setting):
		settings.changed.connect(_on_setting)


## Põe o eco (V) no lugar dele dentro do painel.
func attach_echo(echo: Control) -> void:
	var area := UiSkillArt.ECHO_AREA
	if echo.get_parent() != null:
		echo.get_parent().remove_child(echo)
	canvas.add_child(echo)
	echo.position = area.position * UiSkillArt.SCALE
	echo.size = area.size * UiSkillArt.SCALE


## Troca os ícones de Q/R/F/C: "mare", "brasa" ou "vendaval".
func set_affinity(p_affinity: String) -> void:
	if not UiSkillArt.ICONS.has(p_affinity):
		push_error("UiAbilityBar: afinidade desconhecida %s" % p_affinity)
		return
	affinity = p_affinity
	for slot in SLOTS:
		(_slot_nodes[slot] as UiAbilitySlot).set_icon(UiSkillArt.icon_name(affinity, slot))


func cooldown_text(slot: String) -> String:
	return (_slot_nodes[slot] as UiAbilitySlot).center_text


func slot_node(slot: String) -> UiAbilitySlot:
	return _slot_nodes[slot]


func _draw_panel() -> void:
	var area := Rect2(Vector2.ZERO, UiSkillArt.PANEL * UiSkillArt.SCALE)
	UiSkillArt.draw_piece(canvas, UiSkillArt.hud_texture("tecnicas-painel"), area)


func _on_cooldowns(p_id: String, p_cooldowns: Dictionary) -> void:
	if not _is_local(p_id):
		return
	for raw in p_cooldowns.keys():
		var slot := str(raw).to_lower().trim_prefix("ability_")
		slot = ALIASES.get(slot, slot)
		if not _slot_nodes.has(slot):
			continue
		var left := float(p_cooldowns[raw])
		cooldowns[slot] = left
		_max_seen[slot] = maxf(float(_max_seen.get(slot, 0.0)), left)
		(_slot_nodes[slot] as UiAbilitySlot).set_cooldown(left, float(_max_seen[slot]))
	t_ready = cooldowns.has("t") and float(cooldowns["t"]) <= 0.0
	(_slot_nodes["t"] as UiAbilitySlot).set_expanded(t_ready)


func _on_setting(key: String, _v: Variant) -> void:
	if key == "bindings":
		for slot in SLOTS:
			(_slot_nodes[slot] as UiAbilitySlot).refresh_key()
