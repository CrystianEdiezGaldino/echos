class_name UiBusWidget
extends PanelContainer
## Base dos widgets do HUD: só reage a sinais do EventBus (ou de um barramento falso nos testes).
## Subclasses sobrescrevem `_bind_signals()` e chamam `_on(sinal, método)`.

var bus: Node
var local_id: String = ""
var _connections: Array = []


func _init() -> void:
	theme_type_variation = "HudPanel"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func bind(p_bus: Node) -> void:
	_unbind()
	bus = p_bus
	if bus == null:
		return
	_on(&"local_player_ready", _on_local_player_ready)
	_bind_signals()


func _exit_tree() -> void:
	_unbind()


func _bind_signals() -> void:
	pass


func _on(signal_name: StringName, callback: Callable) -> void:
	if bus == null or not bus.has_signal(signal_name):
		push_error("UiBusWidget: sinal ausente %s" % signal_name)
		return
	bus.connect(signal_name, callback)
	_connections.append([signal_name, callback])


func _unbind() -> void:
	if bus != null and is_instance_valid(bus):
		for pair in _connections:
			if bus.is_connected(pair[0], pair[1]):
				bus.disconnect(pair[0], pair[1])
	_connections.clear()
	bus = null


## Sem jogador local conhecido, todo evento conta como local.
func _is_local(player_id: String) -> bool:
	return local_id == "" or player_id == local_id


func _on_local_player_ready(player_id: String, _node: Node3D) -> void:
	local_id = player_id
