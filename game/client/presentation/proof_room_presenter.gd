class_name ProofRoomPresenter
extends Node3D
## Componentes 3D da sala de prova (apresentação). As posições vêm dos marcadores da cena,
## as mesmas que o servidor usa. Placa e grade reagem só ao EventBus.

const PLATE_MARKER := "PlateMarker"
const GATE_MARKER := "GateMarker"
const NPC_DIR := "res://art/models/npcs/"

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
	add_npc("Iara", GameConst.IARA_POS, 1.75, 0.0)
	if vfx != null:
		vfx.set_anchor(GameConst.PROOF_PLATE_ID, _plate_at)
		vfx.set_anchor(GameConst.PROOF_GATE_ID, _gate_at)


## Elenco visual da sala de prova. A interação com Iara continua no servidor.
func add_npc(id: String, at: Vector3, height: float, yaw: float) -> void:
	var scene := load(NPC_DIR + id + ".glb") as PackedScene
	if scene == null:
		push_error("Modelo ausente para " + id)
		return
	var actor := scene.instantiate() as Node3D
	actor.name = id
	add_child(actor)
	var mesh := actor.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	# O GLB guarda a malha na pose de vínculo, com o eixo Y para cima.
	var box := mesh.mesh.get_aabb()
	actor.scale = Vector3.ONE * height / box.size.y
	actor.position = at - Vector3.UP * box.position.y * actor.scale.y
	actor.rotation_degrees.y = yaw
	var player := actor.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if player != null and player.has_animation("Idle"):
		player.get_animation("Idle").loop_mode = Animation.LOOP_LINEAR
		player.play("Idle")
		player.advance(0.0)


func plate_position() -> Vector3:
	return _plate_at


func gate_position() -> Vector3:
	return _gate_at
