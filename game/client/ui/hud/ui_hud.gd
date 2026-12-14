class_name UiHud
extends UiRoot
## HUD de combate. Só reage ao EventBus. Uso pelo Núcleo:
##   var hud := UiHud.new()
##   add_child(hud)              # liga sozinho ao autoload EventBus
##   hud.set_ally_positions({"p2": Vector3(...)})   # a cada quadro, se quiser marcadores
## Câmera para marcadores/vigor: `hud.set_camera(cam)` (senão usa a Camera3D ativa do viewport).

const STAMINA_OFFSET := Vector2(-48, 40)
const MARGIN := 16
const SUBTITLE_GAP := 24   # legenda fica acima do painel de técnicas
const LEFT_GAP := 12.0     # entre o painel de status e o objetivo (lógico da forja)
const LEGEND_TOP := 266.0  # lógico da forja: abaixo do minimapa e dos botões de zoom
const LEGEND_RIGHT := 62.0
const PROMPT_TOP := 388.0  # lógico da forja: aviso de interação no terço de baixo
const INVENTORY_ACTION := "inventory"

var bus: Node
var local_id: String = ""
var local_node: Node3D
var camera: Camera3D
var ally_positions: Dictionary = {}
var status: UiStatusPanel
var objective: UiObjectivePanel
var top_center: UiTopCenter
var danger: UiDangerBanner
var minimap: UiMinimap
var markers: UiOffscreenMarkers
var abilities: UiAbilityBar
var echo: UiEchoWidget
var legend: UiSignalLegend
var prompt: UiInteractPrompt
var stamina: UiStaminaBar
var subtitles: UiSubtitles
var inventory: UiInventoryPanel
var scene_mode: bool = false
var _bus_widgets: Array[UiBusWidget] = []


func _init(p_bus: Node = null) -> void:
	kind = "hud"
	bus = p_bus
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	InputSetup.ensure_actions()
	_build()
	super._ready()
	if bus == null:
		bus = UiTheme.default_bus()
	if bus != null:
		_bind_all()


func inventory_open() -> bool:
	return inventory.visible


func set_camera(cam: Camera3D) -> void:
	camera = cam


func set_ally_positions(positions: Dictionary) -> void:
	ally_positions = positions


# --- Montagem ---

func _build() -> void:
	markers = UiOffscreenMarkers.new()
	markers.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(markers)
	status = _bus_widget(UiStatusPanel.new())
	objective = _bus_widget(UiObjectivePanel.new())
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", roundi(UiHudArt.px(Vector2(0, LEFT_GAP)).y))
	left.add_child(status)
	left.add_child(objective)
	_slot(left, Control.SIZE_SHRINK_BEGIN, Control.SIZE_SHRINK_BEGIN, Vector4i(MARGIN, MARGIN, 0, 0))
	top_center = _bus_widget(UiTopCenter.new())
	danger = _bus_widget(UiDangerBanner.new())
	var top := VBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	top.add_child(top_center)
	top.add_child(danger)
	top_center.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	danger.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_slot(top, Control.SIZE_SHRINK_CENTER, Control.SIZE_SHRINK_BEGIN, Vector4i(0, MARGIN, 0, 0))
	minimap = UiMinimap.new()
	_slot(minimap, Control.SIZE_SHRINK_END, Control.SIZE_SHRINK_BEGIN, Vector4i(0, MARGIN, MARGIN, 0))
	legend = _bus_widget(UiSignalLegend.new())
	_slot(legend, Control.SIZE_SHRINK_END, Control.SIZE_SHRINK_BEGIN,
			Vector4i(0, roundi(UiHudArt.px(Vector2(0, LEGEND_TOP)).y), roundi(UiHudArt.px(Vector2(LEGEND_RIGHT, 0)).x), 0))
	echo = _bus_widget(UiEchoWidget.new())
	abilities = _bus_widget(UiAbilityBar.new())
	abilities.attach_echo(echo)   # o V fica dentro do painel da barra de técnicas
	_slot(abilities, Control.SIZE_SHRINK_CENTER, Control.SIZE_SHRINK_END, Vector4i(0, 0, 0, MARGIN))
	subtitles = _bus_widget(UiSubtitles.new())
	var above_bar := roundi(UiSkillArt.PANEL.y * UiSkillArt.SCALE) + MARGIN + SUBTITLE_GAP
	_slot(subtitles, Control.SIZE_SHRINK_CENTER, Control.SIZE_SHRINK_END, Vector4i(0, 0, 0, above_bar))
	prompt = _bus_widget(UiInteractPrompt.new())
	_slot(prompt, Control.SIZE_SHRINK_CENTER, Control.SIZE_SHRINK_BEGIN, Vector4i(0, roundi(UiHudArt.px(Vector2(0, PROMPT_TOP)).y), 0, 0))
	stamina = _bus_widget(UiStaminaBar.new())
	add_child(stamina)
	inventory = UiInventoryPanel.new()
	_slot(inventory, Control.SIZE_SHRINK_CENTER, Control.SIZE_SHRINK_CENTER, Vector4i.ZERO)
	move_child(markers, get_child_count() - 2)  # acima dos painéis, abaixo do inventário


