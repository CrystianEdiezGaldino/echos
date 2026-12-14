class_name UiMotionBinder
extends Node
## Liga sozinho as animações de UiMotion a uma árvore de UI, sem a Interface mudar código.
## Uso: `add_child(UiMotionBinder.new())` na raiz da UI (HUD ou menus). Quem recebe animação:
##  - todo BaseButton: hover, foco por teclado, pressionar, desabilitado;
##  - Controls em grupo `ui_modal` (ou meta `ui_motion_role = "modal"`): abrir ao ficar visível;
##  - Controls em grupo `ui_panel` (meta "panel"): entrar ao ficar visível;
##  - UiScreen (meta "screen"): fusão ao ser adicionada depois do binder;
##  - UiInteractPrompt ("prompt") e UiSubtitles ("caption"): entrada e saída;
##  - UiMeter dentro de UiStatusPanel/UiStaminaBar/UiTopCenter (ou meta `ui_motion_ghost`): barra fantasma;
##  - EventBus: objetivo novo, carga de eco, T pronto (pulso) e V negado (tremor).
## Nós adicionados depois são ligados via `child_entered_tree`. Meta `ui_motion_skip` exclui um nó.

const GROUP_MODAL := &"ui_modal"
const GROUP_PANEL := &"ui_panel"
const META_ROLE := "ui_motion_role"        # "modal" | "panel" | "screen" | "caption" | "prompt"
const META_TARGET := "ui_motion_target"    # nome do alvo dos pulsos (ver TARGET_BY_CLASS)
const META_GHOST_METER := "ui_motion_ghost"  # true/false força a barra fantasma
const META_GHOST_CLOSE := "ui_motion_ghost_close"  # true: modal/painel fecha animando mesmo se escondido por fora
const META_SKIP := "ui_motion_skip"
const META_BOUND := "_uim_bound"
const META_SETTLED_DISABLED := "_uim_disabled"

const TARGET_BY_CLASS := {
	"UiEchoWidget": "echo",
	"UiObjectivePanel": "objective",
	"UiInteractPrompt": "prompt",
	"UiSubtitles": "subtitles",
	"UiStatusPanel": "status",
	"UiTopCenter": "top_center",
	"UiDangerBanner": "danger",
}
const ROLE_BY_CLASS := {
	"UiScreen": "screen",
	"UiSubtitles": "caption",
	"UiInteractPrompt": "prompt",
	"UiInventoryPanel": "modal",
}
const GHOST_METER_OWNERS: Array[String] = ["UiStatusPanel", "UiStaminaBar", "UiTopCenter"]
const REFUSAL_RESULTS: Array[String] = ["no_history", "blocked", "no_charges", "already_active"]
const PULSE_SLOTS: Array[String] = ["t"]
const SETTING_KEYS: Array[String] = ["reduce_camera_motion", "reduce_flashes"]

var root: Node
var bus: Node
var _bus_links: Array = []
var _last_objective: String = ""
var _charges: Dictionary = {}
var _cooldowns: Dictionary = {}


func _init(p_bus: Node = null) -> void:
	bus = p_bus
	name = "UiMotionBinder"


func _ready() -> void:
	if root == null:
		root = get_parent()
	if root == null:
		push_error("UiMotionBinder: sem raiz de UI (adicione-o sob a raiz)")
		return
	_scan(root, false)
	_connect_bus()
	var settings := UiTheme.settings_node()
	if settings != null and not settings.changed.is_connected(_on_setting_changed):
		settings.changed.connect(_on_setting_changed)


func _exit_tree() -> void:
	if bus != null and is_instance_valid(bus):
		for pair in _bus_links:
			if bus.is_connected(pair[0], pair[1]):
				bus.disconnect(pair[0], pair[1])
	_bus_links.clear()
	var settings := UiTheme.settings_node()
	if settings != null and settings.changed.is_connected(_on_setting_changed):
		settings.changed.disconnect(_on_setting_changed)


# --- Varredura ---

func _scan(node: Node, animate: bool) -> void:
	_bind_node(node, animate)
	for child in node.get_children():
		_scan(child, animate)


func _on_child_entered(child: Node) -> void:
	_scan(child, true)


