class_name NetEventBridge
extends Node
## Converte eventos de rede do servidor em sinais do EventBus. Só apresenta o que o servidor
## confirmou: nada aqui concede dano, abre grade ou conclui objetivo. Tipos sem apresentação são ignorados.

var local_id := ""


func setup(net: NetClient) -> void:
	net.event_received.connect(on_event)


func set_local_id(player_id: String) -> void:
	local_id = player_id


func on_event(kind: String, data: Dictionary) -> void:
	match kind:
		"echo_state":
			EventBus.echo_state_changed.emit(local_id, int(data.get("charges", 0)),
				float(data.get("history_seconds", 0.0)), bool(data.get("safe_point", false)))
		"echo_result":
			EventBus.echo_result.emit(local_id, str(data.get("result", "")))
		"echo_spawned":
			EventBus.echo_spawned.emit(str(data.get("echo_id", "")), str(data.get("owner_id", "")),
				data.get("path", PackedVector3Array()), float(data.get("start_time", 0.0)))
		"echo_removed":
			EventBus.echo_removed.emit(str(data.get("echo_id", "")))
		"plate_contact_changed":
			EventBus.plate_contact_changed.emit(str(data.get("plate_id", "")), bool(data.get("active", false)))
		"gate_state_changed":
			EventBus.gate_state_changed.emit(str(data.get("gate_id", "")), bool(data.get("open", false)),
				bool(data.get("locked", false)))
		"room_changed":
			EventBus.room_changed.emit(str(data.get("room_id", "")))
		_:
			pass
