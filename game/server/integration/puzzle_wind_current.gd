class_name PuzzleWindCurrent
extends RefCounted
## Corrente de vento (14-Roteiro, capítulo 11; atalho nas Falésias): faixa retangular que empurra quem
## está dentro, na direção do vento, só enquanto o vento sopra. O vento alterna por relógio fixo (sem
## aleatoriedade): sopra `blow_seconds`, pausa `pause_seconds`. Não machuca nem tira ninguém da ilha:
## quem cai volta à última plataforma (regra da expedição, fora deste componente).
## Eventos: wind_changed {current_id, blowing} só na mudança de estado.

const DEFAULT_SPEED := 3.0
const DEFAULT_BLOW_SECONDS := 6.0
const DEFAULT_PAUSE_SECONDS := 6.0

var current_id: String
var center: Vector3
var size: Vector2
var direction: Vector3
var speed: float
var blow_seconds: float
var pause_seconds: float
var blowing := false
var _clock := 0.0


func _init(p_id: String, p_center: Vector3, p_size: Vector2, p_direction: Vector3,
		p_speed: float = DEFAULT_SPEED, p_blow: float = DEFAULT_BLOW_SECONDS,
		p_pause: float = DEFAULT_PAUSE_SECONDS) -> void:
	current_id = p_id
	center = p_center
	size = p_size
	direction = Vector3(p_direction.x, 0.0, p_direction.z).normalized()
	speed = p_speed
	blow_seconds = p_blow
	pause_seconds = p_pause


func cycle_seconds() -> float:
	return blow_seconds + pause_seconds


## Avança o relógio do vento. Devolve o evento só quando o vento muda de estado.
func step(dt: float) -> Array[Dictionary]:
	_clock = fmod(_clock + dt, cycle_seconds())
	var now := _clock < blow_seconds
	if now == blowing:
		return []
	blowing = now
	return [{"type": "wind_changed", "current_id": current_id, "blowing": blowing}]


## Empurra as posições de quem está dentro da faixa, enquanto o vento sopra. Devolve só os que se moveram.
func carry(positions: Dictionary, dt: float) -> Dictionary:
	var moved := {}
	if not blowing:
		return moved
	for id in positions:
		var pos: Vector3 = positions[id]
		if PuzzleRules.inside(pos, center, size):
			moved[id] = pos + direction * speed * dt
	return moved