func _bind_node(node: Node, animate: bool) -> void:
	if not node.child_entered_tree.is_connected(_on_child_entered):
		node.child_entered_tree.connect(_on_child_entered)
	if not node is Control or node.has_meta(META_SKIP) or node.has_meta(META_BOUND):
		return
	var c := node as Control
	c.set_meta(META_BOUND, true)
	if c is BaseButton:
		_bind_button(c as BaseButton)
	var role := role_of(c)
	if role == "screen":
		if animate:
			_play_screen.call_deferred(c)
	elif role != "":
		_bind_visibility(c, role)
	if _wants_ghost_meter(c):
		c.add_child(UiMeterGhost.new())


static func global_class_of(node: Node) -> String:
	var script: Script = node.get_script()
	return "" if script == null else str(script.get_global_name())


static func role_of(c: Control) -> String:
	if c.has_meta(META_ROLE):
		return str(c.get_meta(META_ROLE))
	if c.is_in_group(GROUP_MODAL):
		return "modal"
	if c.is_in_group(GROUP_PANEL):
		return "panel"
	return str(ROLE_BY_CLASS.get(global_class_of(c), ""))


func _wants_ghost_meter(c: Control) -> bool:
	if global_class_of(c) != "UiMeter" and not c.has_meta(META_GHOST_METER):
		return false
	if c.has_meta(META_GHOST_METER):
		return bool(c.get_meta(META_GHOST_METER))
	var p := c.get_parent()
	while p != null and p != root:
		if GHOST_METER_OWNERS.has(global_class_of(p)):
			return true
		p = p.get_parent()
	return false


# --- Botões ---

func _bind_button(btn: BaseButton) -> void:
	btn.mouse_entered.connect(_set_flag.bind(btn, UiMotion.META_HOVER, true))
	btn.mouse_exited.connect(_set_flag.bind(btn, UiMotion.META_HOVER, false))
	btn.focus_entered.connect(_set_flag.bind(btn, UiMotion.META_FOCUS, true))
	btn.focus_exited.connect(_set_flag.bind(btn, UiMotion.META_FOCUS, false))
	btn.button_down.connect(_set_flag.bind(btn, UiMotion.META_DOWN, true))
	btn.button_up.connect(_set_flag.bind(btn, UiMotion.META_DOWN, false))
	btn.draw.connect(_check_disabled.bind(btn))
	btn.visibility_changed.connect(_button_visibility.bind(btn))
	btn.set_meta(META_SETTLED_DISABLED, btn.disabled)
	if btn.disabled:
		UiMotion.button_refresh(btn, true)


func _set_flag(btn: BaseButton, flag: String, value: bool) -> void:
	btn.set_meta(flag, value)
	UiMotion.button_refresh(btn)


func _check_disabled(btn: BaseButton) -> void:
	if btn.disabled != bool(btn.get_meta(META_SETTLED_DISABLED, false)):
		btn.set_meta(META_SETTLED_DISABLED, btn.disabled)
		UiMotion.button_refresh(btn)


func _button_visibility(btn: BaseButton) -> void:
	if not btn.is_visible_in_tree():
		UiMotion.button_reset(btn)
		if btn.disabled:
			UiMotion.button_refresh(btn, true)


# --- Modal, painel, prompt, legenda ---

func _bind_visibility(c: Control, role: String) -> void:
	c.set_meta(UiMotion.META_VISIBLE, c.visible)
	c.visibility_changed.connect(_on_visibility.bind(c, role))


func _on_visibility(c: Control, role: String) -> void:
	if bool(c.get_meta(UiMotion.META_SELF_TOGGLE, false)):
		return
	var now := c.visible
	if now == bool(c.get_meta(UiMotion.META_VISIBLE, false)):
		return
	c.set_meta(UiMotion.META_VISIBLE, now)
	if now:
		if c.is_inside_tree() and c.is_visible_in_tree():
			_play_in(c, role)
		return
	if _ghost_close_wanted(c, role):
		_start_ghost.call_deferred(c, role)
	else:
		UiMotion.reset(c)


func _play_in(c: Control, role: String) -> void:
	match role:
		"modal":
			UiMotion.modal_open(c)
		"prompt":
			UiMotion.prompt_in(c)
		"caption":
			UiMotion.caption_in(c)
		_:
			UiMotion.panel_enter(c)


func _ghost_close_wanted(c: Control, role: String) -> bool:
	if c.has_meta(META_GHOST_CLOSE):
		return bool(c.get_meta(META_GHOST_CLOSE))
	return role == "prompt" or role == "caption"


