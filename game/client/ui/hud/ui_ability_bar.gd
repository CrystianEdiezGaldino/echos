class_name UiAbilityBar
extends UiBusWidget
## Base central: recargas numéricas de Q/R/F/C e T (expande ao carregar).

const SLOTS := ["q", "r", "f", "c", "t"]
const ACTIONS := {"q": "ability_q", "r": "ability_r", "f": "ability_f", "c": "ability_c", "t": "awaken"}
const ALIASES := {"awaken": "t"}
const SLOT_SIZE := Vector2(54, 54)
const T_READY_WIDTH := 110.0

var cooldowns: Dictionary = {}   # slot -> segundos restantes
var t_ready: bool = false
var _max_seen: Dictionary = {}
var _slot_nodes: Dictionary = {}  # slot -> Control (UiAbilitySlot)


func _init() -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	add_child(row)
	for slot in SLOTS:
		var node := UiAbilitySlot.new(slot, ACTIONS[slot])
		_slot_nodes[slot] = node
		row.add_child(node)


func _bind_signals() -> void:
	_on(&"ability_cooldowns_changed", _on_cooldowns)
	var settings := UiTheme.settings_node()
	if settings != null and not settings.changed.is_connected(_on_setting):
		settings.changed.connect(_on_setting)


func cooldown_text(slot: String) -> String:
	return (_slot_nodes[slot] as UiAbilitySlot).center_text


func slot_node(slot: String) -> UiAbilitySlot:
	return _slot_nodes[slot]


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
