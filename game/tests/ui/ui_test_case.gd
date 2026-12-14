class_name UiTestCase
extends TestCase
## Base dos testes de Interface: barramento falso isolado + limpeza de nós + Settings restaurado.

var bus: Node
var settings: Node
var _nodes: Array[Node] = []
var _saved_values: Dictionary = {}
var _saved_path: String = ""


func before_each() -> void:
	bus = load("res://shared/event_bus.gd").new()
	settings = UiTheme.settings_node()
	_saved_values = settings.values.duplicate(true)
	_saved_path = settings.save_path
	settings.save_path = "user://ui_test_settings.cfg"


func after_each() -> void:
	for n in _nodes:
		if is_instance_valid(n):
			n.free()
	_nodes.clear()
	bus.free()
	settings.reset_bindings()
	settings.values = _saved_values
	settings.save_path = _saved_path
	settings.apply_bindings()


func add(node: Node) -> Node:
	tree.root.add_child(node)
	_nodes.append(node)
	return node


func key_event(code: Key, pressed: bool = true) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.physical_keycode = code
	ev.keycode = code
	ev.pressed = pressed
	return ev
