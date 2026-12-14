class_name CervoModelView
extends Node
## Cervo da Maré com o modelo 3D (apresentação). Escolhe a animação pelos eventos do servidor e leva
## o corpo até a última posição recebida. Não decide golpe, dano nem libertação.
##
## Clipes do MOB_CervoMare.glb: parado, andar, corrida, aviso_corrida, chifrada, anel, dano,
## atordoado, libertacao. Os quatro primeiros e "atordoado" repetem; os outros tocam uma vez.

const MODEL_PATH := "res://art/models/cervo/MOB_CervoMare.glb"
const ANIM_IDLE := "parado"
const ANIM_WALK := "andar"
const ANIM_RUN := "corrida"
const ANIM_CHARGE_WARN := "aviso_corrida"
const ANIM_GORE := "chifrada"
const ANIM_RING := "anel"
const ANIM_HURT := "dano"
const ANIM_STUN := "atordoado"
const ANIM_FREE := "libertacao"
const STATE_STUNNED := "stunned"
const BLEND_SECONDS := 0.2
const CHARGE_SPEED := 20.0          # m/s do corpo na investida (o servidor salta 12 m de uma vez)
const ARRIVE_EPSILON := 0.05        # m: abaixo disso o corpo está parado
const WALK_ANIM_SPEED := 1.4        # o clipe de andar foi feito para um passo mais lento que 4 m/s
## Instante do golpe dentro de cada clipe (s): o clipe estica para o golpe cair no fim do aviso.
const STRIKE_MARK := {
	ANIM_CHARGE_WARN: 1.2,
	ANIM_GORE: 0.72,
	ANIM_RING: 0.95,
}

var body: Node3D
var anim: AnimationPlayer
var _target := Vector3.ZERO
var _speed := AiCervoDaMare.MOVE_SPEED
var _action := ""                   # clipe de uma vez em andamento ("" = andar/parar livre)
var _state := ""
var _warning_kinds: Dictionary = {} # warning_id -> kind


func setup(body_node: Node3D, player: AnimationPlayer) -> void:
	body = body_node
	anim = player
	_target = body.position
	anim.animation_finished.connect(_on_animation_finished)
	_play(ANIM_IDLE)


func current() -> String:
	return String(anim.current_animation) if anim != null else ""


func on_moved(pos: Vector3, facing: Vector3, state: String) -> void:
	_target = pos
	if facing.length_squared() > 0.0:
		body.rotation.y = atan2(facing.x, facing.z)
	if _action == ANIM_FREE:
		return
	if state == STATE_STUNNED and _state != STATE_STUNNED:
		_action = ANIM_STUN
		_play(ANIM_STUN)
	elif state != STATE_STUNNED and _action == ANIM_STUN:
		_action = ""
	_state = state


func on_warning(warning_id: String, kind: String, duration: float) -> void:
	var clip := ""
	match kind:
		AiCervoDaMare.KIND_CHARGE:
			clip = ANIM_CHARGE_WARN
		AiCervoDaMare.KIND_GORE:
			clip = ANIM_GORE
		AiCervoDaMare.KIND_RING:
			clip = ANIM_RING
	if clip == "" or _action == ANIM_FREE:
		return
	_warning_kinds[warning_id] = kind
	_play_once(clip, duration)


func on_warning_cleared(warning_id: String) -> void:
	var kind: String = _warning_kinds.get(warning_id, "")
	_warning_kinds.erase(warning_id)
	if kind == AiCervoDaMare.KIND_CHARGE:
		_speed = CHARGE_SPEED
		if _action == ANIM_CHARGE_WARN:
			_action = ""


## Golpe recebido: só mostra o tranco quando o Cervo não está no meio de outra ação.
func on_hit_taken() -> void:
	if _action == "":
		_play_once(ANIM_HURT, 0.0)


func on_liberated() -> void:
	_action = ANIM_FREE
	_warning_kinds.clear()
	_play(ANIM_FREE)


func _process(delta: float) -> void:
	if body == null:
		return
	var to_target := _target - body.position
	var dist := to_target.length()
	if dist > ARRIVE_EPSILON:
		body.position += to_target / dist * minf(_speed * delta, dist)
	else:
		_speed = AiCervoDaMare.MOVE_SPEED
	if _action == "":
		_play_locomotion(dist > ARRIVE_EPSILON)


func _play_locomotion(moving: bool) -> void:
	if not moving:
		_play(ANIM_IDLE)
	elif _speed > AiCervoDaMare.MOVE_SPEED:
		_play(ANIM_RUN)
	else:
		_play(ANIM_WALK, WALK_ANIM_SPEED)


## Toca um clipe de uma vez. Com duração de aviso, estica o clipe para o golpe cair no fim do aviso.
func _play_once(clip: String, warning_seconds: float) -> void:
	var speed := 1.0
	if warning_seconds > 0.0 and STRIKE_MARK.has(clip):
		speed = float(STRIKE_MARK[clip]) / warning_seconds
	_action = clip
	anim.play(clip, BLEND_SECONDS, speed)


func _play(clip: String, speed: float = 1.0) -> void:
	if not anim.has_animation(clip):
		push_error("CervoModelView: clipe '%s' ausente em %s" % [clip, MODEL_PATH])
		return
	if current() == clip and is_equal_approx(anim.get_playing_speed(), speed):
		return
	anim.play(clip, BLEND_SECONDS, speed)


func _on_animation_finished(clip: StringName) -> void:
	if String(clip) == _action and _action != ANIM_FREE and _action != ANIM_STUN:
		_action = ""
