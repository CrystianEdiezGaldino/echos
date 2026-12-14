class_name UiSfx
extends RefCounted
## Sons de interface (forja: interface/*). Cada UiRoot chama `watch(self)` e todo controle que
## entra debaixo dele ganha o som certo: botão = clique, passar o cursor = foco, aba = aba,
## alternador = liga/desliga, deslizante = deslizante. O som sai por AudioDirector.ui_sound.

const META_WIRED := &"ui_sfx_wired"
const REPEAT_GAP_MS := 50          # o mesmo som não repete em menos que isto
const SLIDER_GAP_MS := 70          # arrastar o deslizante não vira metralhadora
const FOCUS_QUIET_MS := 300        # depois de abrir ou clicar, o foco automático fica calado
const PAGE_AFTER_MS := 150
const DIRECTOR_PATH := "AudioDirector"

## Destino do som; vazio = autoload AudioDirector. Os testes trocam por um coletor.
static var sink: Callable = Callable()
static var _last_ms: Dictionary = {}   # cue -> Time.get_ticks_msec()
static var _last_loud_ms: int = -FOCUS_QUIET_MS


## Liga os sons em `root` e em tudo que entrar debaixo dele depois.
static func watch(root: Node) -> void:
	if root == null or root.has_meta(META_WIRED):
		return
	root.set_meta(META_WIRED, true)
	root.child_entered_tree.connect(_on_child_entered)
	for child in root.get_children():
		_on_child_entered(child)


## Toca um som de interface respeitando os intervalos.
static func play(cue: String) -> void:
	var now := Time.get_ticks_msec()
	var gap := SLIDER_GAP_MS if cue == "deslizante" else REPEAT_GAP_MS
	if now - int(_last_ms.get(cue, -gap)) < gap:
		return
	if cue == "foco" and now - _last_loud_ms < FOCUS_QUIET_MS:
		return
	# Virar a página logo depois de um clique ou de voltar: o primeiro som já basta.
	if cue == "pagina" and now - _last_loud_ms < PAGE_AFTER_MS:
		return
	_last_ms[cue] = now
	if cue != "foco":
		_last_loud_ms = now
	if sink.is_valid():
		sink.call(cue)
		return
	var tree := Engine.get_main_loop() as SceneTree
	var director: Node = tree.root.get_node_or_null(DIRECTOR_PATH) if tree != null else null
	if director != null and director.has_method("play_ui"):
		director.play_ui(cue)


## Zera os intervalos (testes).
static func reset() -> void:
	_last_ms.clear()
	_last_loud_ms = -FOCUS_QUIET_MS


static func _on_child_entered(node: Node) -> void:
	if node.has_meta(META_WIRED):
		return
	node.set_meta(META_WIRED, true)
	_wire(node)
	node.child_entered_tree.connect(_on_child_entered)
	for child in node.get_children():
		_on_child_entered(child)


static func _wire(node: Node) -> void:
	if node is BaseButton:
		_wire_button(node as BaseButton)
	elif node is Range and node is Slider:
		(node as Range).value_changed.connect(func(_v: float) -> void: play("deslizante"))
	elif node is TabBar:
		(node as TabBar).tab_changed.connect(func(_t: int) -> void: play("aba"))
	elif node is TabContainer:
		(node as TabContainer).tab_changed.connect(func(_t: int) -> void: play("aba"))


static func _wire_button(button: BaseButton) -> void:
	button.mouse_entered.connect(func() -> void:
		if not button.disabled:
			play("foco"))
	if button.toggle_mode and button.button_group != null:
		button.pressed.connect(func() -> void: play("aba"))
	elif button.toggle_mode:
		button.toggled.connect(func(on: bool) -> void:
			play("alternador-liga" if on else "alternador-desliga"))
	else:
		button.pressed.connect(func() -> void: play("clique"))