func _bus_widget(w: UiBusWidget) -> Variant:
	_bus_widgets.append(w)
	return w


## Coloca `child` num canto/borda usando uma moldura de tela cheia que ignora o mouse.
func _slot(child: Control, h_flag: int, v_flag: int, margins: Vector4i) -> void:
	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_theme_constant_override("margin_left", margins.x)
	m.add_theme_constant_override("margin_top", margins.y)
	m.add_theme_constant_override("margin_right", margins.z)
	m.add_theme_constant_override("margin_bottom", margins.w)
	child.size_flags_horizontal = h_flag
	child.size_flags_vertical = v_flag
	m.add_child(child)
	add_child(m)


func _bind_all() -> void:
	for w in _bus_widgets:
		w.bind(bus)
	bus.connect(&"local_player_ready", _on_local_ready)
	bus.connect(&"camera_mode_changed", _on_camera_mode)
	bus.connect(&"combat_alert", _on_combat_alert)


func _exit_tree() -> void:
	if bus == null or not is_instance_valid(bus):
		return
	for pair in [[&"local_player_ready", _on_local_ready], [&"camera_mode_changed", _on_camera_mode],
			[&"combat_alert", _on_combat_alert]]:
		if bus.is_connected(pair[0], pair[1]):
			bus.disconnect(pair[0], pair[1])


# --- Eventos ---

func _on_local_ready(p_id: String, node: Node3D) -> void:
	local_id = p_id
	local_node = node


func _on_camera_mode(mode: String) -> void:
	scene_mode = mode == "scene"
	_apply_scene_mode()


## O primeiro alerta devolve mapa e técnicas junto com a vista de cima.
func _on_combat_alert(active: bool) -> void:
	if active and scene_mode:
		scene_mode = false
		_apply_scene_mode()


func _apply_scene_mode() -> void:
	minimap.visible = not scene_mode
	abilities.visible = not scene_mode


# --- Entrada ---

func _input(event: InputEvent) -> void:
	if event.is_action_pressed(INVENTORY_ACTION) and not event.is_echo():
		toggle_inventory()
		get_viewport().set_input_as_handled()
	elif inventory.visible and event.is_action_pressed("pause"):
		inventory.close()
		get_viewport().set_input_as_handled()


## Tab abre e fecha. Não toca em `get_tree().paused`.
func toggle_inventory() -> void:
	if inventory.visible:
		inventory.close()
	else:
		inventory.open()


# --- Quadro a quadro ---

func _process(_delta: float) -> void:
	var cam := camera if camera != null else get_viewport().get_camera_3d()
	var s := scale.x
	_update_stamina_position(cam, s)
	if cam == null:
		return
	var flat_right := Vector2(cam.global_transform.basis.x.x, cam.global_transform.basis.x.z)
	var flat_fwd := Vector2(-cam.global_transform.basis.z.x, -cam.global_transform.basis.z.z)
	if flat_fwd.length() < 0.2:   # câmera olhando de cima: usa a "cima" da câmera como frente
		flat_fwd = Vector2(cam.global_transform.basis.y.x, cam.global_transform.basis.y.z)
	minimap.set_orientation(flat_right, flat_fwd)
	subtitles.view_right = Vector3(flat_right.x, 0.0, flat_right.y)
	subtitles.view_forward = Vector3(flat_fwd.x, 0.0, flat_fwd.y)
	var entries: Array = []
	for id in ally_positions.keys():
		entries.append({"id": id, "name": str(id), "pos": ally_positions[id]})
	markers.update_markers(entries, cam, s)
	if local_node != null and is_instance_valid(local_node):
		minimap.set_world(local_node.global_position, ally_positions)


func _update_stamina_position(cam: Camera3D, s: float) -> void:
	if not stamina.visible:
		return
	var anchor := size * 0.5
	if cam != null and local_node != null and is_instance_valid(local_node):
		anchor = cam.unproject_position(local_node.global_position) / s
	stamina.position = anchor + STAMINA_OFFSET
