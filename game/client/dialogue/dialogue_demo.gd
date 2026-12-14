extends Node
## Demo da tela de diálogo: Iara fala sobre o porto, troca de fala, pergunta com três
## escolhas (uma com etiqueta de chance), o foco desce e sobe e a escolha é confirmada.
## As teclas são simuladas pela fila de entrada real (Input.parse_input_event).
## Rodar: godot --path game --resolution 1280x720 res://client/dialogue/dialogue_demo.tscn
## Opções depois de "--": --scale=<0.8..1.5> (escala de interface), --reduced (movimento reduzido),
## --manual (sem roteiro: E avança, setas/WASD/1–4/mouse escolhem).
## Os dados são só da demo (dialogue_demo.json); a etiqueta de chance é apresentação.

const DEMO_KEY := "demo_iara"
const DEMO_DATA := "res://client/dialogue/dialogue_demo.json"
const BACKGROUND := "res://art/ui/dialogo/demo-fundo-porto.jpg"
## Roteiro: [segundos desde o início, ação]. "start" abre a conversa; o resto são teclas.
const SCRIPT_STEPS := [
	[0.4, "start"],
	[2.8, "interact"],   # segunda fala (com gesto)
	[3.5, "interact"],   # E no meio da escrita completa o texto
	[4.7, "interact"],   # pergunta com escolhas
	[6.6, "ui_down"],    # foco na escolha com teste de Furtividade
	[7.6, "ui_down"],
	[8.4, "ui_up"],
	[9.4, "interact"],   # confirma "Pelos telhados"
	[12.0, "interact"],  # encerra
]

var runner := DialogueRunner.new()
var box: DialogueBox


func _ready() -> void:
	var manual := _apply_args()
	_register_data()
	var bg := TextureRect.new()
	bg.texture = load(BACKGROUND) as Texture2D
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var layer := CanvasLayer.new()
	add_child(layer)
	box = DialogueBox.new()
	layer.add_child(box)
	if manual:
		runner.start(DEMO_KEY, {})
	else:
		_play_script.call_deferred()


func _exit_tree() -> void:
	DialogueLibrary.unregister(DEMO_KEY)


## O papel do DialogueController: E com o texto completo avança a conversa.
func _unhandled_input(event: InputEvent) -> void:
	if runner.active and event.is_action_pressed("interact"):
		runner.advance()


func _apply_args() -> bool:
	var manual := false
	var settings := UiTheme.settings_node()
	for arg in OS.get_cmdline_user_args():
		manual = manual or arg == "--manual"
		if settings == null:
			continue
		if arg.begins_with("--scale="):
			settings.set_value("ui_scale", float(arg.substr(8)))
		elif arg == "--reduced":
			settings.set_value("reduce_camera_motion", true)
			settings.set_value("reduce_flashes", true)
	return manual


func _register_data() -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DEMO_DATA))
	if not parsed is Dictionary:
		push_error("dialogue_demo: dados inválidos em %s" % DEMO_DATA)
		return
	DialogueLibrary.register(DEMO_KEY, parsed as Dictionary)


func _play_script() -> void:
	var elapsed := 0.0
	for step in SCRIPT_STEPS:
		var at: float = step[0]
		await get_tree().create_timer(at - elapsed).timeout
		elapsed = at
		_do(String(step[1]))


func _do(action: String) -> void:
	if action == "start":
		if not runner.start(DEMO_KEY, {}):
			push_error("dialogue_demo: a conversa não começou")
		return
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	Input.parse_input_event(ev)
	var up := InputEventAction.new()
	up.action = action
	up.pressed = false
	Input.parse_input_event(up)
