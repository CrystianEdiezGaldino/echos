class_name ProofRoomPresenter
extends Node3D
## Componentes 3D da sala de prova (apresentação). As posições vêm dos marcadores da cena,
## as mesmas que o servidor usa. Placa e grade reagem só ao EventBus.

const PLATE_MARKER := "PlateMarker"
const GATE_MARKER := "GateMarker"

var plate: ObjectivePlate3D
var gate: ObjectiveGate3D
var _plate_at := Vector3.ZERO
var _gate_at := Vector3.ZERO


## room_root: cena da sala já na árvore. Cria a placa e a grade nos marcadores.
func build(room_root: Node3D) -> void:
	var plate_marker := room_root.find_child(PLATE_MARKER, true, false) as Node3D
	var gate_marker := room_root.find_child(GATE_MARKER, true, false) as Node3D
	if plate_marker == null or gate_marker == null:
		push_error("ProofRoomPresenter: marcadores de placa ou grade ausentes na sala")
		return
	_plate_at = plate_marker.position
	_gate_at = gate_marker.position
	plate = ObjectivePlate3D.new()
	plate.plate_id = GameConst.PROOF_PLATE_ID
	plate.linked_gate_id = GameConst.PROOF_GATE_ID
	plate.position = _plate_at
	add_child(plate)
	gate = ObjectiveGate3D.new()
	gate.gate_id = GameConst.PROOF_GATE_ID
	gate.position = _gate_at
	add_child(gate)


func plate_position() -> Vector3:
	return _plate_at


func gate_position() -> Vector3:
	return _gate_at
