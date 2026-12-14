class_name FeedbackRouter
extends Node
## Liga os sinais de técnica e de estado de combate ao som (AudioDirector) e ao efeito (RenderVfx).
## Só apresenta o que o servidor confirmou. "audio" e "vfx" são injetáveis (testes usam dublês);
## "resolver" devolve o nó 3D de um id (boneco de treino, jogador local) ou null.

const STATUS_EFFECTS := {"wet": "estado-molhado", "empower": "estado-fortalecido", "mark": "estado-marcado"}   # status do servidor -> flipbook; sem efeito: fica no log
const GUARD_EFFECT := "escudo"
const PHASE_LAUNCH := "lancar"
const PHASE_IMPACT := "impacto"

var audio: Object
var vfx: Object
var resolver: Callable = Callable()
var _status_handles: Dictionary = {}   # "alvo|status" -> handle do laço
var _status_left: Dictionary = {}      # "alvo|status" -> segundos restantes do status (servidor)


func _ready() -> void:
	EventBus.ability_used.connect(_on_ability_used)
	EventBus.ability_impact.connect(_on_ability_impact)
	EventBus.combat_status.connect(_on_combat_status)
	EventBus.combat_result.connect(_on_combat_result)


func _exit_tree() -> void:
	for signal_name in ["ability_used", "ability_impact", "combat_status", "combat_result"]:
		var handler := Callable(self, "_on_" + signal_name)
		if EventBus.is_connected(signal_name, handler):
			EventBus.disconnect(signal_name, handler)


func _on_ability_used(_caster_id: String, ability_id: String, origin: Vector3, direction: Vector3) -> void:
	if audio != null:
		audio.play_ability(ability_id, PHASE_LAUNCH)
	if vfx != null:
		vfx.play_ability(ability_id, PHASE_LAUNCH, origin, direction)


func _on_ability_impact(ability_id: String, pos: Vector3, direction: Vector3) -> void:
	if audio != null:
		audio.play_ability(ability_id, PHASE_IMPACT)
	if vfx != null:
		vfx.play_ability(ability_id, PHASE_IMPACT, pos, direction)


func _process(delta: float) -> void:
	for chave in _status_left.keys():
		_status_left[chave] = float(_status_left[chave]) - delta
		if float(_status_left[chave]) <= 0.0:
			_stop_status(chave)


func _on_combat_status(target_id: String, status: String, seconds: float) -> void:
	var nome := String(STATUS_EFFECTS.get(status, ""))
	var alvo := _node_of(target_id)
	if nome == "" or alvo == null or vfx == null:
		return
	var chave := "%s|%s" % [target_id, status]
	if _status_handles.has(chave):
		_stop_status(chave)
	_status_handles[chave] = vfx.attach(nome, alvo)
	_status_left[chave] = maxf(seconds, 0.0)


## Para o laço do status quando a duração do servidor acaba (ou ao reaplicar).
func _stop_status(chave: String) -> void:
	if _status_handles.has(chave) and vfx != null:
		vfx.stop(int(_status_handles[chave]))
	_status_handles.erase(chave)
	_status_left.erase(chave)


func _on_combat_result(result: String, target_id: String, _source_id: String) -> void:
	if result != "guarded" or vfx == null:
		return
	var alvo := _node_of(target_id)
	if alvo != null:
		vfx.play(GUARD_EFFECT, alvo.global_position)


func _node_of(id: String) -> Node3D:
	if not resolver.is_valid():
		return null
	return resolver.call(id) as Node3D
