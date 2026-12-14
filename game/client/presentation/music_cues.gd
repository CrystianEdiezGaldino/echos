class_name MusicCues
extends Node
## Troca a música pela situação do cliente: área (sala) e intensidade (explorar, alerta, combate).
## Não decide regra: lê perigo (danger_warning/danger_cleared) e os golpes e técnicas do jogador local,
## e pede a troca por EventBus.music_state_requested. Só emite quando a intensidade muda.

const COMBAT_HOLD_SECONDS := 4.0   # s de combate depois do último golpe ou técnica do jogador local
const INTENSITY_EXPLORE := "explore"
const INTENSITY_ALERT := "alert"
const INTENSITY_COMBAT := "combat"

var area := ""
var _warnings: Dictionary = {}
var _local_id := ""
var _combat_left := 0.0
var _intensity := ""


func _ready() -> void:
	EventBus.danger_warning.connect(_on_danger_warning)
	EventBus.danger_cleared.connect(_on_danger_cleared)
	EventBus.ability_used.connect(_on_ability_used)
	EventBus.combat_result.connect(_on_combat_result)
	EventBus.local_player_ready.connect(_on_local_player_ready)


func _exit_tree() -> void:
	for pair in [["danger_warning", "_on_danger_warning"], ["danger_cleared", "_on_danger_cleared"],
			["ability_used", "_on_ability_used"], ["combat_result", "_on_combat_result"],
			["local_player_ready", "_on_local_player_ready"]]:
		var handler := Callable(self, pair[1])
		if EventBus.is_connected(pair[0], handler):
			EventBus.disconnect(pair[0], handler)


func _process(delta: float) -> void:
	if _combat_left > 0.0:
		_combat_left = maxf(_combat_left - delta, 0.0)
	_refresh()


## Sala atual: "entrada" na sala de prova, "port" no treino. Troca a área e recalcula a intensidade.
func set_area(new_area: String) -> void:
	area = new_area
	_intensity = ""
	_refresh()


func current_intensity() -> String:
	if not _warnings.is_empty():
		return INTENSITY_ALERT
	if _combat_left > 0.0:
		return INTENSITY_COMBAT
	return INTENSITY_EXPLORE


func _refresh() -> void:
	if area == "":
		return
	var nova := current_intensity()
	if nova == _intensity:
		return
	_intensity = nova
	EventBus.music_state_requested.emit(area, nova)


func _on_danger_warning(warning_id: String, _kind: String, _area: Dictionary, _duration: float) -> void:
	_warnings[warning_id] = true
	_refresh()


func _on_danger_cleared(warning_id: String) -> void:
	_warnings.erase(warning_id)
	_refresh()


func _on_ability_used(caster_id: String, _ability_id: String, _origin: Vector3, _direction: Vector3) -> void:
	_mark_combat(caster_id)


func _on_combat_result(result: String, target_id: String, source_id: String) -> void:
	if result == "hit" or result == "guarded":
		_mark_combat(source_id)


func _on_local_player_ready(player_id: String, _node: Node3D) -> void:
	_local_id = player_id


func _mark_combat(actor_id: String) -> void:
	if actor_id != _local_id or _local_id == "":
		return
	_combat_left = COMBAT_HOLD_SECONDS
	_refresh()
