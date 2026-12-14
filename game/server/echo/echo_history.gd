class_name EchoHistory
extends RefCounted
## Janela circular com as últimas ECHO_BUFFER_STEPS amostras (30 Hz) de UMA pessoa.
## Cada amostra: tick, posição, orientação (yaw, rad) e id da placa sob os pés ("" = nenhuma).
## Lógica pura: o Núcleo chama record() uma vez por passo de simulação.

var _ticks := PackedInt32Array()
var _positions := PackedVector3Array()
var _yaws := PackedFloat32Array()
var _plates: Array[String] = []
var _head := 0    # próxima posição de escrita
var _count := 0


func _init() -> void:
	var cap := GameConst.ECHO_BUFFER_STEPS
	_ticks.resize(cap)
	_positions.resize(cap)
	_yaws.resize(cap)
	_plates.resize(cap)


func record(tick: int, position: Vector3, yaw: float, plate_id: String) -> void:
	_ticks[_head] = tick
	_positions[_head] = position
	_yaws[_head] = yaw
	_plates[_head] = plate_id
	_head = (_head + 1) % GameConst.ECHO_BUFFER_STEPS
	_count = mini(_count + 1, GameConst.ECHO_BUFFER_STEPS)


func clear() -> void:
	_head = 0
	_count = 0


func sample_count() -> int:
	return _count


## Segundos de trecho disponíveis (intervalo entre a amostra mais antiga e a mais nova).
func seconds_available() -> float:
	return float(maxi(_count - 1, 0)) * GameConst.SIM_DT


# Índices cronológicos: 0 = mais antiga, sample_count()-1 = mais recente.
func _slot(index: int) -> int:
	return (_head - _count + index + GameConst.ECHO_BUFFER_STEPS * 2) % GameConst.ECHO_BUFFER_STEPS


func tick_at(index: int) -> int:
	return _ticks[_slot(index)]


func position_at(index: int) -> Vector3:
	return _positions[_slot(index)]


func yaw_at(index: int) -> float:
	return _yaws[_slot(index)]


func plate_at(index: int) -> String:
	return _plates[_slot(index)]


## Maior índice inicial que ainda deixa ECHO_MIN_REMAINING de reprodução. -1 se não há trecho.
func last_valid_start() -> int:
	return _count - 1 - EchoHistory.min_steps()


## Primeiro índice (do mais antigo) com posição livre e >= 1 s restante; -1 se nenhum.
func find_start(is_position_free: Callable) -> int:
	for i in range(0, last_valid_start() + 1):
		if bool(is_position_free.call(position_at(i))):
			return i
	return -1


func has_safe_point(is_position_free: Callable) -> bool:
	return find_start(is_position_free) >= 0


static func min_steps() -> int:
	return int(ceil(GameConst.ECHO_MIN_REMAINING * GameConst.SIM_RATE))
