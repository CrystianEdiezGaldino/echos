class_name DemoEchoScript
extends RefCounted
## Roteiro da gravação --demo-echo (só apresentação): vai à placa, fica DEMO_HOLD_SECONDS parado,
## aperta V e corre até passar da grade. Não concede nada: só produz entradas, o servidor decide.

const ARRIVE_DISTANCE := 0.2       # maior que o passo de 5,5 m/s a 30 Hz (0,18 m), para não oscilar na chegada
const CROSS_MARGIN := 0.5          # m além da grade: garante a travessia completa

enum Phase { TO_PLATE, HOLD, ECHO, RUN, DONE }

var _plate: Vector3
var _run_target: Vector3
var _phase := Phase.TO_PLATE
var _hold_left := GameConst.DEMO_HOLD_SECONDS


func _init(plate_center: Vector3, gate_center: Vector3) -> void:
	_plate = plate_center
	_run_target = gate_center + Vector3(CROSS_MARGIN, 0.0, 0.0)


func phase_name() -> String:
	return Phase.keys()[_phase]


## Entrada deste passo: {dir: Vector2 (xz, mundo), intent: String}. pos = posição prevista do personagem.
func next_input(pos: Vector3) -> Dictionary:
	match _phase:
		Phase.TO_PLATE:
			if _reached(pos, _plate):
				_phase = Phase.HOLD
				return _idle()
			return {"dir": _toward(pos, _plate), "intent": ""}
		Phase.HOLD:
			_hold_left -= GameConst.SIM_DT
			if _hold_left <= 0.0:
				_phase = Phase.ECHO
			return _idle()
		Phase.ECHO:
			_phase = Phase.RUN
			return {"dir": Vector2.ZERO, "intent": "echo"}
		Phase.RUN:
			if _reached(pos, _run_target):
				_phase = Phase.DONE
				return _idle()
			return {"dir": _toward(pos, _run_target), "intent": ""}
		_:
			return _idle()


static func _idle() -> Dictionary:
	return {"dir": Vector2.ZERO, "intent": ""}


static func _reached(pos: Vector3, target: Vector3) -> bool:
	return Vector2(pos.x - target.x, pos.z - target.z).length() <= ARRIVE_DISTANCE


static func _toward(pos: Vector3, target: Vector3) -> Vector2:
	return Vector2(target.x - pos.x, target.z - pos.z).normalized()
