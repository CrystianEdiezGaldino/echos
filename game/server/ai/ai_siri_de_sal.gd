class_name AiSiriDeSal
extends RefCounted
## Siri de Sal: avança devagar, ERGUE A PINÇA (aviso em cone frontal, direção travada
## no início do aviso) e só então ataca. Contornar pelo flanco/costas evita o golpe.
## Eventos: ver AiStrike, mais {type:"defeated", id, time}.

enum State { APPROACH, STRIKING, DEAD }

const KIND_PINCER := "siri_pinca"
const MAX_HP := 180
const DEFENSE := 5.0
const MOVE_SPEED := 2.5          # m/s
const TRIGGER_RANGE := 2.2       # m: distância para erguer a pinça
const STOP_RANGE := 2.0          # m: para de andar (evita avanço infinitesimal)
const PINCER_RADIUS := 2.6       # m
const PINCER_ANGLE_DEG := 70.0
const PINCER_WINDUP := 1.0       # s de aviso
const PINCER_DAMAGE := 30.0
const PINCER_RECOVERY := 1.2
const COOLDOWN := 1.5            # s entre golpes
const COOLDOWN_JITTER := 0.5
const BODY_RADIUS := 0.9

var id: String
var hp: int = MAX_HP
var defense: float = DEFENSE
var position: Vector3
var facing := Vector3.FORWARD
var state: State = State.APPROACH

var _rng: RandomNumberGenerator
var _clock := 0.0
var _cooldown := 0.0
var _strike: AiStrike = null
var _strike_seq := 0


func _init(p_id: String, start_position: Vector3, rng: RandomNumberGenerator, initial_delay: float = 0.0) -> void:
	id = p_id
	position = start_position
	_rng = rng
	_cooldown = initial_delay


func is_dead() -> bool:
	return state == State.DEAD


## True enquanto parado preparando/recuperando um golpe (não anda).
func is_striking() -> bool:
	return state == State.STRIKING


func step(dt: float, targets: Array) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	if state == State.DEAD:
		return events
	_clock += dt
	if state == State.STRIKING:
		events.append_array(_strike.step(dt, targets))
		if _strike.is_done():
			_strike = null
			state = State.APPROACH
			_cooldown = COOLDOWN + _rng.randf() * COOLDOWN_JITTER
		return events
	_cooldown -= dt
	var target := AiGeometry.nearest_alive(targets, position)
	if target.is_empty():
		return events
	var dist := AiGeometry.flat(target["pos"] - position).length()
	facing = AiGeometry.direction_to(position, target["pos"], facing)
	if dist > STOP_RANGE:
		position += facing * minf(MOVE_SPEED * dt, dist - STOP_RANGE)
	if dist <= TRIGGER_RANGE and _cooldown <= 0.0:
		events.append(_begin_strike())
	return events


## Recebe dano final (já com defesa, calculado pelo Combate). Devolve eventos.
func take_damage(amount: int) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	if state == State.DEAD or amount <= 0:
		return events
	hp = maxi(hp - amount, 0)
	if hp > 0:
		return events
	if _strike != null:
		events.append_array(_strike.cancel())
		_strike = null
	state = State.DEAD
	events.append({"type": "defeated", "id": id, "time": _clock})
	return events


func _begin_strike() -> Dictionary:
	_strike_seq += 1
	var area := AiGeometry.cone(position, facing, PINCER_RADIUS, PINCER_ANGLE_DEG)
	_strike = AiStrike.new("%s:%d" % [id, _strike_seq], KIND_PINCER, id, area,
		PINCER_DAMAGE, PINCER_WINDUP, PINCER_RECOVERY, _clock)
	state = State.STRIKING
	return _strike.warning_event()
