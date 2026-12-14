class_name ProofRoomPresenter
extends Node3D
## Componentes 3D da sala de prova (apresentação). As posições vêm dos marcadores da cena,
## as mesmas que o servidor usa. Placa e grade reagem só ao EventBus.

const PLATE_MARKER := "PlateMarker"
const GATE_MARKER := "GateMarker"
const IARA_RADIUS := 0.35
const IARA_HEIGHT := 1.75
const IARA_COLOR := Color("#5E8FA0")

var plate: ObjectivePlate3D
var gate: ObjectiveGate3D
var _plate_at := Vector3.ZERO
var _gate_at := Vector3.ZERO
var vfx: RenderVfx                # recebe as âncoras de placa e grade (set_anchor), se houver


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
	_add_iara()
	if vfx != null:
		vfx.set_anchor(GameConst.PROOF_PLATE_ID, _plate_at)
		vfx.set_anchor(GameConst.PROOF_GATE_ID, _gate_at)


## Iara, provisória: cápsula azul-cinza na entrada (o Render troca quando tiver o modelo).
func _add_iara() -> void:
	var body := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = IARA_RADIUS
	capsule.height = IARA_HEIGHT
	body.mesh = capsule
	body.material_override = TrainingPresenter._material(IARA_COLOR)
	body.position = GameConst.IARA_POS + Vector3(0.0, IARA_HEIGHT * 0.5, 0.0)
	add_child(body)


func plate_position() -> Vector3:
	return _plate_at


func gate_position() -> Vector3:
	return _gate_at