func _start_ghost(c: Control, role: String) -> void:
	if not is_instance_valid(c) or c.visible or not c.is_inside_tree():
		return
	var parent := c.get_parent()
	if parent is CanvasItem and not (parent as CanvasItem).is_visible_in_tree():
		return
	match role:
		"modal":
			UiMotion.modal_ghost_close(c)
		"prompt":
			UiMotion.show_silently(c)
			c.set_meta(UiMotion.META_GHOST, true)
			UiMotion.prompt_out(c)
		"caption":
			UiMotion.show_silently(c)
			c.set_meta(UiMotion.META_GHOST, true)
			UiMotion.caption_out(c)
		_:
			UiMotion.ghost_hide(c)


func _play_screen(c: Control) -> void:
	if is_instance_valid(c) and c.is_inside_tree():
		UiMotion.screen_in(c)


# --- Alvos dos pulsos ---

func find_target(target: String) -> Control:
	return _search(root, target)


func _search(node: Node, target: String) -> Control:
	if node is Control:
		var c := node as Control
		if str(c.get_meta(META_TARGET, "")) == target or _class_target(c) == target:
			return c
	for child in node.get_children():
		var found := _search(child, target)
		if found != null:
			return found
	return null


func _class_target(c: Control) -> String:
	var cls := global_class_of(c)
	if cls == "UiAbilitySlot":
		return "ability_" + str(c.get("slot"))
	return str(TARGET_BY_CLASS.get(cls, ""))


func pulse_target(target: String) -> void:
	var c := find_target(target)
	if c != null and c.is_visible_in_tree():
		UiMotion.pulse(c)


func shake_target(target: String) -> void:
	var c := find_target(target)
	if c != null and c.is_visible_in_tree():
		UiMotion.shake(c)


# --- EventBus ---

func _connect_bus() -> void:
	if bus == null:
		bus = UiTheme.default_bus()
	if bus == null:
		return
	_link(&"objective_changed", _on_objective)
	_link(&"echo_state_changed", _on_echo_state)
	_link(&"echo_result", _on_echo_result)
	_link(&"ability_cooldowns_changed", _on_cooldowns)
	_link(&"subtitle", _on_subtitle)
	_link(&"interact_target_changed", _on_interact_target)
	_link(&"interact_progress", _on_interact_progress)


func _link(signal_name: StringName, callback: Callable) -> void:
	if not bus.has_signal(signal_name):
		return
	bus.connect(signal_name, callback)
	_bus_links.append([signal_name, callback])


func _on_objective(text: String) -> void:
	if text != "" and text != _last_objective:
		pulse_target("objective")
	_last_objective = text


func _on_echo_state(player_id: String, charges: int, _history: float, _safe: bool) -> void:
	var previous: int = int(_charges.get(player_id, -1))
	_charges[player_id] = charges
	if previous >= 0 and charges > previous:
		pulse_target("echo")


func _on_echo_result(_player_id: String, result: String) -> void:
	if REFUSAL_RESULTS.has(result):
		shake_target("echo")


func _on_cooldowns(player_id: String, cooldowns: Dictionary) -> void:
	for slot in PULSE_SLOTS:
		var key := player_id + ":" + slot
		var now := float(cooldowns.get(slot, 0.0))
		if float(_cooldowns.get(key, 0.0)) > 0.0 and now <= 0.0:
			pulse_target("ability_" + slot)
		_cooldowns[key] = now


func _on_subtitle(_text: String, _direction: Vector3, _duration: float) -> void:
	var c := find_target("subtitles")
	if c == null or not c.visible:
		return
	UiMotion.cancel_exit(c)
	UiMotion.caption_in(c)


func _on_interact_target(target_id: String, _action: String, _name: String) -> void:
	if target_id == "":
		return
	var c := find_target("prompt")
	if c != null:
		UiMotion.cancel_exit(c)


func _on_interact_progress(_id: String, _value: float) -> void:
	var c := find_target("prompt")
	if c != null:
		UiMotion.cancel_exit(c)


# --- Acessibilidade ao vivo ---

func _on_setting_changed(key: String, _value: Variant) -> void:
	if SETTING_KEYS.has(key) and root != null:
		_refresh_buttons(root)


func _refresh_buttons(node: Node) -> void:
	if node is BaseButton and node.has_meta(META_BOUND):
		UiMotion.button_refresh(node as BaseButton)
	for child in node.get_children():
		_refresh_buttons(child)
